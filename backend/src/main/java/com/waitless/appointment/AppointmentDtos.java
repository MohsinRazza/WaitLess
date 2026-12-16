package com.waitless.appointment;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import com.waitless.queue.TokenStatus;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public final class AppointmentDtos {
    private AppointmentDtos() {
    }

    public record BookAppointmentRequest(
            @NotNull(message = "Doctor is required") UUID doctorId,
            @NotNull(message = "Appointment date is required") LocalDate date,
            @NotBlank(message = "Time slot is required") String slotTime,
            @Size(max = 255, message = "Notes must be at most 255 characters") String notes
    ) {
    }

    public record RescheduleAppointmentRequest(
            @NotNull(message = "New date is required") LocalDate date,
            @NotBlank(message = "New time slot is required") String slotTime
    ) {
    }

    public record TimeSlotDto(
            String time,
            String label,
            boolean available,
            String reason
    ) {
    }

    public record DoctorSlotsDto(
            UUID doctorId,
            String doctorName,
            String specialization,
            String departmentName,
            String hospitalName,
            boolean doctorAvailable,
            double avgConsultMinutes,
            LocalDate date,
            int waitingCount,
            int estimatedWaitMinutes,
            List<TimeSlotDto> slots
    ) {
    }

    public record AppointmentDto(
            UUID appointmentId,
            UUID tokenId,
            String tokenNumber,
            TokenStatus tokenStatus,
            UUID doctorId,
            String doctorName,
            String specialization,
            String departmentName,
            String hospitalName,
            UUID patientId,
            String patientName,
            String patientPhone,
            LocalDate appointmentDate,
            String slotTime,
            String slotLabel,
            Instant scheduledAt,
            AppointmentStatus status,
            String notes,
            boolean canReschedule,
            boolean canCancel,
            boolean canCheckIn,
            int estimatedWaitMinutes,
            Instant createdAt
    ) {
    }
}
