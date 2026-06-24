package com.summarket.system.common.health;

public record HealthStatus(
    String status,
    String application,
    String database,
    long activeModules,
    long activeRoles) {}
