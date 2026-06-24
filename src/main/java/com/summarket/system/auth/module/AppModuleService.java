package com.summarket.system.auth.module;

import com.summarket.system.auth.module.dto.AppModuleDto;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class AppModuleService {

  private final AppModuleRepository appModuleRepository;

  public AppModuleService(AppModuleRepository appModuleRepository) {
    this.appModuleRepository = appModuleRepository;
  }

  public List<AppModuleDto> listActive() {
    return appModuleRepository.findAllActiveOrdered().stream().map(AppModuleDto::from).toList();
  }
}
