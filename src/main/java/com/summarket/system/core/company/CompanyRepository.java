package com.summarket.system.core.company;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface CompanyRepository extends JpaRepository<Company, String> {

  @Query("SELECT c FROM Company c WHERE c.state = 1")
  List<Company> findAllActive();
}
