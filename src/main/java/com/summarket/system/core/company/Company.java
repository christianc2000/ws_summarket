package com.summarket.system.core.company;

import com.summarket.system.common.persistence.AuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;

@Entity
@Table(schema = "core", name = "companies")
public class Company extends AuditEntity {

  @Column(name = "legal_name", nullable = false, length = 255)
  private String legalName;

  @Column(name = "tax_id", nullable = false, length = 64)
  private String taxId;

  @Column(name = "country_code", nullable = false, length = 2)
  private String countryCode = "BO";

  public String getLegalName() {
    return legalName;
  }

  public void setLegalName(String legalName) {
    this.legalName = legalName;
  }

  public String getTaxId() {
    return taxId;
  }

  public void setTaxId(String taxId) {
    this.taxId = taxId;
  }

  public String getCountryCode() {
    return countryCode;
  }

  public void setCountryCode(String countryCode) {
    this.countryCode = countryCode;
  }
}
