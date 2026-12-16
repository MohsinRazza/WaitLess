package com.waitless.security;

import java.util.UUID;

import com.waitless.user.Role;

public record AuthenticatedUser(
        UUID userId,
        String email,
        Role role,
        String name
) {
}
