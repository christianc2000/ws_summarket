package com.summarket.system.common.health;

import java.util.LinkedHashMap;
import java.util.Map;
import javax.sql.DataSource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

@Service
public class DatabaseHealthService {

  private final JdbcTemplate jdbcTemplate;

  public DatabaseHealthService(DataSource dataSource) {
    this.jdbcTemplate = new JdbcTemplate(dataSource);
  }

  public DatabaseHealthReport check() {
    Integer ping = jdbcTemplate.queryForObject("SELECT 1", Integer.class);

    Long moduleCount =
        jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM auth.modules WHERE state = 1", Long.class);
    Long roleCount =
        jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM auth.roles WHERE state = 1", Long.class);

    Map<String, Long> schemaTableCounts = new LinkedHashMap<>();
    schemaTableCounts.put(
        "core.companies",
        jdbcTemplate.queryForObject("SELECT COUNT(*) FROM core.companies", Long.class));
    schemaTableCounts.put(
        "auth.users",
        jdbcTemplate.queryForObject("SELECT COUNT(*) FROM auth.users", Long.class));

    return new DatabaseHealthReport(
        ping != null && ping == 1,
        moduleCount == null ? 0L : moduleCount,
        roleCount == null ? 0L : roleCount,
        schemaTableCounts);
  }

  public record DatabaseHealthReport(
      boolean connected,
      long activeModuleCount,
      long activeRoleCount,
      Map<String, Long> schemaTableCounts) {}
}
