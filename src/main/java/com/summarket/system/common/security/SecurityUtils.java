package com.summarket.system.common.security;

import com.summarket.system.common.exception.UnauthorizedException;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;

public final class SecurityUtils {

  private SecurityUtils() {}

  public static UserPrincipal requireCurrentUser() {
    Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
    if (authentication == null || !(authentication.getPrincipal() instanceof UserPrincipal principal)) {
      throw new UnauthorizedException("Authentication required");
    }
    return principal;
  }

  public static String requireCurrentUserId() {
    return requireCurrentUser().getId();
  }
}
