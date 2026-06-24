package com.summarket.system.auth.user;

import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface UserRepository extends JpaRepository<User, String> {

  @Query("SELECT u FROM User u WHERE u.email = :email AND u.state = 1")
  Optional<User> findActiveByEmail(@Param("email") String email);
}
