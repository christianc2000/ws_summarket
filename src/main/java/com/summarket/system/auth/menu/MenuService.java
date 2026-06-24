package com.summarket.system.auth.menu;

import com.summarket.system.auth.menu.MenuRepository.MenuRow;
import com.summarket.system.auth.menu.dto.MenuNodeDto;
import com.summarket.system.auth.permission.PermissionService;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class MenuService {

  private final MenuRepository menuRepository;
  private final PermissionService permissionService;

  public MenuService(MenuRepository menuRepository, PermissionService permissionService) {
    this.menuRepository = menuRepository;
    this.permissionService = permissionService;
  }

  public List<MenuNodeDto> getMenusForUser(String userId) {
    Set<String> permissions = permissionService.getEffectivePermissions(userId);
    List<MenuRow> rows = menuRepository.findAllActiveWithPermissions();

    List<MenuRow> visible =
        rows.stream()
            .filter(
                row ->
                    row.permissionKey() == null
                        || row.permissionKey().isBlank()
                        || permissions.contains(row.permissionKey()))
            .toList();

    return buildTree(visible);
  }

  private List<MenuNodeDto> buildTree(List<MenuRow> rows) {
    Map<String, MenuNodeDto> nodes = new HashMap<>();
    List<MenuNodeDto> roots = new ArrayList<>();

    for (MenuRow row : rows) {
      MenuNodeDto node = toDto(row);
      nodes.put(row.id(), node);
    }

    for (MenuRow row : rows) {
      MenuNodeDto node = nodes.get(row.id());
      if (row.parentId() == null || row.parentId().isBlank()) {
        roots.add(node);
      } else {
        MenuNodeDto parent = nodes.get(row.parentId());
        if (parent != null) {
          parent.getChildren().add(node);
        } else {
          roots.add(node);
        }
      }
    }

    return pruneEmptyGroups(roots);
  }

  private List<MenuNodeDto> pruneEmptyGroups(List<MenuNodeDto> nodes) {
    List<MenuNodeDto> result = new ArrayList<>();
    for (MenuNodeDto node : nodes) {
      node.setChildren(pruneEmptyGroups(node.getChildren()));
      boolean isGroup = node.getMenuType() != null && node.getMenuType() == 1;
      if (isGroup && node.getChildren().isEmpty()) {
        continue;
      }
      result.add(node);
    }
    return result;
  }

  private static MenuNodeDto toDto(MenuRow row) {
    MenuNodeDto dto = new MenuNodeDto();
    dto.setId(row.id());
    dto.setCode(row.code());
    dto.setName(row.name());
    dto.setRoutePath(row.routePath());
    dto.setIcon(row.icon());
    dto.setMenuType(row.menuType());
    dto.setSortOrder(row.sortOrder());
    return dto;
  }
}
