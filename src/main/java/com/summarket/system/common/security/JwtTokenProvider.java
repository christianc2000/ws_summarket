package com.summarket.system.common.security;

import com.summarket.system.common.config.JwtProperties;
import com.summarket.system.common.exception.UnauthorizedException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.ExpiredJwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Collection;
import java.util.Date;
import java.util.List;
import javax.crypto.SecretKey;
import org.springframework.stereotype.Component;

@Component
public class JwtTokenProvider {

  public static final String CLAIM_TYPE = "type";
  public static final String CLAIM_EMAIL = "email";
  public static final String TYPE_ACCESS = "access";
  public static final String TYPE_REFRESH = "refresh";

  private final JwtProperties jwtProperties;
  private final SecretKey secretKey;

  public JwtTokenProvider(JwtProperties jwtProperties) {
    this.jwtProperties = jwtProperties;
    this.secretKey = Keys.hmacShaKeyFor(jwtProperties.secret().getBytes(StandardCharsets.UTF_8));
  }

  public String createAccessToken(String userId, String email, Collection<String> permissions) {
    Instant now = Instant.now();
    Instant expiry = now.plusSeconds(jwtProperties.accessTokenMinutes() * 60);

    return Jwts.builder()
        .issuer(jwtProperties.issuer())
        .subject(userId)
        .claim(CLAIM_EMAIL, email)
        .claim(CLAIM_TYPE, TYPE_ACCESS)
        .claim("permissions", permissions)
        .issuedAt(Date.from(now))
        .expiration(Date.from(expiry))
        .signWith(secretKey)
        .compact();
  }

  public String createRefreshToken(String userId, String familyId) {
    Instant now = Instant.now();
    Instant expiry = now.plusSeconds(jwtProperties.refreshTokenDays() * 24 * 3600);

    return Jwts.builder()
        .issuer(jwtProperties.issuer())
        .subject(userId)
        .id(familyId)
        .claim(CLAIM_TYPE, TYPE_REFRESH)
        .issuedAt(Date.from(now))
        .expiration(Date.from(expiry))
        .signWith(secretKey)
        .compact();
  }

  public Claims parseAndValidate(String token) {
    try {
      return Jwts.parser()
          .verifyWith(secretKey)
          .requireIssuer(jwtProperties.issuer())
          .build()
          .parseSignedClaims(token)
          .getPayload();
    } catch (ExpiredJwtException ex) {
      throw new UnauthorizedException("Token expired");
    } catch (Exception ex) {
      throw new UnauthorizedException("Invalid token");
    }
  }

  public void validateAccessToken(String token) {
    Claims claims = parseAndValidate(token);
    if (!TYPE_ACCESS.equals(claims.get(CLAIM_TYPE, String.class))) {
      throw new UnauthorizedException("Invalid access token");
    }
  }

  public void validateRefreshToken(String token) {
    Claims claims = parseAndValidate(token);
    if (!TYPE_REFRESH.equals(claims.get(CLAIM_TYPE, String.class))) {
      throw new UnauthorizedException("Invalid refresh token");
    }
  }

  public String getUserId(Claims claims) {
    return claims.getSubject();
  }

  public String getFamilyId(Claims claims) {
    return claims.getId();
  }

  @SuppressWarnings("unchecked")
  public List<String> getPermissions(Claims claims) {
    Object raw = claims.get("permissions");
    if (raw instanceof List<?> list) {
      return list.stream().map(String::valueOf).toList();
    }
    return List.of();
  }

  public long accessTokenExpiresInSeconds() {
    return jwtProperties.accessTokenMinutes() * 60;
  }

  public long refreshTokenExpiresInSeconds() {
    return jwtProperties.refreshTokenDays() * 24 * 3600;
  }
}
