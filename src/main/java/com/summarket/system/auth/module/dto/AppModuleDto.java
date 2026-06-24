package com.summarket.system.auth.module.dto;

import com.summarket.system.auth.module.AppModule;

public record AppModuleDto(String id, String code, String name, String description, Integer sortOrder) {

  public static AppModuleDto from(AppModule module) {
    return new AppModuleDto(
        module.getId(),
        module.getCode(),
        module.getName(),
        module.getDescription(),
        module.getSortOrder());
  }
}
