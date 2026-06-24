package com.summarket.system.core.company;

import com.summarket.system.common.exception.NotFoundException;
import com.summarket.system.common.security.SecurityUtils;
import com.summarket.system.core.company.dto.CompanyDto;
import com.summarket.system.core.company.dto.CompanyDto.CreateCompanyInput;
import com.summarket.system.core.company.dto.CompanyDto.UpdateCompanyInput;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class CompanyService {

  private final CompanyRepository companyRepository;

  public CompanyService(CompanyRepository companyRepository) {
    this.companyRepository = companyRepository;
  }

  @Transactional(readOnly = true)
  public List<CompanyDto> listActive() {
    return companyRepository.findAllActive().stream().map(CompanyDto::from).toList();
  }

  @Transactional(readOnly = true)
  public CompanyDto getById(String id) {
    return companyRepository
        .findById(id)
        .filter(company -> company.getState() == 1)
        .map(CompanyDto::from)
        .orElseThrow(() -> new NotFoundException("Company not found"));
  }

  @Transactional
  public CompanyDto create(CreateCompanyInput input) {
    Company company = new Company();
    company.setLegalName(input.legalName().trim());
    company.setTaxId(input.taxId().trim());
    company.setCountryCode(input.countryCode().trim().toUpperCase());
    company.setCreatedBy(SecurityUtils.requireCurrentUserId());
    company.setUpdatedBy(SecurityUtils.requireCurrentUserId());
    return CompanyDto.from(companyRepository.save(company));
  }

  @Transactional
  public CompanyDto update(String id, UpdateCompanyInput input) {
    Company company = loadActive(id);
    company.setLegalName(input.legalName().trim());
    company.setTaxId(input.taxId().trim());
    company.setCountryCode(input.countryCode().trim().toUpperCase());
    company.setUpdatedBy(SecurityUtils.requireCurrentUserId());
    return CompanyDto.from(companyRepository.save(company));
  }

  @Transactional
  public boolean delete(String id) {
    Company company = loadActive(id);
    company.softDelete(SecurityUtils.requireCurrentUserId());
    companyRepository.save(company);
    return true;
  }

  public Company loadActiveEntity(String id) {
    return loadActive(id);
  }

  private Company loadActive(String id) {
    return companyRepository
        .findById(id)
        .filter(company -> company.getState() == 1)
        .orElseThrow(() -> new NotFoundException("Company not found"));
  }
}
