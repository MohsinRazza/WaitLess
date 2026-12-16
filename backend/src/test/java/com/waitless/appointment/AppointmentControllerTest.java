package com.waitless.appointment;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import com.waitless.appointment.AppointmentDtos.AppointmentDto;
import com.waitless.appointment.AppointmentDtos.DoctorSlotsDto;
import com.waitless.appointment.AppointmentDtos.TimeSlotDto;
import com.waitless.common.exception.GlobalExceptionHandler;
import com.waitless.queue.TokenStatus;
import com.waitless.security.AuthenticatedUser;
import com.waitless.security.JwtAuthenticationFilter;
import com.waitless.security.JwtService;
import com.waitless.security.SecurityConfig;
import com.waitless.user.Role;

@WebMvcTest({AppointmentController.class, DoctorAppointmentController.class})
@Import({SecurityConfig.class, JwtAuthenticationFilter.class, GlobalExceptionHandler.class})
class AppointmentControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AppointmentService appointmentService;

    @MockitoBean
    private JwtService jwtService;

    @Test
    void patientCanViewSlotsBookAndReschedule() throws Exception {
        UUID patientId = UUID.randomUUID();
        UUID doctorId = UUID.randomUUID();
        UUID apptId = UUID.randomUUID();
        UUID tokenId = UUID.randomUUID();
        LocalDate tomorrow = LocalDate.now().plusDays(1);

        when(jwtService.parseToken("patient-jwt"))
                .thenReturn(new AuthenticatedUser(patientId, "patient@waitless.com", Role.PATIENT, "Ali Raza"));

        when(appointmentService.getDoctorSlots(doctorId, tomorrow)).thenReturn(new DoctorSlotsDto(
                doctorId, "Dr. Usman Tariq", "Heart Specialist", "Cardiology",
                "Aziz Bhatti Shaheed Hospital", true, 9.0, tomorrow, 1, 9,
                List.of(new TimeSlotDto("10:00", "10:00 AM", true, null))
        ));

        AppointmentDto booked = new AppointmentDto(
                apptId, tokenId, "T-01", TokenStatus.GENERATED,
                doctorId, "Dr. Usman Tariq", "Heart Specialist", "Cardiology",
                "Aziz Bhatti Shaheed Hospital", patientId, "Ali Raza", "+923003333333",
                tomorrow, "10:00", "10:00 AM", Instant.now(),
                AppointmentStatus.CONFIRMED, "Checkup", true, true, false, 0, Instant.now()
        );
        when(appointmentService.bookAppointment(eq(patientId), any())).thenReturn(booked);
        when(appointmentService.rescheduleAppointment(eq(patientId), eq(apptId), any())).thenReturn(booked);

        mockMvc.perform(get("/api/appointments/doctors/{id}/slots", doctorId)
                        .param("date", tomorrow.toString())
                        .header(HttpHeaders.AUTHORIZATION, "Bearer patient-jwt"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.slots[0].time").value("10:00"))
                .andExpect(jsonPath("$.slots[0].available").value(true));

        mockMvc.perform(post("/api/appointments")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer patient-jwt")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "doctorId": "%s",
                                  "date": "%s",
                                  "slotTime": "10:00",
                                  "notes": "Checkup"
                                }
                                """.formatted(doctorId, tomorrow)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.tokenNumber").value("T-01"))
                .andExpect(jsonPath("$.status").value("CONFIRMED"));

        mockMvc.perform(put("/api/appointments/{id}/reschedule", apptId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer patient-jwt")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "date": "%s",
                                  "slotTime": "10:30"
                                }
                                """.formatted(tomorrow)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.appointmentId").value(apptId.toString()));
    }

    @Test
    void doctorAppointmentsEndpointEnforcesRole() throws Exception {
        UUID doctorId = UUID.randomUUID();
        UUID patientId = UUID.randomUUID();

        when(jwtService.parseToken("doctor-jwt"))
                .thenReturn(new AuthenticatedUser(doctorId, "doctor@waitless.com", Role.DOCTOR, "Dr. Usman"));
        when(jwtService.parseToken("patient-jwt"))
                .thenReturn(new AuthenticatedUser(patientId, "patient@waitless.com", Role.PATIENT, "Ali Raza"));
        when(appointmentService.getDoctorAppointments(doctorId, null)).thenReturn(List.of());

        mockMvc.perform(get("/api/doctor/appointments")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer doctor-jwt"))
                .andExpect(status().isOk());

        mockMvc.perform(get("/api/doctor/appointments")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer patient-jwt"))
                .andExpect(status().isForbidden());
    }
}
