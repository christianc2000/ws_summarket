package com.summarket.system.auth.security;

import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface RefreshTokenRepository extends JpaRepository<RefreshToken, String> {

  @Query(
      """
      SELECT rt FROM RefreshToken rt
      WHERE rt.tokenHash = :tokenHash AND rt.revokedAt IS NULL AND rt.state = 1
      """)
  Optional<RefreshToken> findActiveByHash(@Param("tokenHash") String tokenHash);

  @Modifying
  @Query(
      """
      UPDATE RefreshToken rt SET rt.revokedAt = CURRENT_TIMESTAMP, rt.updatedAt = CURRENT_TIMESTAMP
      WHERE rt.userId = :userId AND rt.revokedAt IS NULL
      """)
  void revokeAllByUserId(@Param("userId") String userId);

  @Modifying
  @Query(
      """
      UPDATE RefreshToken rt SET rt.revokedAt = CURRENT_TIMESTAMP, rt.updatedAt = CURRENT_TIMESTAMP
      WHERE rt.familyId = :familyId AND rt.revokedAt IS NULL
      """)
  void revokeAllByFamilyId(@Param("familyId") String familyId);
}
