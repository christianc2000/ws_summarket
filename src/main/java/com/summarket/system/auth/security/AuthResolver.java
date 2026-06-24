package com.summarket.system.auth.security;

import com.summarket.system.auth.security.dto.AuthPayload;
import com.summarket.system.auth.security.dto.LoginInput;
import com.summarket.system.auth.security.dto.LogoutInput;
import com.summarket.system.auth.security.dto.RefreshTokenInput;
import com.summarket.system.auth.security.dto.UserProfile;
import com.summarket.system.auth.user.User;
import com.summarket.system.auth.user.UserRepository;
import com.summarket.system.auth.permission.PermissionService;
import com.summarket.system.common.security.SecurityUtils;
import com.summarket.system.common.security.UserPrincipal;
import jakarta.validation.Valid;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.graphql.data.method.annotation.QueryMapping;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Controller;
import org.springframework.validation.annotation.Validated;

@Controller
@Validated
public class AuthResolver {

  private final AuthService authService;
  private final UserRepository userRepository;
  private final PermissionService permissionService;

  public AuthResolver(
      AuthService authService,
      UserRepository userRepository,
      PermissionService permissionService) {
    this.authService = authService;
    this.userRepository = userRepository;
    this.permissionService = permissionService;
  }

  @MutationMapping
  @PreAuthorize("permitAll()")
  public AuthPayload login(@Argument @Valid LoginInput input) {
    return AuthPayload.from(authService.login(input.email(), input.password()));
  }

  @MutationMapping
  @PreAuthorize("permitAll()")
  public AuthPayload refreshToken(@Argument @Valid RefreshTokenInput input) {
    return AuthPayload.from(authService.refresh(input.refreshToken()));
  }

  @MutationMapping
  @PreAuthorize("isAuthenticated()")
  public boolean logout(@Argument LogoutInput input) {
    String refreshToken = input != null ? input.refreshToken() : null;
    authService.logout(refreshToken);
    return true;
  }

  @QueryMapping
  @PreAuthorize("isAuthenticated()")
  public UserProfile me() {
    UserPrincipal principal = SecurityUtils.requireCurrentUser();
    User user =
        userRepository
            .findById(principal.getId())
            .orElseThrow(() -> new com.summarket.system.common.exception.UnauthorizedException("User not found"));
    return new UserProfile(
        user.getId(),
        user.getEmail(),
        user.getDisplayName(),
        permissionService.getEffectivePermissions(user.getId()).stream().sorted().toList());
  }
}
