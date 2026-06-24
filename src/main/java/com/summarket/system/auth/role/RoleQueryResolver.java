package com.summarket.system.auth.role;

import com.summarket.system.auth.role.dto.RoleDto;
import java.util.List;
import com.summarket.system.common.security.PermissionCodes;
import org.springframework.graphql.data.method.annotation.QueryMapping;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Controller;

@Controller
public class RoleQueryResolver {

  private final RoleService roleService;

  public RoleQueryResolver(RoleService roleService) {
    this.roleService = roleService;
  }

  @QueryMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.AUTH_ROLE_VIEW + "')")
  public List<RoleDto> roles() {
    return roleService.listActive();
  }
}
