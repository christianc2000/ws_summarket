package com.summarket.system.auth.security;

import com.summarket.system.auth.role.Role;
import com.summarket.system.auth.role.RoleRepository;
import com.summarket.system.auth.user.User;
import com.summarket.system.auth.user.UserRepository;
import com.summarket.system.common.config.BootstrapProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
public class SecurityBootstrapRunner implements ApplicationRunner {

  private static final Logger log = LoggerFactory.getLogger(SecurityBootstrapRunner.class);

  private final BootstrapProperties bootstrapProperties;
  private final UserRepository userRepository;
  private final RoleRepository roleRepository;
  private final PasswordEncoder passwordEncoder;
  private final JdbcTemplate jdbcTemplate;

  public SecurityBootstrapRunner(
      BootstrapProperties bootstrapProperties,
      UserRepository userRepository,
      RoleRepository roleRepository,
      PasswordEncoder passwordEncoder,
      JdbcTemplate jdbcTemplate) {
    this.bootstrapProperties = bootstrapProperties;
    this.userRepository = userRepository;
    this.roleRepository = roleRepository;
    this.passwordEncoder = passwordEncoder;
    this.jdbcTemplate = jdbcTemplate;
  }

  @Override
  @Transactional
  public void run(ApplicationArguments args) {
    if (!bootstrapProperties.enabled()) {
      return;
    }
    if (userRepository.count() > 0) {
      return;
    }

    String email = bootstrapProperties.adminEmail().trim().toLowerCase();
    if (bootstrapProperties.adminPassword().length() < 8) {
      throw new IllegalStateException("Bootstrap admin password must be at least 8 characters");
    }

    User admin = new User();
    admin.setEmail(email);
    admin.setDisplayName(bootstrapProperties.adminDisplayName());
    admin.setPasswordHash(passwordEncoder.encode(bootstrapProperties.adminPassword()));
    admin.setStatus(1);
    admin.setState(1);
    userRepository.saveAndFlush(admin);

    Role adminRole =
        roleRepository.findAllActive().stream()
            .filter(role -> "admin".equals(role.getCode()))
            .findFirst()
            .orElseThrow(() -> new IllegalStateException("Admin role not found in database"));

    jdbcTemplate.update(
        """
        INSERT INTO auth.user_roles (id, user_id, role_id, status, state, created_at, updated_at)
        VALUES (public.generate_public_id(), ?, ?, 1, 1, NOW(), NOW())
        """,
        admin.getId(),
        adminRole.getId());

    log.warn(
        "Bootstrap admin user created: {} — change password after first login", admin.getEmail());
  }
}
