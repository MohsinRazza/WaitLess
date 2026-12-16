package com.waitless.auth;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import com.waitless.auth.AuthDtos.AuthResponse;
import com.waitless.auth.AuthDtos.UserSummary;
import com.waitless.common.exception.ApiException;
import com.waitless.common.exception.GlobalExceptionHandler;
import com.waitless.security.AuthenticatedUser;
import com.waitless.security.JwtAuthenticationFilter;
import com.waitless.security.JwtService;
import com.waitless.security.SecurityConfig;
import com.waitless.user.Role;

import io.jsonwebtoken.MalformedJwtException;

@WebMvcTest(AuthController.class)
@Import({SecurityConfig.class, JwtAuthenticationFilter.class, GlobalExceptionHandler.class})
class AuthControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AuthenticationService authenticationService;

    @MockitoBean
    private JwtService jwtService;

    @Test
    void registerPatientReturns201() throws Exception {
        UUID id = UUID.randomUUID();
        UserSummary summary = new UserSummary(
                id, "Ali Raza", "ali@example.com", "+923001234567",
                Role.PATIENT, LocalDate.of(1998, 5, 14), null, null, null, null, null, null
        );
        when(authenticationService.registerPatient(any())).thenReturn(new AuthResponse("jwt-token", summary));

        mockMvc.perform(post("/api/auth/register/patient")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "name": "Ali Raza",
                                  "email": "ali@example.com",
                                  "phone": "+923001234567",
                                  "password": "password123",
                                  "dateOfBirth": "1998-05-14"
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.token").value("jwt-token"))
                .andExpect(jsonPath("$.user.email").value("ali@example.com"))
                .andExpect(jsonPath("$.user.role").value("PATIENT"));
    }

    @Test
    void registerPatientReturns400OnValidationError() throws Exception {
        mockMvc.perform(post("/api/auth/register/patient")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "name": "",
                                  "email": "not-an-email",
                                  "phone": "",
                                  "password": "123"
                                }
                                """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("Validation Error"));
    }

    @Test
    void loginReturns200AndHandlesUnauthorized() throws Exception {
        UUID id = UUID.randomUUID();
        UserSummary summary = new UserSummary(
                id, "Ali Raza", "ali@example.com", "+923001234567",
                Role.PATIENT, null, null, null, null, null, null, null
        );
        when(authenticationService.login(any()))
                .thenReturn(new AuthResponse("jwt-token", summary))
                .thenThrow(new ApiException(HttpStatus.UNAUTHORIZED, "Invalid email/phone or password"));

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "identifier": "ali@example.com",
                                  "password": "password123"
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.token").value("jwt-token"));

        mockMvc.perform(post("/api/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "identifier": "ali@example.com",
                                  "password": "wrong"
                                }
                                """))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.message").value("Invalid email/phone or password"));
    }

    @Test
    void meRequiresValidBearerToken() throws Exception {
        mockMvc.perform(get("/api/auth/me"))
                .andExpect(status().isUnauthorized());

        when(jwtService.parseToken("bad-token")).thenThrow(new MalformedJwtException("bad"));
        mockMvc.perform(get("/api/auth/me")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer bad-token"))
                .andExpect(status().isUnauthorized());

        UUID userId = UUID.randomUUID();
        when(jwtService.parseToken("valid-token"))
                .thenReturn(new AuthenticatedUser(userId, "ali@example.com", Role.PATIENT, "Ali Raza"));
        when(authenticationService.getCurrentUser(userId))
                .thenReturn(new UserSummary(userId, "Ali Raza", "ali@example.com", "+923001234567",
                        Role.PATIENT, null, null, null, null, null, null, null));

        mockMvc.perform(get("/api/auth/me")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer valid-token"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(userId.toString()))
                .andExpect(jsonPath("$.name").value("Ali Raza"));
    }

    @Test
    void updateProfileRequiresTokenAndReturnsUpdatedSummary() throws Exception {
        UUID userId = UUID.randomUUID();
        when(jwtService.parseToken("valid-token"))
                .thenReturn(new AuthenticatedUser(userId, "ali@example.com", Role.PATIENT, "Ali Raza"));
        when(authenticationService.updateProfile(eq(userId), any()))
                .thenReturn(new UserSummary(userId, "Ali Updated", "ali@example.com", "+923009998877",
                        Role.PATIENT, LocalDate.of(1998, 5, 14), null, null, null, null, null, null));

        mockMvc.perform(put("/api/auth/me")
                        .header(HttpHeaders.AUTHORIZATION, "Bearer valid-token")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "name": "Ali Updated",
                                  "phone": "+923009998877",
                                  "dateOfBirth": "1998-05-14"
                                }
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("Ali Updated"))
                .andExpect(jsonPath("$.phone").value("+923009998877"));
    }
}
