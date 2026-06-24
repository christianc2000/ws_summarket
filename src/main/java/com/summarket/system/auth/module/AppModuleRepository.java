package com.summarket.system.auth.module;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface AppModuleRepository extends JpaRepository<AppModule, String> {

  @Query("SELECT m FROM AppModule m WHERE m.state = 1 ORDER BY m.sortOrder")
  List<AppModule> findAllActiveOrdered();
}
