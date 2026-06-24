package com.summarket.system.core.branch;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface BranchRepository extends JpaRepository<Branch, String> {

  @Query("SELECT b FROM Branch b WHERE b.state = 1 AND b.company.id = :companyId ORDER BY b.name")
  List<Branch> findActiveByCompanyId(@Param("companyId") String companyId);

  @Query("SELECT b FROM Branch b WHERE b.state = 1 ORDER BY b.name")
  List<Branch> findAllActive();
}
