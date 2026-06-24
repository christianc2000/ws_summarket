package com.summarket.system.auth.menu;

import java.util.List;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

@Repository
public class MenuRepository {

  private static final RowMapper<MenuRow> ROW_MAPPER =
      (rs, rowNum) ->
          new MenuRow(
              rs.getString("id"),
              rs.getString("parent_id"),
              rs.getString("code"),
              rs.getString("name"),
              rs.getString("route_path"),
              rs.getString("icon"),
              rs.getInt("menu_type"),
              rs.getInt("sort_order"),
              rs.getString("permission_key"));

  private final JdbcTemplate jdbcTemplate;

  public MenuRepository(JdbcTemplate jdbcTemplate) {
    this.jdbcTemplate = jdbcTemplate;
  }

  public List<MenuRow> findAllActiveWithPermissions() {
    String sql =
        """
        SELECT m.id,
               m.parent_id,
               m.code,
               m.name,
               m.route_path,
               m.icon,
               m.menu_type,
               m.sort_order,
               CASE
                 WHEN p.id IS NULL THEN NULL
                 ELSE mod.code || '.' || p.code
               END AS permission_key
        FROM auth.menus m
        JOIN auth.modules mod ON mod.id = m.module_id AND mod.state = 1
        LEFT JOIN auth.permissions p ON p.id = m.permission_id AND p.state = 1
        WHERE m.state = 1
        ORDER BY m.sort_order, m.name
        """;

    return jdbcTemplate.query(sql, ROW_MAPPER);
  }

  public record MenuRow(
      String id,
      String parentId,
      String code,
      String name,
      String routePath,
      String icon,
      int menuType,
      int sortOrder,
      String permissionKey) {}
}
