package com.summarket.system.auth.role;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface RoleRepository extends JpaRepository<Role, String> {

  @Query("SELECT r FROM Role r WHERE r.state = 1 ORDER BY r.name")
  List<Role> findAllActive();
}
