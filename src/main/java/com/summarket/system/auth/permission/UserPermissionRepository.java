package com.summarket.system.auth.permission;

import java.util.HashSet;
import java.util.List;
import java.util.Set;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class UserPermissionRepository {

  private final JdbcTemplate jdbcTemplate;

  public UserPermissionRepository(JdbcTemplate jdbcTemplate) {
    this.jdbcTemplate = jdbcTemplate;
  }

  public Set<String> findEffectivePermissionCodes(String userId) {
    String roleSql =
        """
        SELECT DISTINCT m.code || '.' || p.code
        FROM auth.user_roles ur
        JOIN auth.role_permissions rp ON rp.role_id = ur.role_id AND rp.state = 1
        JOIN auth.permissions p ON p.id = rp.permission_id AND p.state = 1
        JOIN auth.modules m ON m.id = p.module_id AND m.state = 1
        WHERE ur.user_id = ? AND ur.state = 1
        """;

    List<String> fromRoles = jdbcTemplate.queryForList(roleSql, String.class, userId);

    String grantSql =
        """
        SELECT m.code || '.' || p.code
        FROM auth.user_permissions up
        JOIN auth.permissions p ON p.id = up.permission_id AND p.state = 1
        JOIN auth.modules m ON m.id = p.module_id AND m.state = 1
        WHERE up.user_id = ? AND up.state = 1 AND up.is_granted = TRUE
        """;

    String denySql =
        """
        SELECT m.code || '.' || p.code
        FROM auth.user_permissions up
        JOIN auth.permissions p ON p.id = up.permission_id AND p.state = 1
        JOIN auth.modules m ON m.id = p.module_id AND m.state = 1
        WHERE up.user_id = ? AND up.state = 1 AND up.is_granted = FALSE
        """;

    Set<String> effective = new HashSet<>(fromRoles);
    effective.addAll(jdbcTemplate.queryForList(grantSql, String.class, userId));
    jdbcTemplate.queryForList(denySql, String.class, userId).forEach(effective::remove);

    return effective;
  }
}
