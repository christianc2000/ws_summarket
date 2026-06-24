package com.summarket.system.auth.security.dto;

import jakarta.validation.constraints.NotBlank;

public record RefreshTokenInput(@NotBlank String refreshToken) {}
