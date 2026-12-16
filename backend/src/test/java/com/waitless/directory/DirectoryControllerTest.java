package com.waitless.directory;

import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import com.waitless.common.exception.ApiException;
import com.waitless.common.exception.GlobalExceptionHandler;
import com.waitless.directory.DirectoryDtos.DepartmentDto;
import com.waitless.directory.DirectoryDtos.DoctorDto;
import com.waitless.directory.DirectoryDtos.HospitalDto;
import com.waitless.security.AuthenticatedUser;
import com.waitless.security.JwtAuthenticationFilter;
import com.waitless.security.JwtService;
import com.waitless.security.SecurityConfig;
import com.waitless.user.Role;

@WebMvcTest({HospitalController.class, DepartmentController.class, DoctorDirectoryController.class})
@Import({SecurityConfig.class, JwtAuthenticationFilter.class, GlobalExceptionHandler.class})
class DirectoryControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private DirectoryService directoryService;

    @MockitoBean
    private JwtService jwtService;

    @Test
    void listHospitalsAndDepartmentsArePublic() throws Exception {
        UUID hId = UUID.randomUUID();
        UUID depId = UUID.randomUUID();
        when(directoryService.listHospitals(isNull()))
                .thenReturn(List.of(new HospitalDto(hId, "Aziz Bhatti Shaheed Hospital", "Bhimber Road, Gujrat", 14)));
        when(directoryService.listDepartments(isNull()))
                .thenReturn(List.of(new DepartmentDto(depId, "Cardiology", "Heart & blood pressure care", 2)));

        mockMvc.perform(get("/api/hospitals"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].name").value("Aziz Bhatti Shaheed Hospital"))
                .andExpect(jsonPath("$[0].doctorCount").value(14));

        mockMvc.perform(get("/api/departments"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].name").value("Cardiology"))
                .andExpect(jsonPath("$[0].doctorCount").value(2));
    }

    @Test
    void listDoctorsRequiresAuthAndFiltersByDepartment() throws Exception {
        mockMvc.perform(get("/api/doctors"))
                .andExpect(status().isUnauthorized());

        UUID patientId = UUID.randomUUID();
        UUID hospitalId = UUID.randomUUID();
        UUID deptId = UUID.randomUUID();
        UUID doctorId = UUID.randomUUID();
        when(jwtService.parseToken("valid-token"))
                .thenReturn(new AuthenticatedUser(patientId, "patient@waitless.com", Role.PATIENT, "Ali Raza"));
        when(directoryService.listDoctors(eq(deptId), isNull(), isNull(), isNull(), eq(false)))
                .thenReturn(List.of(new DoctorDto(
                        doctorId, "Dr. Usman Tariq", "Heart Specialist",
                        deptId, "Cardiology", false,
                        hospitalId, "Aziz Bhatti Shaheed Hospital", "Bhimber Road, Gujrat",
                        9.0, true
                )));

        mockMvc.perform(get("/api/doctors")
                        .param("departmentId", deptId.toString())
                        .header(HttpHeaders.AUTHORIZATION, "Bearer valid-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].name").value("Dr. Usman Tariq"))
                .andExpect(jsonPath("$[0].departmentName").value("Cardiology"))
                .andExpect(jsonPath("$[0].available").value(true));
    }

    @Test
    void listDepartmentDoctorsReturns404ForUnknownDepartment() throws Exception {
        UUID unknownId = UUID.randomUUID();
        when(directoryService.listDoctors(eq(unknownId), isNull(), isNull(), isNull(), eq(false)))
                .thenThrow(new ApiException(HttpStatus.NOT_FOUND, "Department not found"));

        mockMvc.perform(get("/api/departments/{id}/doctors", unknownId))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.message").value("Department not found"));
    }
}
