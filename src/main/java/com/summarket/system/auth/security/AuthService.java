package com.summarket.system.auth.security;

import com.summarket.system.auth.permission.PermissionService;
import com.summarket.system.auth.user.User;
import com.summarket.system.auth.user.UserRepository;
import com.summarket.system.common.exception.UnauthorizedException;
import com.summarket.system.common.persistence.PublicIdGenerator;
import com.summarket.system.common.security.JwtTokenProvider;
import com.summarket.system.common.security.UserPrincipal;
import io.jsonwebtoken.Claims;
import java.time.Instant;
import java.util.Set;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthService {

  private final UserRepository userRepository;
  private final RefreshTokenRepository refreshTokenRepository;
  private final PermissionService permissionService;
  private final JwtTokenProvider jwtTokenProvider;
  private final TokenHashService tokenHashService;
  private final PasswordEncoder passwordEncoder;

  public AuthService(
      UserRepository userRepository,
      RefreshTokenRepository refreshTokenRepository,
      PermissionService permissionService,
      JwtTokenProvider jwtTokenProvider,
      TokenHashService tokenHashService,
      PasswordEncoder passwordEncoder) {
    this.userRepository = userRepository;
    this.refreshTokenRepository = refreshTokenRepository;
    this.permissionService = permissionService;
    this.jwtTokenProvider = jwtTokenProvider;
    this.tokenHashService = tokenHashService;
    this.passwordEncoder = passwordEncoder;
  }

  @Transactional
  public AuthTokens login(String email, String password) {
    User user =
        userRepository
            .findActiveByEmail(email.trim().toLowerCase())
            .filter(u -> u.getStatus() == 1)
            .orElseThrow(() -> new UnauthorizedException("Invalid credentials"));

    if (!passwordEncoder.matches(password, user.getPasswordHash())) {
      throw new UnauthorizedException("Invalid credentials");
    }

    return issueTokenPair(user);
  }

  @Transactional
  public AuthTokens refresh(String refreshTokenRaw) {
    jwtTokenProvider.validateRefreshToken(refreshTokenRaw);
    Claims claims = jwtTokenProvider.parseAndValidate(refreshTokenRaw);
    String tokenHash = tokenHashService.hash(refreshTokenRaw);

    RefreshToken stored =
        refreshTokenRepository
            .findActiveByHash(tokenHash)
            .orElseGet(
                () -> {
                  String familyId = jwtTokenProvider.getFamilyId(claims);
                  refreshTokenRepository.revokeAllByFamilyId(familyId);
                  throw new UnauthorizedException("Refresh token reuse detected");
                });

    if (!stored.isActive()) {
      throw new UnauthorizedException("Refresh token expired or revoked");
    }

    User user =
        userRepository
            .findById(stored.getUserId())
            .filter(u -> u.getState() == 1 && u.getStatus() == 1)
            .orElseThrow(() -> new UnauthorizedException("User not available"));

    stored.revoke();
    refreshTokenRepository.save(stored);

    return issueTokenPair(user, stored.getFamilyId());
  }

  @Transactional
  public void logout(String refreshTokenRaw) {
    if (refreshTokenRaw == null || refreshTokenRaw.isBlank()) {
      return;
    }
    try {
      jwtTokenProvider.validateRefreshToken(refreshTokenRaw);
      String hash = tokenHashService.hash(refreshTokenRaw);
      refreshTokenRepository
          .findActiveByHash(hash)
          .ifPresent(
              token -> {
                token.revoke();
                refreshTokenRepository.save(token);
              });
    } catch (UnauthorizedException ignored) {
      // Idempotent logout
    }
  }

  public UserPrincipal authenticateAccessToken(String accessToken) {
    jwtTokenProvider.validateAccessToken(accessToken);
    Claims claims = jwtTokenProvider.parseAndValidate(accessToken);
    String userId = jwtTokenProvider.getUserId(claims);

    User user =
        userRepository
            .findById(userId)
            .filter(u -> u.getState() == 1 && u.getStatus() == 1)
            .orElseThrow(() -> new UnauthorizedException("User not available"));

    Set<String> permissions = permissionService.getEffectivePermissions(userId);
    return new UserPrincipal(
        user.getId(), user.getEmail(), user.getPasswordHash(), true, permissions);
  }

  private AuthTokens issueTokenPair(User user) {
    return issueTokenPair(user, PublicIdGenerator.generate());
  }

  private AuthTokens issueTokenPair(User user, String familyId) {
    Set<String> permissions = permissionService.getEffectivePermissions(user.getId());
    String accessToken =
        jwtTokenProvider.createAccessToken(user.getId(), user.getEmail(), permissions);
    String refreshToken = jwtTokenProvider.createRefreshToken(user.getId(), familyId);

    RefreshToken entity = new RefreshToken();
    entity.setUserId(user.getId());
    entity.setFamilyId(familyId);
    entity.setTokenHash(tokenHashService.hash(refreshToken));
    entity.setExpiresAt(
        Instant.now().plusSeconds(jwtTokenProvider.refreshTokenExpiresInSeconds()));
    refreshTokenRepository.save(entity);

    return new AuthTokens(
        accessToken,
        refreshToken,
        jwtTokenProvider.accessTokenExpiresInSeconds(),
        user.getId(),
        user.getEmail(),
        user.getDisplayName(),
        permissions.stream().sorted().toList());
  }

  public record AuthTokens(
      String accessToken,
      String refreshToken,
      long expiresInSeconds,
      String userId,
      String email,
      String displayName,
      java.util.List<String> permissions) {}
}
