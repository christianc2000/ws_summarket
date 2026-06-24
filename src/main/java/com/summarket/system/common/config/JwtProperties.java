package com.summarket.system.common.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.validation.annotation.Validated;

@Validated
@ConfigurationProperties(prefix = "summarket.jwt")
public record JwtProperties(
    String secret,
    String issuer,
    long accessTokenMinutes,
    long refreshTokenDays) {

  public JwtProperties {
    if (secret == null || secret.length() < 32) {
      throw new IllegalArgumentException(
          "summarket.jwt.secret must be at least 32 characters");
    }
    if (issuer == null || issuer.isBlank()) {
      issuer = "ws-summarket";
    }
    if (accessTokenMinutes <= 0) {
      accessTokenMinutes = 15;
    }
    if (refreshTokenDays <= 0) {
      refreshTokenDays = 7;
    }
  }
}
