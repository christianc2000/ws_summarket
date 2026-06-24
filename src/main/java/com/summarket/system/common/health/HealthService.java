package com.summarket.system.common.health;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

@Service
public class HealthService {

  private final DatabaseHealthService databaseHealthService;
  private final String applicationName;

  public HealthService(
      DatabaseHealthService databaseHealthService,
      @Value("${spring.application.name}") String applicationName) {
    this.databaseHealthService = databaseHealthService;
    this.applicationName = applicationName;
  }

  public HealthStatus getHealth() {
    DatabaseHealthService.DatabaseHealthReport report = databaseHealthService.check();
    String dbStatus = report.connected() ? "UP" : "DOWN";
    String overall = report.connected() ? "UP" : "DOWN";

    return new HealthStatus(
        overall,
        applicationName,
        dbStatus,
        report.activeModuleCount(),
        report.activeRoleCount());
  }
}
