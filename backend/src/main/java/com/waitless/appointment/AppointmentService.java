package com.waitless.appointment;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.EnumSet;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.waitless.appointment.AppointmentDtos.AppointmentDto;
import com.waitless.appointment.AppointmentDtos.BookAppointmentRequest;
import com.waitless.appointment.AppointmentDtos.DoctorSlotsDto;
import com.waitless.appointment.AppointmentDtos.RescheduleAppointmentRequest;
import com.waitless.appointment.AppointmentDtos.TimeSlotDto;
import com.waitless.common.exception.ApiException;
import com.waitless.prediction.WaitingTimePrediction;
import com.waitless.prediction.WaitingTimePredictionRepository;
import com.waitless.queue.DoctorQueue;
import com.waitless.queue.DoctorQueueRepository;
import com.waitless.queue.QueueStatus;
import com.waitless.queue.QueueToken;
import com.waitless.queue.QueueTokenRepository;
import com.waitless.queue.TokenStatus;
import com.waitless.user.DoctorProfile;
import com.waitless.user.DoctorProfileRepository;
import com.waitless.user.PatientProfile;
import com.waitless.user.PatientProfileRepository;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

@Slf4j
@Service
@RequiredArgsConstructor
public class AppointmentService {

    private static final int MAX_BOOKING_DAYS_AHEAD = 30;
    private static final DateTimeFormatter SLOT_KEY_FMT = DateTimeFormatter.ofPattern("HH:mm");
    private static final DateTimeFormatter SLOT_LABEL_FMT = DateTimeFormatter.ofPattern("h:mm a", Locale.ENGLISH);

    private static final Set<AppointmentStatus> INACTIVE_APPOINTMENT_STATUSES = EnumSet.of(
            AppointmentStatus.CANCELLED,
            AppointmentStatus.NO_SHOW,
            AppointmentStatus.COMPLETED
    );

    private static final Set<AppointmentStatus> NON_BLOCKING_SLOT_STATUSES = EnumSet.of(
            AppointmentStatus.CANCELLED,
            AppointmentStatus.NO_SHOW
    );

    private static final List<LocalTime> OPD_SLOTS = buildOpdSlots();

    private final AppointmentRepository appointmentRepository;
    private final DoctorProfileRepository doctorProfileRepository;
    private final PatientProfileRepository patientProfileRepository;
    private final DoctorQueueRepository doctorQueueRepository;
    private final QueueTokenRepository queueTokenRepository;
    private final WaitingTimePredictionRepository predictionRepository;

    private static List<LocalTime> buildOpdSlots() {
        List<LocalTime> list = new ArrayList<>();
        LocalTime t = LocalTime.of(9, 0);
        LocalTime end = LocalTime.of(20, 30);
        while (!t.isAfter(end)) {
            list.add(t);
            t = t.plusMinutes(30);
        }
        return List.copyOf(list);
    }

    @Transactional(readOnly = true)
    public DoctorSlotsDto getDoctorSlots(UUID doctorId, LocalDate date) {
        DoctorProfile doctor = doctorProfileRepository.findByIdWithDetails(doctorId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Doctor not found"));

        LocalDate today = LocalDate.now();
        LocalDate targetDate = date != null ? date : today;
        if (targetDate.isBefore(today)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Cannot view slots for a past date");
        }
        if (targetDate.isAfter(today.plusDays(MAX_BOOKING_DAYS_AHEAD))) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Appointments can be booked up to 30 days ahead");
        }

        Set<String> bookedSlots = new HashSet<>(
                appointmentRepository.findBookedSlotTimes(doctorId, targetDate, NON_BLOCKING_SLOT_STATUSES)
        );

        Optional<DoctorQueue> queueOpt = doctorQueueRepository.findByDoctorUserIdAndSessionDate(doctorId, targetDate);
        List<QueueToken> queueTokens = queueOpt
                .map(q -> queueTokenRepository.findByQueueIdWithDetails(q.getId()))
                .orElse(List.of());

        int activeCount = (int) queueTokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.WAITING
                        || t.getStatus() == TokenStatus.CALLED
                        || t.getStatus() == TokenStatus.IN_SERVICE
                        || t.getStatus() == TokenStatus.GENERATED)
                .count();
        int estimatedWait = (int) Math.round(activeCount * doctor.getAvgConsultMinutes());

        LocalTime nowTime = LocalTime.now();
        boolean isToday = targetDate.equals(today);

        List<TimeSlotDto> slotDtos = OPD_SLOTS.stream().map(slot -> {
            String key = slot.format(SLOT_KEY_FMT);
            String label = slot.format(SLOT_LABEL_FMT);
            if (!doctor.isAvailable()) {
                return new TimeSlotDto(key, label, false, "Doctor unavailable");
            }
            if (isToday && !slot.isAfter(nowTime)) {
                return new TimeSlotDto(key, label, false, "Passed");
            }
            if (bookedSlots.contains(key)) {
                return new TimeSlotDto(key, label, false, "Booked");
            }
            return new TimeSlotDto(key, label, true, null);
        }).toList();

        return new DoctorSlotsDto(
                doctor.getUser().getId(),
                doctor.getUser().getName(),
                doctor.getSpecialization(),
                doctor.getDepartment() != null ? doctor.getDepartment().getName() : "General OPD",
                doctor.getHospital() != null ? doctor.getHospital().getName() : null,
                doctor.isAvailable(),
                doctor.getAvgConsultMinutes(),
                targetDate,
                activeCount,
                estimatedWait,
                slotDtos
        );
    }

    @Transactional
    public AppointmentDto bookAppointment(UUID patientId, BookAppointmentRequest req) {
        PatientProfile patient = patientProfileRepository.findById(patientId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Patient profile not found"));

        DoctorProfile doctor = doctorProfileRepository.findByIdWithDetails(req.doctorId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Doctor not found"));

        if (!doctor.isAvailable()) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "This doctor is currently not available");
        }

        LocalTime slotLocalTime = validateDateAndSlot(req.date(), req.slotTime());
        String slotKey = slotLocalTime.format(SLOT_KEY_FMT);

        // Lock queue for (doctor, date) so slot check + token creation happen atomically (SD3)
        DoctorQueue queue = getOrCreateQueueForUpdate(doctor, req.date());
        if (queue.getStatus() != QueueStatus.OPEN) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "This doctor's queue is closed on the selected date");
        }

        if (appointmentRepository.isSlotBooked(
                doctor.getUserId(), req.date(), slotKey, NON_BLOCKING_SLOT_STATUSES)) {
            throw new ApiException(HttpStatus.CONFLICT, "This time slot is already booked. Please choose another.");
        }

        if (appointmentRepository.existsActiveForPatientAndDoctorOnDate(
                patientId, doctor.getUserId(), req.date(), INACTIVE_APPOINTMENT_STATUSES)) {
            throw new ApiException(
                    HttpStatus.CONFLICT,
                    "You already have an active appointment with this doctor on " + req.date()
            );
        }

        boolean isToday = req.date().equals(LocalDate.now());
        Instant scheduledAt = req.date().atTime(slotLocalTime).atZone(ZoneId.systemDefault()).toInstant();
        String trimmedNotes = (req.notes() != null && !req.notes().isBlank()) ? req.notes().trim() : null;

        Appointment appointment = appointmentRepository.save(Appointment.builder()
                .patient(patient)
                .doctor(doctor)
                .scheduledAt(scheduledAt)
                .appointmentDate(req.date())
                .slotTime(slotKey)
                .notes(trimmedNotes)
                .status(isToday ? AppointmentStatus.WAITING : AppointmentStatus.CONFIRMED)
                .build());

        int seq = queue.getNextSequence();
        queue.setNextSequence(seq + 1);
        doctorQueueRepository.save(queue);

        String tokenNumber = String.format("T-%02d", seq);
        QueueToken token = queueTokenRepository.save(QueueToken.builder()
                .queue(queue)
                .appointment(appointment)
                .tokenNumber(tokenNumber)
                .sequenceNumber(seq)
                .status(isToday ? TokenStatus.WAITING : TokenStatus.GENERATED)
                .priority(false)
                .issuedAt(Instant.now())
                .build());

        if (isToday) {
            recalculateQueueEtas(queue, doctor.getAvgConsultMinutes(),
                    "Same-day appointment booked and automatically checked in");
        } else {
            saveInitialPrediction(token, queue, doctor.getAvgConsultMinutes(),
                    "Estimated wait for your scheduled appointment on " + req.date());
        }

        log.info("Booked appointment id={} token={} date={} slot={} doctor={}",
                appointment.getId(), tokenNumber, req.date(), slotKey, doctor.getUser().getName());

        Appointment hydrated = appointmentRepository.findByIdWithDetails(appointment.getId()).orElseThrow();
        return toAppointmentDto(hydrated, token);
    }

    @Transactional(readOnly = true)
    public List<AppointmentDto> getPatientAppointments(UUID patientId) {
        return appointmentRepository.findByPatientIdWithDetails(patientId).stream()
                .map(appt -> {
                    QueueToken token = queueTokenRepository.findByAppointmentIdWithDetails(appt.getId()).orElse(null);
                    return toAppointmentDto(appt, token);
                })
                .toList();
    }

    @Transactional(readOnly = true)
    public List<AppointmentDto> getDoctorAppointments(UUID doctorId, LocalDate date) {
        List<Appointment> list = (date != null)
                ? appointmentRepository.findByDoctorIdOnDateWithDetails(doctorId, date)
                : appointmentRepository.findByDoctorIdFromDateWithDetails(doctorId, LocalDate.now());

        return list.stream()
                .map(appt -> {
                    QueueToken token = queueTokenRepository.findByAppointmentIdWithDetails(appt.getId()).orElse(null);
                    return toAppointmentDto(appt, token);
                })
                .toList();
    }

    @Transactional
    public AppointmentDto rescheduleAppointment(
            UUID patientId,
            UUID appointmentId,
            RescheduleAppointmentRequest req
    ) {
        Appointment appointment = appointmentRepository.findByIdWithDetails(appointmentId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Appointment not found"));

        if (!appointment.getPatient().getUserId().equals(patientId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "You can only reschedule your own appointment");
        }

        QueueToken token = queueTokenRepository.findByAppointmentIdWithDetails(appointmentId).orElse(null);
        if (appointment.getStatus() != AppointmentStatus.CONFIRMED
                && appointment.getStatus() != AppointmentStatus.WAITING) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "This appointment can no longer be rescheduled");
        }
        if (token != null && token.getStatus() != TokenStatus.GENERATED && token.getStatus() != TokenStatus.WAITING) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Cannot reschedule once your token has been called");
        }

        LocalTime newLocalTime = validateDateAndSlot(req.date(), req.slotTime());
        String newSlotKey = newLocalTime.format(SLOT_KEY_FMT);
        DoctorProfile doctor = appointment.getDoctor();

        DoctorQueue targetQueue = getOrCreateQueueForUpdate(doctor, req.date());
        if (targetQueue.getStatus() != QueueStatus.OPEN) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Doctor's queue is closed on the selected date");
        }

        if (appointmentRepository.isSlotBookedByOther(
                doctor.getUserId(), req.date(), newSlotKey, NON_BLOCKING_SLOT_STATUSES, appointmentId)) {
            throw new ApiException(HttpStatus.CONFLICT, "The new time slot is already booked");
        }

        if (appointmentRepository.existsOtherActiveForPatientAndDoctorOnDate(
                patientId, doctor.getUserId(), req.date(), INACTIVE_APPOINTMENT_STATUSES, appointmentId)) {
            throw new ApiException(
                    HttpStatus.CONFLICT,
                    "You already have another appointment with this doctor on " + req.date()
            );
        }

        LocalDate oldDate = appointment.getAppointmentDate();
        boolean dateChanged = !oldDate.equals(req.date());
        boolean newIsToday = req.date().equals(LocalDate.now());

        appointment.setAppointmentDate(req.date());
        appointment.setSlotTime(newSlotKey);
        appointment.setScheduledAt(req.date().atTime(newLocalTime).atZone(ZoneId.systemDefault()).toInstant());
        appointment.setStatus(newIsToday ? AppointmentStatus.WAITING : AppointmentStatus.CONFIRMED);
        appointmentRepository.save(appointment);

        if (token != null) {
            DoctorQueue oldQueue = token.getQueue();
            if (dateChanged) {
                int seq = targetQueue.getNextSequence();
                targetQueue.setNextSequence(seq + 1);
                doctorQueueRepository.save(targetQueue);

                token.setQueue(targetQueue);
                token.setSequenceNumber(seq);
                token.setTokenNumber(String.format("T-%02d", seq));
            }
            token.setStatus(newIsToday ? TokenStatus.WAITING : TokenStatus.GENERATED);
            queueTokenRepository.save(token);

            if (dateChanged && oldDate.equals(LocalDate.now())) {
                recalculateQueueEtas(oldQueue, doctor.getAvgConsultMinutes(),
                        "A patient rescheduled their appointment");
            }
            if (newIsToday) {
                recalculateQueueEtas(targetQueue, doctor.getAvgConsultMinutes(),
                        "Appointment rescheduled to today");
            }
        }

        log.info("Rescheduled appointment id={} to date={} slot={}", appointmentId, req.date(), newSlotKey);
        return toAppointmentDto(appointment, token);
    }

    @Transactional
    public AppointmentDto checkInAppointment(UUID patientId, UUID appointmentId) {
        Appointment appointment = appointmentRepository.findByIdWithDetails(appointmentId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Appointment not found"));

        if (!appointment.getPatient().getUserId().equals(patientId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "You can only check in for your own appointment");
        }
        if (appointment.getStatus() != AppointmentStatus.CONFIRMED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Only confirmed appointments can be checked in");
        }
        if (!appointment.getAppointmentDate().equals(LocalDate.now())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Check-in is only available on the appointment day");
        }

        QueueToken token = queueTokenRepository.findByAppointmentIdWithDetails(appointmentId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Queue token not found for appointment"));

        appointment.setStatus(AppointmentStatus.WAITING);
        token.setStatus(TokenStatus.WAITING);
        appointmentRepository.save(appointment);
        queueTokenRepository.save(token);

        recalculateQueueEtas(token.getQueue(), appointment.getDoctor().getAvgConsultMinutes(),
                "Patient checked in for appointment " + token.getTokenNumber());

        log.info("Checked in appointment id={} token={}", appointmentId, token.getTokenNumber());
        return toAppointmentDto(appointment, token);
    }

    @Transactional
    public AppointmentDto cancelAppointment(UUID patientId, UUID appointmentId) {
        Appointment appointment = appointmentRepository.findByIdWithDetails(appointmentId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Appointment not found"));

        if (!appointment.getPatient().getUserId().equals(patientId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "You can only cancel your own appointment");
        }

        QueueToken token = queueTokenRepository.findByAppointmentIdWithDetails(appointmentId).orElse(null);
        if (appointment.getStatus() != AppointmentStatus.CONFIRMED
                && appointment.getStatus() != AppointmentStatus.CHECKED_IN
                && appointment.getStatus() != AppointmentStatus.WAITING) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "This appointment can no longer be cancelled");
        }
        if (token != null && token.getStatus() != TokenStatus.GENERATED && token.getStatus() != TokenStatus.WAITING) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Cannot cancel once your token has been called");
        }

        boolean wasWaiting = token != null && token.getStatus() == TokenStatus.WAITING;

        appointment.setStatus(AppointmentStatus.CANCELLED);
        appointmentRepository.save(appointment);

        if (token != null) {
            token.setStatus(TokenStatus.CANCELLED);
            queueTokenRepository.save(token);
            if (wasWaiting) {
                recalculateQueueEtas(token.getQueue(), appointment.getDoctor().getAvgConsultMinutes(),
                        "A patient ahead cancelled their appointment");
            }
        }

        log.info("Cancelled appointment id={}", appointmentId);
        return toAppointmentDto(appointment, token);
    }

    // --- Helpers ---

    private LocalTime validateDateAndSlot(LocalDate date, String slotTime) {
        LocalDate today = LocalDate.now();
        if (date.isBefore(today)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Cannot book an appointment in the past");
        }
        if (date.isAfter(today.plusDays(MAX_BOOKING_DAYS_AHEAD))) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Appointments can only be booked up to 30 days ahead");
        }
        LocalTime parsed;
        try {
            parsed = LocalTime.parse(slotTime.trim(), SLOT_KEY_FMT);
        } catch (Exception ex) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Invalid time slot format (expected HH:mm)");
        }
        if (!OPD_SLOTS.contains(parsed)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Selected time is outside OPD hours (9:00 AM – 8:30 PM)");
        }
        if (date.equals(today) && !parsed.isAfter(LocalTime.now())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Selected time slot has already passed");
        }
        return parsed;
    }

    private DoctorQueue getOrCreateQueueForUpdate(DoctorProfile doctor, LocalDate sessionDate) {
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
        boolean hasInRoom = tokens.stream()
                .anyMatch(t -> t.getStatus() == TokenStatus.IN_SERVICE || t.getStatus() == TokenStatus.CALLED);
        double base = hasInRoom ? avgConsultMinutes : 0.0;

        List<QueueToken> waiting = tokens.stream()
                .filter(t -> t.getStatus() == TokenStatus.WAITING)
                .toList();

        for (int i = 0; i < waiting.size(); i++) {
            int waitMin = (int) Math.round(base + i * avgConsultMinutes);
            predictionRepository.save(WaitingTimePrediction.builder()
                    .token(waiting.get(i))
                    .consultMinutes(avgConsultMinutes)
                    .predictedStart(now.plusSeconds(waitMin * 60L))
                    .waitMinutes(waitMin)
                    .changeReason(reason)
                    .modelVersion("fallback-doctor-avg")
                    .fallback(true)
                    .build());
        }
    }

    private void saveInitialPrediction(QueueToken token, DoctorQueue queue, double avgConsultMinutes, String reason) {
        List<QueueToken> tokens = queueTokenRepository.findByQueueIdWithDetails(queue.getId());
        int ahead = (int) tokens.stream()
                .filter(t -> !t.getId().equals(token.getId())
                        && (t.getStatus() == TokenStatus.GENERATED || t.getStatus() == TokenStatus.WAITING))
                .count();
        int waitMin = (int) Math.round(ahead * avgConsultMinutes);
        predictionRepository.save(WaitingTimePrediction.builder()
                .token(token)
                .consultMinutes(avgConsultMinutes)
                .predictedStart(Instant.now().plusSeconds(waitMin * 60L))
                .waitMinutes(waitMin)
                .changeReason(reason)
                .modelVersion("fallback-doctor-avg")
                .fallback(true)
                .build());
    }

    private AppointmentDto toAppointmentDto(Appointment appt, QueueToken token) {
        DoctorProfile doctor = appt.getDoctor();
        var patientUser = appt.getPatient().getUser();
        TokenStatus tokenStatus = token != null ? token.getStatus() : null;

        boolean tokenNotCalled = tokenStatus == null
                || tokenStatus == TokenStatus.GENERATED
                || tokenStatus == TokenStatus.WAITING;

        boolean canReschedule = (appt.getStatus() == AppointmentStatus.CONFIRMED
                || appt.getStatus() == AppointmentStatus.WAITING)
                && tokenNotCalled
                && !"WALK_IN".equals(appt.getSlotTime());

        boolean canCancel = (appt.getStatus() == AppointmentStatus.CONFIRMED
                || appt.getStatus() == AppointmentStatus.CHECKED_IN
                || appt.getStatus() == AppointmentStatus.WAITING)
                && tokenNotCalled;

        boolean canCheckIn = appt.getStatus() == AppointmentStatus.CONFIRMED
                && appt.getAppointmentDate().equals(LocalDate.now());

        int estWait = 0;
        if (token != null) {
            estWait = predictionRepository.findTopByTokenIdOrderByCreatedAtDesc(token.getId())
                    .map(WaitingTimePrediction::getWaitMinutes)
                    .orElse(0);
        }

        return new AppointmentDto(
                appt.getId(),
                token != null ? token.getId() : null,
                token != null ? token.getTokenNumber() : null,
                tokenStatus,
                doctor.getUser().getId(),
                doctor.getUser().getName(),
                doctor.getSpecialization(),
                doctor.getDepartment() != null ? doctor.getDepartment().getName() : "General OPD",
                doctor.getHospital() != null ? doctor.getHospital().getName() : null,
                patientUser.getId(),
                patientUser.getName(),
                patientUser.getPhone(),
                appt.getAppointmentDate(),
                appt.getSlotTime(),
                formatSlotLabel(appt.getSlotTime()),
                appt.getScheduledAt(),
                appt.getStatus(),
                appt.getNotes(),
                canReschedule,
                canCancel,
                canCheckIn,
                estWait,
                appt.getCreatedAt()
        );
    }

    private String formatSlotLabel(String slotTime) {
        if (slotTime == null || slotTime.isBlank() || "WALK_IN".equals(slotTime)) {
            return "Walk-in Queue";
        }
        try {
            return LocalTime.parse(slotTime, SLOT_KEY_FMT).format(SLOT_LABEL_FMT);
        } catch (Exception ex) {
            return slotTime;
        }
    }
}
