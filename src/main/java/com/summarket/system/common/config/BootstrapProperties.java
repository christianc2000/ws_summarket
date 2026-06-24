package com.summarket.system.common.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.validation.annotation.Validated;

@Validated
@ConfigurationProperties(prefix = "summarket.security.bootstrap")
public record BootstrapProperties(
    boolean enabled, String adminEmail, String adminPassword, String adminDisplayName) {

  public BootstrapProperties {
    if (adminEmail == null) {
      adminEmail = "admin@summarket.local";
    }
    if (adminPassword == null) {
      adminPassword = "ChangeMe123!";
    }
    if (adminDisplayName == null) {
      adminDisplayName = "System Administrator";
    }
  }
}
