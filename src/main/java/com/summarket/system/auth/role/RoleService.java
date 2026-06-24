package com.summarket.system.auth.role;

import com.summarket.system.auth.role.dto.RoleDto;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class RoleService {

  private final RoleRepository roleRepository;

  public RoleService(RoleRepository roleRepository) {
    this.roleRepository = roleRepository;
  }

  public List<RoleDto> listActive() {
    return roleRepository.findAllActive().stream().map(RoleDto::from).toList();
  }
}
