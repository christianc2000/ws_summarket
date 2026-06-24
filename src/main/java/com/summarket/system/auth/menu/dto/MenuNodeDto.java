package com.summarket.system.auth.menu.dto;

import java.util.ArrayList;
import java.util.List;

public class MenuNodeDto {

  private String id;
  private String code;
  private String name;
  private String routePath;
  private String icon;
  private Integer menuType;
  private Integer sortOrder;
  private List<MenuNodeDto> children = new ArrayList<>();

  public String getId() {
    return id;
  }

  public void setId(String id) {
    this.id = id;
  }

  public String getCode() {
    return code;
  }

  public void setCode(String code) {
    this.code = code;
  }

  public String getName() {
    return name;
  }

  public void setName(String name) {
    this.name = name;
  }

  public String getRoutePath() {
    return routePath;
  }

  public void setRoutePath(String routePath) {
    this.routePath = routePath;
  }

  public String getIcon() {
    return icon;
  }

  public void setIcon(String icon) {
    this.icon = icon;
  }

  public Integer getMenuType() {
    return menuType;
  }

  public void setMenuType(Integer menuType) {
    this.menuType = menuType;
  }

  public Integer getSortOrder() {
    return sortOrder;
  }

  public void setSortOrder(Integer sortOrder) {
    this.sortOrder = sortOrder;
  }

  public List<MenuNodeDto> getChildren() {
    return children;
  }

  public void setChildren(List<MenuNodeDto> children) {
    this.children = children;
  }
}
