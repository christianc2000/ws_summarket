package com.summarket.system.auth.permission;

import java.util.Set;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class PermissionService {

  private final UserPermissionRepository userPermissionRepository;

  public PermissionService(UserPermissionRepository userPermissionRepository) {
    this.userPermissionRepository = userPermissionRepository;
  }

  public Set<String> getEffectivePermissions(String userId) {
    return userPermissionRepository.findEffectivePermissionCodes(userId);
  }
}
