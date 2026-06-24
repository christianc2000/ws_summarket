package com.summarket.system.auth.menu;

import com.summarket.system.auth.menu.dto.MenuNodeDto;
import com.summarket.system.common.security.PermissionCodes;
import com.summarket.system.common.security.SecurityUtils;
import java.util.List;
import org.springframework.graphql.data.method.annotation.QueryMapping;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Controller;

@Controller
public class MenuQueryResolver {

  private final MenuService menuService;

  public MenuQueryResolver(MenuService menuService) {
    this.menuService = menuService;
  }

  @QueryMapping
  @PreAuthorize("isAuthenticated()")
  public List<MenuNodeDto> myMenus() {
    return menuService.getMenusForUser(SecurityUtils.requireCurrentUserId());
  }

  @QueryMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.AUTH_MENU_VIEW + "')")
  public List<MenuNodeDto> menus() {
    return menuService.getMenusForUser(SecurityUtils.requireCurrentUserId());
  }
}
