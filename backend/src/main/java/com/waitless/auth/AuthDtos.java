package com.waitless.auth;

import java.time.LocalDate;
import java.util.UUID;

import com.waitless.user.Role;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public final class AuthDtos {
    private AuthDtos() {
    }

    public record LoginRequest(
            @NotBlank(message = "Email or phone is required") String identifier,
            @NotBlank(message = "Password is required") String password
    ) {
    }

    public record PatientRegisterRequest(
            @NotBlank(message = "Name is required") String name,
            @NotBlank(message = "Email is required") @Email(message = "Invalid email") String email,
            @NotBlank(message = "Phone is required") String phone,
            @NotBlank(message = "Password is required") @Size(min = 6, message = "Password must be at least 6 characters") String password,
            LocalDate dateOfBirth
    ) {
    }

    public record DoctorRegisterRequest(
            @NotBlank(message = "Name is required") String name,
            @NotBlank(message = "Email is required") @Email(message = "Invalid email") String email,
            @NotBlank(message = "Phone is required") String phone,
            @NotBlank(message = "Password is required") @Size(min = 6, message = "Password must be at least 6 characters") String password,
            @NotBlank(message = "Specialization is required") String specialization,
            boolean solo,
            UUID hospitalId,
            UUID departmentId
    ) {
    }

    public record AdminRegisterRequest(
            @NotBlank(message = "Admin name is required") String name,
            @NotBlank(message = "Email is required") @Email(message = "Invalid email") String email,
            @NotBlank(message = "Phone is required") String phone,
            @NotBlank(message = "Password is required") @Size(min = 6, message = "Password must be at least 6 characters") String password,
            @NotBlank(message = "Hospital name is required") String hospitalName,
            @NotBlank(message = "Hospital address is required") String hospitalAddress
    ) {
    }

    public record UpdateProfileRequest(
            @NotBlank(message = "Name is required") String name,
            @NotBlank(message = "Phone is required") String phone,
            LocalDate dateOfBirth
    ) {
    }

    public record UserSummary(
            UUID id,
            String name,
            String email,
            String phone,
            Role role,
            LocalDate dateOfBirth,
            String specialization,
            Boolean solo,
            UUID hospitalId,
            String hospitalName,
            UUID departmentId,
            String departmentName
    ) {
    }

    public record AuthResponse(
            String token,
            UserSummary user
    ) {
    }
}
