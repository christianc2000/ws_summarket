package com.summarket.system.core.branch;

import com.summarket.system.common.exception.NotFoundException;
import com.summarket.system.common.security.SecurityUtils;
import com.summarket.system.core.branch.dto.BranchDto;
import com.summarket.system.core.branch.dto.BranchDto.CreateBranchInput;
import com.summarket.system.core.branch.dto.BranchDto.UpdateBranchInput;
import com.summarket.system.core.company.CompanyService;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class BranchService {

  private final BranchRepository branchRepository;
  private final CompanyService companyService;

  public BranchService(BranchRepository branchRepository, CompanyService companyService) {
    this.branchRepository = branchRepository;
    this.companyService = companyService;
  }

  @Transactional(readOnly = true)
  public List<BranchDto> list(String companyId) {
    List<Branch> branches =
        companyId == null || companyId.isBlank()
            ? branchRepository.findAllActive()
            : branchRepository.findActiveByCompanyId(companyId);
    return branches.stream().map(BranchDto::from).toList();
  }

  @Transactional(readOnly = true)
  public BranchDto getById(String id) {
    return branchRepository
        .findById(id)
        .filter(branch -> branch.getState() == 1)
        .map(BranchDto::from)
        .orElseThrow(() -> new NotFoundException("Branch not found"));
  }

  @Transactional
  public BranchDto create(CreateBranchInput input) {
    Branch branch = new Branch();
    branch.setCompany(companyService.loadActiveEntity(input.companyId()));
    branch.setName(input.name().trim());
    branch.setAddress(input.address());
    branch.setCreatedBy(SecurityUtils.requireCurrentUserId());
    branch.setUpdatedBy(SecurityUtils.requireCurrentUserId());
    return BranchDto.from(branchRepository.save(branch));
  }

  @Transactional
  public BranchDto update(String id, UpdateBranchInput input) {
    Branch branch = loadActive(id);
    branch.setName(input.name().trim());
    branch.setAddress(input.address());
    branch.setUpdatedBy(SecurityUtils.requireCurrentUserId());
    return BranchDto.from(branchRepository.save(branch));
  }

  @Transactional
  public boolean delete(String id) {
    Branch branch = loadActive(id);
    branch.softDelete(SecurityUtils.requireCurrentUserId());
    branchRepository.save(branch);
    return true;
  }

  private Branch loadActive(String id) {
    return branchRepository
        .findById(id)
        .filter(branch -> branch.getState() == 1)
        .orElseThrow(() -> new NotFoundException("Branch not found"));
  }
}
