package com.summarket.system.auth.seed;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/**
 * Logs seed counts after Flyway migrations. Data is seeded via Flyway V1–V3.
 * Start PostgreSQL with {@code docker compose up -d} before running the API.
 */
@Component
public class DatabaseSeedReportRunner implements ApplicationRunner {

  private static final Logger log = LoggerFactory.getLogger(DatabaseSeedReportRunner.class);

  private final JdbcTemplate jdbcTemplate;

  public DatabaseSeedReportRunner(JdbcTemplate jdbcTemplate) {
    this.jdbcTemplate = jdbcTemplate;
  }

  @Override
  public void run(ApplicationArguments args) {
    try {
      Integer modules = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM auth.modules WHERE state = 1", Integer.class);
      Integer roles = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM auth.roles WHERE state = 1", Integer.class);
      Integer menus = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM auth.menus WHERE state = 1", Integer.class);
      Integer users = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM auth.users WHERE state = 1", Integer.class);
      Integer permissions =
          jdbcTemplate.queryForObject("SELECT COUNT(*) FROM auth.permissions WHERE state = 1", Integer.class);

      log.info(
          "Database seed report — modules: {}, roles: {}, menus: {}, users: {}, permissions: {}",
          modules,
          roles,
          menus,
          users,
          permissions);
    } catch (Exception ex) {
      log.warn("Could not read seed report (is PostgreSQL running?): {}", ex.getMessage());
    }
  }
}
