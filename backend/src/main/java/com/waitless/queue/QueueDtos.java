package com.waitless.queue;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import jakarta.validation.constraints.NotNull;

public final class QueueDtos {
    private QueueDtos() {
    }

    public record CreateTicketRequest(
            @NotNull(message = "Doctor is required") UUID doctorId
    ) {
    }

    public record AvailabilityRequest(
            @NotNull(message = "Availability flag is required") Boolean available
    ) {
    }

    public record QueuePreviewDto(
            UUID doctorId,
            String doctorName,
            String specialization,
            String departmentName,
            String hospitalName,
            boolean available,
            String nowServing,
            int waitingCount,
            int estimatedWaitMinutes,
            Instant predictedStart,
            double avgConsultMinutes
    ) {
    }

    public record PatientTicketDto(
            UUID tokenId,
            UUID appointmentId,
            UUID queueId,
            LocalDate sessionDate,
            String tokenNumber,
            TokenStatus status,
            boolean priority,
            String priorityReason,
            UUID doctorId,
            String doctorName,
            String specialization,
            String departmentName,
            String hospitalName,
            String nowServing,
            int patientsAhead,
            int estimatedWaitMinutes,
            Instant predictedStart,
            String changeReason,
            boolean fallback,
            Instant issuedAt,
            Instant calledAt,
            Instant startedAt,
            Instant completedAt
    ) {
    }

    public record DoctorQueueItemDto(
            UUID tokenId,
            UUID appointmentId,
            String tokenNumber,
            TokenStatus status,
            boolean priority,
            String priorityReason,
            UUID patientId,
            String patientName,
            String patientPhone,
            int estimatedWaitMinutes,
            Instant issuedAt,
            Instant calledAt,
            Instant startedAt,
            Instant completedAt
    ) {
    }

    public record DoctorQueueBoardDto(
            UUID queueId,
            LocalDate sessionDate,
            QueueStatus queueStatus,
            UUID doctorId,
            String doctorName,
            String specialization,
            String departmentName,
            boolean available,
            double avgConsultMinutes,
            DoctorQueueItemDto currentToken,
            List<DoctorQueueItemDto> waitingTokens,
            List<DoctorQueueItemDto> skippedTokens,
            int completedCount,
            int waitingCount,
            int totalToday
    ) {
    }
}
