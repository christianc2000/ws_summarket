package com.summarket.system.auth.security.dto;

import com.summarket.system.auth.security.AuthService;
import java.util.List;

public record AuthPayload(
    String accessToken,
    String refreshToken,
    long expiresIn,
    UserProfile user) {

  public static AuthPayload from(AuthService.AuthTokens tokens) {
    return new AuthPayload(
        tokens.accessToken(),
        tokens.refreshToken(),
        tokens.expiresInSeconds(),
        new UserProfile(
            tokens.userId(),
            tokens.email(),
            tokens.displayName(),
            tokens.permissions()));
  }
}
