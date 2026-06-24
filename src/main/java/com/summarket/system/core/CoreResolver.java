package com.summarket.system.core;

import com.summarket.system.core.branch.BranchService;
import com.summarket.system.core.branch.dto.BranchDto;
import com.summarket.system.core.branch.dto.BranchDto.CreateBranchInput;
import com.summarket.system.core.branch.dto.BranchDto.UpdateBranchInput;
import com.summarket.system.core.company.CompanyService;
import com.summarket.system.core.company.dto.CompanyDto;
import com.summarket.system.core.company.dto.CompanyDto.CreateCompanyInput;
import com.summarket.system.core.company.dto.CompanyDto.UpdateCompanyInput;
import com.summarket.system.common.security.PermissionCodes;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.graphql.data.method.annotation.Argument;
import org.springframework.graphql.data.method.annotation.MutationMapping;
import org.springframework.graphql.data.method.annotation.QueryMapping;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Controller;
import org.springframework.validation.annotation.Validated;

@Controller
@Validated
public class CoreResolver {

  private final CompanyService companyService;
  private final BranchService branchService;

  public CoreResolver(CompanyService companyService, BranchService branchService) {
    this.companyService = companyService;
    this.branchService = branchService;
  }

  @QueryMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.CORE_COMPANY_VIEW + "')")
  public List<CompanyDto> companies() {
    return companyService.listActive();
  }

  @QueryMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.CORE_COMPANY_VIEW + "')")
  public CompanyDto company(@Argument String id) {
    return companyService.getById(id);
  }

  @QueryMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.CORE_BRANCH_VIEW + "')")
  public List<BranchDto> branches(@Argument String companyId) {
    return branchService.list(companyId);
  }

  @QueryMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.CORE_BRANCH_VIEW + "')")
  public BranchDto branch(@Argument String id) {
    return branchService.getById(id);
  }

  @MutationMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.CORE_COMPANY_CREATE + "')")
  public CompanyDto createCompany(@Argument @Valid CreateCompanyInput input) {
    return companyService.create(input);
  }

  @MutationMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.CORE_COMPANY_UPDATE + "')")
  public CompanyDto updateCompany(@Argument String id, @Argument @Valid UpdateCompanyInput input) {
    return companyService.update(id, input);
  }

  @MutationMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.CORE_COMPANY_DELETE + "')")
  public boolean deleteCompany(@Argument String id) {
    return companyService.delete(id);
  }

  @MutationMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.CORE_BRANCH_CREATE + "')")
  public BranchDto createBranch(@Argument @Valid CreateBranchInput input) {
    return branchService.create(input);
  }

  @MutationMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.CORE_BRANCH_UPDATE + "')")
  public BranchDto updateBranch(@Argument String id, @Argument @Valid UpdateBranchInput input) {
    return branchService.update(id, input);
  }

  @MutationMapping
  @PreAuthorize("hasAuthority('" + PermissionCodes.CORE_BRANCH_DELETE + "')")
  public boolean deleteBranch(@Argument String id) {
    return branchService.delete(id);
  }
}
