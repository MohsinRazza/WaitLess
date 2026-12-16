package com.waitless.appointment;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.waitless.appointment.AppointmentDtos.AppointmentDto;
import com.waitless.appointment.AppointmentDtos.BookAppointmentRequest;
import com.waitless.appointment.AppointmentDtos.DoctorSlotsDto;
import com.waitless.appointment.AppointmentDtos.RescheduleAppointmentRequest;
import com.waitless.security.AuthenticatedUser;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/appointments")
@RequiredArgsConstructor
public class AppointmentController {

    private final AppointmentService appointmentService;

    @GetMapping("/doctors/{doctorId}/slots")
    public DoctorSlotsDto getDoctorSlots(
            @PathVariable UUID doctorId,
            @RequestParam(name = "date", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date
    ) {
        return appointmentService.getDoctorSlots(doctorId, date);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasRole('PATIENT')")
    public AppointmentDto bookAppointment(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody BookAppointmentRequest request
    ) {
        return appointmentService.bookAppointment(currentUser.userId(), request);
    }

    @GetMapping("/my")
    @PreAuthorize("hasRole('PATIENT')")
    public List<AppointmentDto> myAppointments(@AuthenticationPrincipal AuthenticatedUser currentUser) {
        return appointmentService.getPatientAppointments(currentUser.userId());
    }

    @PutMapping("/{appointmentId}/reschedule")
    @PreAuthorize("hasRole('PATIENT')")
    public AppointmentDto reschedule(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID appointmentId,
            @Valid @RequestBody RescheduleAppointmentRequest request
    ) {
        return appointmentService.rescheduleAppointment(currentUser.userId(), appointmentId, request);
    }

    @PostMapping("/{appointmentId}/check-in")
    @PreAuthorize("hasRole('PATIENT')")
    public AppointmentDto checkIn(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID appointmentId
    ) {
        return appointmentService.checkInAppointment(currentUser.userId(), appointmentId);
    }

    @PostMapping("/{appointmentId}/cancel")
    @PreAuthorize("hasRole('PATIENT')")
    public AppointmentDto cancel(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID appointmentId
    ) {
        return appointmentService.cancelAppointment(currentUser.userId(), appointmentId);
    }
}
