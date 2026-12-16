package com.waitless.queue;

import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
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

import com.waitless.common.exception.GlobalExceptionHandler;
import com.waitless.queue.QueueDtos.DoctorQueueBoardDto;
import com.waitless.queue.QueueDtos.DoctorQueueItemDto;
import com.waitless.queue.QueueDtos.PatientTicketDto;
import com.waitless.queue.QueueDtos.QueuePreviewDto;
import com.waitless.security.AuthenticatedUser;
import com.waitless.security.JwtAuthenticationFilter;
import com.waitless.security.JwtService;
import com.waitless.security.SecurityConfig;
import com.waitless.user.Role;

@WebMvcTest({QueueController.class, DoctorQueueController.class})
@Import({SecurityConfig.class, JwtAuthenticationFilter.class, GlobalExceptionHandler.class})
class QueueControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private QueueService queueService;

    @MockitoBean
    private JwtService jwtService;

    @Test
    void patientCanPreviewAndIssueTicketAndDoctorIsForbidden() throws Exception {
        UUID patientId = UUID.randomUUID();
        UUID doctorId = UUID.randomUUID();
        UUID tokenId = UUID.randomUUID();
        UUID apptId = UUID.randomUUID();
        UUID queueId = UUID.randomUUID();

        when(jwtService.parseToken("patient-jwt"))
                .thenReturn(new AuthenticatedUser(patientId, "patient@waitless.com", Role.PATIENT, "Ali Raza"));
        when(jwtService.parseToken("doctor-jwt"))
                .thenReturn(new AuthenticatedUser(doctorId, "doctor@waitless.com", Role.DOCTOR, "Dr. Usman"));

        when(queueService.getQueuePreview(doctorId)).thenReturn(new QueuePreviewDto(
                doctorId, "Dr. Usman", "Heart Specialist", "Cardiology", "Aziz Bhatti Shaheed Hospital",
                true, "T-01", 2, 18, Instant.now(), 9.0
        ));
        when(queueService.issueTicket(eq(patientId), eq(doctorId))).thenReturn(new PatientTicketDto(
                tokenId, apptId, queueId, LocalDate.now(), "T-03", TokenStatus.WAITING,
                false, null, doctorId, "Dr. Usman", "Heart Specialist", "Cardiology",
                "Aziz Bhatti Shaheed Hospital", "T-01", 2, 18, Instant.now(),
                "Estimated using doctor's average consultation time", true,
                Instant.now(), null, null, null
        ));

        mockMvc.perform(get("/api/queue/doctors/{id}/preview", doctorId)
                        .header(HttpHeaders.AUTHORIZATION, "Bearer patient-jwt"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.waitingCount").value(2))
                .andExpect(jsonPath("$.estimatedWaitMinutes").value(18));

        mockMvc.perform(post("/api/queue/tickets")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer patient-jwt")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"doctorId\": \"" + doctorId + "\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.tokenNumber").value("T-03"))
                .andExpect(jsonPath("$.status").value("WAITING"));

        mockMvc.perform(post("/api/queue/tickets")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer doctor-jwt")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"doctorId\": \"" + doctorId + "\"}"))
                .andExpect(status().isForbidden());
    }

    @Test
    void doctorCanViewAndCallNextWhilePatientIsForbidden() throws Exception {
        UUID doctorId = UUID.randomUUID();
        UUID patientId = UUID.randomUUID();
        UUID queueId = UUID.randomUUID();
        UUID tokenId = UUID.randomUUID();
        UUID apptId = UUID.randomUUID();

        when(jwtService.parseToken("doctor-jwt"))
                .thenReturn(new AuthenticatedUser(doctorId, "doctor@waitless.com", Role.DOCTOR, "Dr. Usman"));
        when(jwtService.parseToken("patient-jwt"))
                .thenReturn(new AuthenticatedUser(patientId, "patient@waitless.com", Role.PATIENT, "Ali Raza"));

        DoctorQueueItemDto calledItem = new DoctorQueueItemDto(
                tokenId, apptId, "T-01", TokenStatus.CALLED, false, null,
                patientId, "Ali Raza", "+923003333333", 0, Instant.now(), Instant.now(), null, null
        );
        DoctorQueueBoardDto board = new DoctorQueueBoardDto(
                queueId, LocalDate.now(), QueueStatus.OPEN, doctorId, "Dr. Usman",
                "Heart Specialist", "Cardiology", true, 9.0, calledItem,
                List.of(), List.of(), 0, 0, 1
        );
        when(queueService.callNextPatient(doctorId)).thenReturn(board);

        mockMvc.perform(post("/api/doctor/queue/call-next")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer doctor-jwt"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.currentToken.tokenNumber").value("T-01"))
                .andExpect(jsonPath("$.currentToken.status").value("CALLED"));

        mockMvc.perform(get("/api/doctor/queue/today")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer patient-jwt"))
                .andExpect(status().isForbidden());
    }
}
