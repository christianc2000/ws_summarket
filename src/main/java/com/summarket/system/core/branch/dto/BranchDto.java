package com.summarket.system.core.branch.dto;

import com.summarket.system.core.branch.Branch;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record BranchDto(
    String id, String companyId, String name, String address, Integer status) {

  public static BranchDto from(Branch branch) {
    return new BranchDto(
        branch.getId(),
        branch.getCompany().getId(),
        branch.getName(),
        branch.getAddress(),
        branch.getStatus());
  }

  public record CreateBranchInput(
      @NotBlank String companyId,
      @NotBlank @Size(max = 150) String name,
      @Size(max = 500) String address) {}

  public record UpdateBranchInput(
      @NotBlank @Size(max = 150) String name, @Size(max = 500) String address) {}
}
