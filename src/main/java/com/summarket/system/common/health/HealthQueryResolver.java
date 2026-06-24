package com.summarket.system.common.health;

import org.springframework.graphql.data.method.annotation.QueryMapping;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Controller;

@Controller
public class HealthQueryResolver {

  private final HealthService healthService;

  public HealthQueryResolver(HealthService healthService) {
    this.healthService = healthService;
  }

  @QueryMapping
  @PreAuthorize("permitAll()")
  public HealthStatus health() {
    return healthService.getHealth();
  }
}
