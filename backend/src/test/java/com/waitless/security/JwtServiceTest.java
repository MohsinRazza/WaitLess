package com.waitless.security;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.util.UUID;

import org.junit.jupiter.api.Test;

import com.waitless.user.Role;
import com.waitless.user.User;

import io.jsonwebtoken.JwtException;

class JwtServiceTest {

    private static final String SECRET = "test-secret-key-at-least-32-characters-long-12345";

    @Test
    void generateAndParseTokenPreservesUserClaims() {
        JwtService jwtService = new JwtService(SECRET, 60);
        UUID userId = UUID.randomUUID();
        User user = User.builder()
                .id(userId)
                .name("Ali Raza")
                .email("ali@example.com")
                .phone("+923001234567")
                .passwordHash("hashed")
                .role(Role.PATIENT)
                .build();

        String token = jwtService.generateToken(user);
        AuthenticatedUser parsed = jwtService.parseToken(token);

        assertThat(parsed.userId()).isEqualTo(userId);
        assertThat(parsed.email()).isEqualTo("ali@example.com");
        assertThat(parsed.role()).isEqualTo(Role.PATIENT);
        assertThat(parsed.name()).isEqualTo("Ali Raza");
    }

    @Test
    void parseTokenRejectsTamperedToken() {
        JwtService jwtService = new JwtService(SECRET, 60);
        User user = User.builder()
                .id(UUID.randomUUID())
                .name("Dr. Usman")
                .email("usman@example.com")
                .phone("+923009998877")
                .passwordHash("hashed")
                .role(Role.DOCTOR)
                .build();

        String token = jwtService.generateToken(user) + "tampered";

        assertThatThrownBy(() -> jwtService.parseToken(token))
                .isInstanceOf(JwtException.class);
    }

    @Test
    void parseTokenRejectsExpiredToken() {
        JwtService jwtService = new JwtService(SECRET, -5);
        User user = User.builder()
                .id(UUID.randomUUID())
                .name("Admin User")
                .email("admin@example.com")
                .phone("+923007776655")
                .passwordHash("hashed")
                .role(Role.ADMIN)
                .build();

        String token = jwtService.generateToken(user);

        assertThatThrownBy(() -> jwtService.parseToken(token))
                .isInstanceOf(JwtException.class);
    }
}
