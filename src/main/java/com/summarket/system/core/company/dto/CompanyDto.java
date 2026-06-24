package com.summarket.system.core.company.dto;

import com.summarket.system.core.company.Company;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record CompanyDto(
    String id, String legalName, String taxId, String countryCode, Integer status) {

  public static CompanyDto from(Company company) {
    return new CompanyDto(
        company.getId(),
        company.getLegalName(),
        company.getTaxId(),
        company.getCountryCode(),
        company.getStatus());
  }

  public record CreateCompanyInput(
      @NotBlank @Size(max = 255) String legalName,
      @NotBlank @Size(max = 64) String taxId,
      @NotBlank @Size(min = 2, max = 2) String countryCode) {}

  public record UpdateCompanyInput(
      @NotBlank @Size(max = 255) String legalName,
      @NotBlank @Size(max = 64) String taxId,
      @NotBlank @Size(min = 2, max = 2) String countryCode) {}
}
