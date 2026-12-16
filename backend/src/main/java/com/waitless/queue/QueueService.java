package com.waitless.queue;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.EnumSet;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.waitless.appointment.Appointment;
import com.waitless.appointment.AppointmentRepository;
import com.waitless.appointment.AppointmentStatus;
import com.waitless.common.exception.ApiException;
import com.waitless.prediction.WaitingTimePrediction;
import com.waitless.prediction.WaitingTimePredictionRepository;
import com.waitless.queue.QueueDtos.DoctorQueueBoardDto;
import com.waitless.queue.QueueDtos.DoctorQueueItemDto;
import com.waitless.queue.QueueDtos.PatientTicketDto;
import com.waitless.queue.QueueDtos.QueuePreviewDto;
import com.waitless.user.DoctorProfile;
import com.waitless.user.DoctorProfileRepository;
import com.waitless.user.PatientProfile;
import com.waitless.user.PatientProfileRepository;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

@Slf4j
@Service
@RequiredArgsConstructor
public class QueueService {

    private static final Set<TokenStatus> ACTIVE_TOKEN_STATUSES = EnumSet.of(
            TokenStatus.GENERATED,
            TokenStatus.WAITING,
            TokenStatus.CALLED,
            TokenStatus.IN_SERVICE,
            TokenStatus.SKIPPED
    );

    private final DoctorProfileRepository doctorProfileRepository;
    private final PatientProfileRepository patientProfileRepository;
    private final AppointmentRepository appointmentRepository;
    private final DoctorQueueRepository doctorQueueRepository;
    private final QueueTokenRepository queueTokenRepository;
    private final ConsultationRecordRepository consultationRecordRepository;
    private final WaitingTimePredictionRepository predictionRepository;

    @Transactional(readOnly = true)
    public QueuePreviewDto getQueuePreview(UUID doctorId) {
        DoctorProfile doctor = doctorProfileRepository.findByIdWithDetails(doctorId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Doctor not found"));

        LocalDate today = LocalDate.now();
        Optional<DoctorQueue> queueOpt = doctorQueueRepository.findByDoctorUserIdAndSessionDate(doctorId, today);
        List<QueueToken> tokens = queueOpt
                .map(q -> queueTokenRepository.findByQueueIdWithDetails(q.getId()))
                .orElse(List.of());

        String nowServing = findNowServing(tokens);
        int ahead = countActiveAheadForNewPatient(tokens);
        double avgMin = doctor.getAvgConsultMinutes();
        int estWait = (int) Math.round(calculateRemainingCurrent(tokens, avgMin)
                + countWaiting(tokens) * avgMin);
        Instant predictedStart = Instant.now().plusSeconds(estWait * 60L);

        return new QueuePreviewDto(
                doctor.getUser().getId(),
                doctor.getUser().getName(),
                doctor.getSpecialization(),
                doctor.getDepartment() != null ? doctor.getDepartment().getName() : "General OPD",
                doctor.getHospital() != null ? doctor.getHospital().getName() : null,
                doctor.isAvailable(),
                nowServing,
                ahead,
                estWait,
                predictedStart,
                avgMin
        );
    }

    @Transactional
    public PatientTicketDto issueTicket(UUID patientId, UUID doctorId) {
        PatientProfile patient = patientProfileRepository.findById(patientId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Patient profile not found"));

        DoctorProfile doctor = doctorProfileRepository.findByIdWithDetails(doctorId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Doctor not found"));

        if (!doctor.isAvailable()) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "This doctor is currently not available");
        }

        LocalDate today = LocalDate.now();
        if (queueTokenRepository.existsActiveForPatientAndDoctorOnDate(
                patientId, doctorId, today, ACTIVE_TOKEN_STATUSES)) {
            throw new ApiException(
                    HttpStatus.CONFLICT,
                    "You already have an active ticket with this doctor today"
            );
        }

        DoctorQueue queue = getOrCreateOpenQueueForUpdate(doctor, today);
        if (queue.getStatus() != QueueStatus.OPEN) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "This doctor's queue is closed for today");
        }

        int seq = queue.getNextSequence();
        queue.setNextSequence(seq + 1);
        doctorQueueRepository.save(queue);

        String tokenNumber = String.format("T-%02d", seq);
        Instant now = Instant.now();

        Appointment appointment = appointmentRepository.save(Appointment.builder()
                .patient(patient)
                .doctor(doctor)
                .scheduledAt(now)
                .appointmentDate(today)
                .slotTime("WALK_IN")
                .status(AppointmentStatus.WAITING)
                .build());

        QueueToken token = queueTokenRepository.save(QueueToken.builder()
                .queue(queue)
                .appointment(appointment)
                .tokenNumber(tokenNumber)
                .sequenceNumber(seq)
                .status(TokenStatus.WAITING)
                .priority(false)
                .issuedAt(now)
                .build());

        recalculateQueueEtas(queue, doctor.getAvgConsultMinutes(),
                "Estimated using doctor's average consultation time");

        log.info("Issued ticket {} for patientId={} doctor={}", tokenNumber, patientId, doctor.getUser().getName());

        QueueToken hydrated = queueTokenRepository.findByIdWithDetails(token.getId()).orElseThrow();
        List<QueueToken> queueTokens = queueTokenRepository.findByQueueIdWithDetails(queue.getId());
        return toPatientTicketDto(hydrated, queueTokens);
    }

    @Transactional(readOnly = true)
    public List<PatientTicketDto> getPatientTickets(UUID patientId, boolean includeHistory) {
        List<QueueToken> myTokens = queueTokenRepository.findByPatientIdWithDetails(patientId);
        return myTokens.stream()
                .filter(t -> includeHistory || ACTIVE_TOKEN_STATUSES.contains(t.getStatus()))
                .map(t -> {
                    List<QueueToken> queueTokens = queueTokenRepository.findByQueueIdWithDetails(t.getQueue().getId());
                    return toPatientTicketDto(t, queueTokens);
                })
                .toList();
    }

    @Transactional
    public PatientTicketDto cancelTicket(UUID patientId, UUID tokenId) {
        QueueToken token = queueTokenRepository.findByIdWithDetails(tokenId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Ticket not found"));

        if (!token.getAppointment().getPatient().getUserId().equals(patientId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "You can only cancel your own ticket");
        }
        if (token.getStatus() != TokenStatus.GENERATED && token.getStatus() != TokenStatus.WAITING) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Cannot cancel ticket once it has been called");
        }

        token.setStatus(TokenStatus.CANCELLED);
        token.getAppointment().setStatus(AppointmentStatus.CANCELLED);
        queueTokenRepository.save(token);
        appointmentRepository.save(token.getAppointment());

        recalculateQueueEtas(token.getQueue(), token.getAppointment().getDoctor().getAvgConsultMinutes(),
                "A patient ahead cancelled their ticket");

        log.info("Patient cancelled ticket {} (id={})", token.getTokenNumber(), tokenId);
        List<QueueToken> queueTokens = queueTokenRepository.findByQueueIdWithDetails(token.getQueue().getId());
        return toPatientTicketDto(token, queueTokens);
    }

    @Transactional
    public PatientTicketDto rejoinAsPatient(UUID patientId, UUID tokenId) {
        QueueToken token = queueTokenRepository.findByIdWithDetails(tokenId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Ticket not found"));

        if (!token.getAppointment().getPatient().getUserId().equals(patientId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "You can only rejoin your own ticket");
        }
        return rejoinSkippedToken(token);
    }

    // --- Doctor Queue Operations ---

    @Transactional(readOnly = true)
    public DoctorQueueBoardDto getDoctorTodayBoard(UUID doctorId) {
        DoctorProfile doctor = doctorProfileRepository.findByIdWithDetails(doctorId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Doctor profile not found"));

        LocalDate today = LocalDate.now();
        Optional<DoctorQueue> queueOpt = doctorQueueRepository.findByDoctorUserIdAndSessionDate(doctorId, today);
        return buildDoctorBoard(doctor, queueOpt.orElse(null), today);
    }

    @Transactional
    public DoctorQueueBoardDto callNextPatient(UUID doctorId) {
        DoctorProfile doctor = doctorProfileRepository.findByIdWithDetails(doctorId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Doctor profile not found"));

        LocalDate today = LocalDate.now();
        DoctorQueue queue = getOrCreateOpenQueueForUpdate(doctor, today);
        List<QueueToken> tokens = queueTokenRepository.findByQueueIdWithDetails(queue.getId());

        boolean hasActive = tokens.stream()
                .anyMatch(t -> t.getStatus() == TokenStatus.CALLED || t.getStatus() == TokenStatus.IN_SERVICE);
        if (hasActive) {
            throw new ApiException(
                    HttpStatus.CONFLICT,
                    "Finish or skip the current patient before calling the next"
            );
        }

        QueueToken next = tokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.WAITING)
                .findFirst()
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "No patients waiting in the queue"));

        next.setStatus(TokenStatus.CALLED);
        next.setCalledAt(Instant.now());
        queueTokenRepository.save(next);

        recalculateQueueEtas(queue, doctor.getAvgConsultMinutes(),
                "Doctor called token " + next.getTokenNumber());

        log.info("Doctor {} called next token {}", doctor.getUser().getName(), next.getTokenNumber());
        return buildDoctorBoard(doctor, queue, today);
    }

    @Transactional
    public DoctorQueueBoardDto startConsultation(UUID doctorId, UUID tokenId) {
        QueueToken token = loadDoctorOwnedToken(doctorId, tokenId);
        if (token.getStatus() != TokenStatus.CALLED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Only a called patient can start consultation");
        }

        Instant now = Instant.now();
        token.setStatus(TokenStatus.IN_SERVICE);
        token.setStartedAt(now);
        token.getAppointment().setStatus(AppointmentStatus.IN_CONSULTATION);
        queueTokenRepository.save(token);
        appointmentRepository.save(token.getAppointment());

        DoctorProfile doctor = token.getAppointment().getDoctor();
        recalculateQueueEtas(token.getQueue(), doctor.getAvgConsultMinutes(),
                "Consultation started for token " + token.getTokenNumber());

        log.info("Doctor {} started consultation for token {}", doctor.getUser().getName(), token.getTokenNumber());
        return buildDoctorBoard(doctor, token.getQueue(), token.getQueue().getSessionDate());
    }

    @Transactional
    public DoctorQueueBoardDto completeConsultation(UUID doctorId, UUID tokenId) {
        QueueToken token = loadDoctorOwnedToken(doctorId, tokenId);
        if (token.getStatus() != TokenStatus.IN_SERVICE) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Only an in-service consultation can be completed");
        }

        Instant now = Instant.now();
        Instant startedAt = token.getStartedAt() != null ? token.getStartedAt() : now;
        double durationMinutes = Math.max(0.5, Duration.between(startedAt, now).toSeconds() / 60.0);

        token.setStatus(TokenStatus.COMPLETED);
        token.setCompletedAt(now);
        token.getAppointment().setStatus(AppointmentStatus.COMPLETED);
        queueTokenRepository.save(token);
        appointmentRepository.save(token.getAppointment());

        DoctorProfile doctor = token.getAppointment().getDoctor();
        consultationRecordRepository.save(ConsultationRecord.builder()
                .appointment(token.getAppointment())
                .doctor(doctor)
                .patient(token.getAppointment().getPatient())
                .startedAt(startedAt)
                .endedAt(now)
                .durationMinutes(durationMinutes)
                .build());

        recalculateQueueEtas(token.getQueue(), doctor.getAvgConsultMinutes(),
                "Consultation completed for token " + token.getTokenNumber());

        log.info("Doctor {} completed token {} (duration={} min)",
                doctor.getUser().getName(), token.getTokenNumber(), String.format("%.1f", durationMinutes));
        return buildDoctorBoard(doctor, token.getQueue(), token.getQueue().getSessionDate());
    }

    @Transactional
    public DoctorQueueBoardDto skipPatient(UUID doctorId, UUID tokenId) {
        QueueToken token = loadDoctorOwnedToken(doctorId, tokenId);
        if (token.getStatus() != TokenStatus.CALLED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Only a called patient can be marked absent");
        }

        token.setStatus(TokenStatus.SKIPPED);
        queueTokenRepository.save(token);

        DoctorProfile doctor = token.getAppointment().getDoctor();
        recalculateQueueEtas(token.getQueue(), doctor.getAvgConsultMinutes(),
                "Token " + token.getTokenNumber() + " marked absent");

        log.info("Doctor {} skipped token {}", doctor.getUser().getName(), token.getTokenNumber());
        return buildDoctorBoard(doctor, token.getQueue(), token.getQueue().getSessionDate());
    }

    @Transactional
    public DoctorQueueBoardDto rejoinAsDoctor(UUID doctorId, UUID tokenId) {
        QueueToken token = loadDoctorOwnedToken(doctorId, tokenId);
        rejoinSkippedToken(token);
        DoctorProfile doctor = token.getAppointment().getDoctor();
        return buildDoctorBoard(doctor, token.getQueue(), token.getQueue().getSessionDate());
    }

    @Transactional
    public DoctorQueueBoardDto updateDoctorAvailability(UUID doctorId, boolean available) {
        DoctorProfile doctor = doctorProfileRepository.findByIdWithDetails(doctorId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Doctor profile not found"));

        doctor.setAvailable(available);
        doctorProfileRepository.save(doctor);
        log.info("Doctor {} set available={}", doctor.getUser().getName(), available);

        LocalDate today = LocalDate.now();
        Optional<DoctorQueue> queueOpt = doctorQueueRepository.findByDoctorUserIdAndSessionDate(doctorId, today);
        return buildDoctorBoard(doctor, queueOpt.orElse(null), today);
    }

    // --- Helpers ---

    private PatientTicketDto rejoinSkippedToken(QueueToken token) {
        if (token.getStatus() != TokenStatus.SKIPPED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Only skipped tickets can rejoin the queue");
        }
        if (token.getQueue().getStatus() != QueueStatus.OPEN) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Queue session is closed");
        }

        token.setStatus(TokenStatus.WAITING);
        token.getAppointment().setStatus(AppointmentStatus.WAITING);
        queueTokenRepository.save(token);
        appointmentRepository.save(token.getAppointment());

        recalculateQueueEtas(token.getQueue(), token.getAppointment().getDoctor().getAvgConsultMinutes(),
                "Skipped patient " + token.getTokenNumber() + " rejoined the queue");

        List<QueueToken> queueTokens = queueTokenRepository.findByQueueIdWithDetails(token.getQueue().getId());
        return toPatientTicketDto(token, queueTokens);
    }

    private QueueToken loadDoctorOwnedToken(UUID doctorId, UUID tokenId) {
        QueueToken token = queueTokenRepository.findByIdWithDetails(tokenId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Ticket not found"));
        if (!token.getAppointment().getDoctor().getUserId().equals(doctorId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "This ticket belongs to another doctor");
        }
        return token;
    }

    private DoctorQueue getOrCreateOpenQueueForUpdate(DoctorProfile doctor, LocalDate sessionDate) {
        return doctorQueueRepository.findForUpdate(doctor.getUserId(), sessionDate)
                .orElseGet(() -> doctorQueueRepository.saveAndFlush(DoctorQueue.builder()
                        .doctor(doctor)
                        .sessionDate(sessionDate)
                        .status(QueueStatus.OPEN)
                        .nextSequence(1)
                        .build()));
    }

    private void recalculateQueueEtas(DoctorQueue queue, double avgConsultMinutes, String reason) {
        List<QueueToken> tokens = queueTokenRepository.findByQueueIdWithDetails(queue.getId());
        Instant now = Instant.now();
        double remainingCurrent = calculateRemainingCurrent(tokens, avgConsultMinutes);

        List<QueueToken> waiting = tokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.WAITING)
                .toList();

        for (int i = 0; i < waiting.size(); i++) {
            QueueToken wt = waiting.get(i);
            int waitMin = (int) Math.round(remainingCurrent + i * avgConsultMinutes);
            predictionRepository.save(WaitingTimePrediction.builder()
                    .token(wt)
                    .consultMinutes(avgConsultMinutes)
                    .predictedStart(now.plusSeconds(waitMin * 60L))
                    .waitMinutes(waitMin)
                    .changeReason(reason)
                    .modelVersion("fallback-doctor-avg")
                    .fallback(true)
                    .build());
        }
    }

    private DoctorQueueBoardDto buildDoctorBoard(DoctorProfile doctor, DoctorQueue queue, LocalDate sessionDate) {
        List<QueueToken> tokens = queue != null
                ? queueTokenRepository.findByQueueIdWithDetails(queue.getId())
                : List.of();

        double avgMin = doctor.getAvgConsultMinutes();
        double remainingCurrent = calculateRemainingCurrent(tokens, avgMin);

        DoctorQueueItemDto currentItem = tokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.IN_SERVICE || t.getStatus() == TokenStatus.CALLED)
                .findFirst()
                .map(t -> toDoctorItemDto(t, 0))
                .orElse(null);

        List<QueueToken> waitingRaw = tokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.WAITING)
                .toList();

        List<DoctorQueueItemDto> waitingItems = new java.util.ArrayList<>(waitingRaw.size());
        for (int i = 0; i < waitingRaw.size(); i++) {
            int estWait = (int) Math.round(remainingCurrent + i * avgMin);
            waitingItems.add(toDoctorItemDto(waitingRaw.get(i), estWait));
        }

        List<DoctorQueueItemDto> skippedItems = tokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.SKIPPED)
                .map(t -> toDoctorItemDto(t, 0))
                .toList();

        int completedCount = (int) tokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.COMPLETED)
                .count();

        int totalToday = (int) tokens.stream()
                .filter(t -> t.getStatus() != TokenStatus.CANCELLED)
                .count();

        return new DoctorQueueBoardDto(
                queue != null ? queue.getId() : null,
                sessionDate,
                queue != null ? queue.getStatus() : QueueStatus.OPEN,
                doctor.getUser().getId(),
                doctor.getUser().getName(),
                doctor.getSpecialization(),
                doctor.getDepartment() != null ? doctor.getDepartment().getName() : "General OPD",
                doctor.isAvailable(),
                avgMin,
                currentItem,
                waitingItems,
                skippedItems,
                completedCount,
                waitingItems.size(),
                totalToday
        );
    }

    private DoctorQueueItemDto toDoctorItemDto(QueueToken token, int estWaitMinutes) {
        var patientUser = token.getAppointment().getPatient().getUser();
        return new DoctorQueueItemDto(
                token.getId(),
                token.getAppointment().getId(),
                token.getTokenNumber(),
                token.getStatus(),
                token.isPriority(),
                token.getPriorityReason(),
                patientUser.getId(),
                patientUser.getName(),
                patientUser.getPhone(),
                estWaitMinutes,
                token.getIssuedAt(),
                token.getCalledAt(),
                token.getStartedAt(),
                token.getCompletedAt()
        );
    }

    private PatientTicketDto toPatientTicketDto(QueueToken token, List<QueueToken> queueTokens) {
        DoctorProfile doctor = token.getAppointment().getDoctor();
        String nowServing = findNowServing(queueTokens);
        int ahead = computePatientsAhead(token, queueTokens);

        Optional<WaitingTimePrediction> latestPred =
                predictionRepository.findTopByTokenIdOrderByCreatedAtDesc(token.getId());

        int waitMinutes;
        Instant predictedStart;
        String reason;
        boolean fallback;

        if (token.getStatus() == TokenStatus.CALLED || token.getStatus() == TokenStatus.IN_SERVICE) {
            waitMinutes = 0;
            predictedStart = Instant.now();
            reason = token.getStatus() == TokenStatus.CALLED
                    ? "Your token has been called — please proceed to the doctor's room"
                    : "Consultation is currently in progress";
            fallback = false;
        } else if (token.getStatus() == TokenStatus.WAITING) {
            double remaining = calculateRemainingCurrent(queueTokens, doctor.getAvgConsultMinutes());
            int waitingBefore = Math.max(0, ahead - (hasCurrentInRoom(queueTokens) ? 1 : 0));
            waitMinutes = (int) Math.round(remaining + waitingBefore * doctor.getAvgConsultMinutes());
            predictedStart = Instant.now().plusSeconds(waitMinutes * 60L);
            reason = latestPred.map(WaitingTimePrediction::getChangeReason)
                    .orElse("Estimated using doctor's average consultation time");
            fallback = latestPred.map(WaitingTimePrediction::isFallback).orElse(true);
        } else {
            waitMinutes = 0;
            predictedStart = token.getCompletedAt() != null ? token.getCompletedAt() : token.getIssuedAt();
            reason = latestPred.map(WaitingTimePrediction::getChangeReason).orElse("");
            fallback = true;
        }

        return new PatientTicketDto(
                token.getId(),
                token.getAppointment().getId(),
                token.getQueue().getId(),
                token.getQueue().getSessionDate(),
                token.getTokenNumber(),
                token.getStatus(),
                token.isPriority(),
                token.getPriorityReason(),
                doctor.getUser().getId(),
                doctor.getUser().getName(),
                doctor.getSpecialization(),
                doctor.getDepartment() != null ? doctor.getDepartment().getName() : "General OPD",
                doctor.getHospital() != null ? doctor.getHospital().getName() : null,
                nowServing,
                ahead,
                waitMinutes,
                predictedStart,
                reason,
                fallback,
                token.getIssuedAt(),
                token.getCalledAt(),
                token.getStartedAt(),
                token.getCompletedAt()
        );
    }

    private String findNowServing(List<QueueToken> tokens) {
        return tokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.IN_SERVICE)
                .findFirst()
                .or(() -> tokens.stream().filter(t -> t.getStatus() == TokenStatus.CALLED).findFirst())
                .map(QueueToken::getTokenNumber)
                .orElse(null);
    }

    private boolean hasCurrentInRoom(List<QueueToken> tokens) {
        return tokens.stream()
                .anyMatch(t -> t.getStatus() == TokenStatus.IN_SERVICE || t.getStatus() == TokenStatus.CALLED);
    }

    private int countWaiting(List<QueueToken> tokens) {
        return (int) tokens.stream().filter(t -> t.getStatus() == TokenStatus.WAITING).count();
    }

    private int countActiveAheadForNewPatient(List<QueueToken> tokens) {
        return (int) tokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.IN_SERVICE
                        || t.getStatus() == TokenStatus.CALLED
                        || t.getStatus() == TokenStatus.WAITING)
                .count();
    }

    private int computePatientsAhead(QueueToken target, List<QueueToken> queueTokens) {
        if (target.getStatus() != TokenStatus.WAITING) {
            return 0;
        }
        int ahead = hasCurrentInRoom(queueTokens) ? 1 : 0;
        for (QueueToken t : queueTokens) {
            if (t.getStatus() != TokenStatus.WAITING) {
                continue;
            }
            if (t.getId().equals(target.getId())) {
                break;
            }
            ahead++;
        }
        return ahead;
    }

    private double calculateRemainingCurrent(List<QueueToken> tokens, double avgConsultMinutes) {
        Optional<QueueToken> inService = tokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.IN_SERVICE)
                .findFirst();
        if (inService.isPresent()) {
            Instant startedAt = inService.get().getStartedAt();
            if (startedAt != null) {
                double elapsed = Duration.between(startedAt, Instant.now()).toSeconds() / 60.0;
                return Math.max(1.0, avgConsultMinutes - elapsed);
            }
            return avgConsultMinutes;
        }
        boolean hasCalled = tokens.stream().anyMatch(t -> t.getStatus() == TokenStatus.CALLED);
        return hasCalled ? avgConsultMinutes : 0.0;
    }
}
