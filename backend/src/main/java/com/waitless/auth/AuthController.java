package com.waitless.auth;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.waitless.auth.AuthDtos.AdminRegisterRequest;
import com.waitless.auth.AuthDtos.AuthResponse;
import com.waitless.auth.AuthDtos.DoctorRegisterRequest;
import com.waitless.auth.AuthDtos.LoginRequest;
import com.waitless.auth.AuthDtos.PatientRegisterRequest;
import com.waitless.auth.AuthDtos.UpdateProfileRequest;
import com.waitless.auth.AuthDtos.UserSummary;
import com.waitless.security.AuthenticatedUser;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthenticationService authenticationService;

    @PostMapping("/register/patient")
    @ResponseStatus(HttpStatus.CREATED)
    public AuthResponse registerPatient(@Valid @RequestBody PatientRegisterRequest request) {
        return authenticationService.registerPatient(request);
    }

    @PostMapping("/register/doctor")
    @ResponseStatus(HttpStatus.CREATED)
    public AuthResponse registerDoctor(@Valid @RequestBody DoctorRegisterRequest request) {
        return authenticationService.registerDoctor(request);
    }

    @PostMapping("/register/admin")
    @ResponseStatus(HttpStatus.CREATED)
    public AuthResponse registerAdmin(@Valid @RequestBody AdminRegisterRequest request) {
        return authenticationService.registerAdmin(request);
    }

    @PostMapping("/login")
    public AuthResponse login(@Valid @RequestBody LoginRequest request) {
        return authenticationService.login(request);
    }

    @GetMapping("/me")
    public UserSummary me(@AuthenticationPrincipal AuthenticatedUser currentUser) {
        return authenticationService.getCurrentUser(currentUser.userId());
    }

    @PutMapping("/me")
    public UserSummary updateProfile(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody UpdateProfileRequest request
    ) {
        return authenticationService.updateProfile(currentUser.userId(), request);
    }
}
