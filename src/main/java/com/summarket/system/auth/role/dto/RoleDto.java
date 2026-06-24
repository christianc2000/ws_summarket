package com.summarket.system.auth.role.dto;

import com.summarket.system.auth.role.Role;

public record RoleDto(String id, String code, String name, String description, Boolean systemRole) {

  public static RoleDto from(Role role) {
    return new RoleDto(
        role.getId(),
        role.getCode(),
        role.getName(),
        role.getDescription(),
        role.getSystemRole());
  }
}
