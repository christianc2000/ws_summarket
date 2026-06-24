package com.summarket.system.auth.module;

import com.summarket.system.auth.module.dto.AppModuleDto;
import java.util.List;
import com.summarket.system.common.security.PermissionCodes;
import org.springframework.graphql.data.method.annotation.QueryMapping;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Controller;

@Controller
public class AppModuleQueryResolver {

  private final AppModuleService appModuleService;

  public AppModuleQueryResolver(AppModuleService appModuleService) {
    this.appModuleService = appModuleService;
  }

  @QueryMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.AUTH_MODULE_VIEW + "')")
  public List<AppModuleDto> modules() {
    return appModuleService.listActive();
  }
}
