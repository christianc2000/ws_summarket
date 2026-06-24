package com.summarket.system.common.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "summarket.security")
public record SecurityProperties(java.util.List<String> publicEndpoints) {

  public SecurityProperties {
    if (publicEndpoints == null) {
      publicEndpoints = java.util.List.of();
    }
  }
}
