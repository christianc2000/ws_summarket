package com.summarket.system.common.persistence;

import jakarta.persistence.Column;
import jakarta.persistence.Id;
import jakarta.persistence.MappedSuperclass;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import java.time.Instant;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@MappedSuperclass
public abstract class AuditEntity {

  public static final int STATE_ACTIVE = 1;
  public static final int STATE_DELETED = 0;

  @Id
  @Column(name = "id", length = 15, nullable = false, columnDefinition = "public_id")
  private String id;

  @Column(name = "created_at", nullable = false, updatable = false)
  private Instant createdAt;

  @Column(name = "updated_at", nullable = false)
  private Instant updatedAt;

  @Column(name = "deleted_at")
  private Instant deletedAt;

  @Column(name = "created_by", length = 15, columnDefinition = "public_id")
  private String createdBy;

  @Column(name = "updated_by", length = 15, columnDefinition = "public_id")
  private String updatedBy;

  @Column(name = "deleted_by", length = 15, columnDefinition = "public_id")
  private String deletedBy;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  @Column(name = "status", nullable = false)
  private Integer status = 1;

  @JdbcTypeCode(SqlTypes.SMALLINT)
  @Column(name = "state", nullable = false)
  private Integer state = STATE_ACTIVE;

  @PrePersist
  protected void onPrePersist() {
    if (id == null) {
      id = PublicIdGenerator.generate();
    }
    Instant now = Instant.now();
    if (createdAt == null) {
      createdAt = now;
    }
    updatedAt = now;
    if (status == null) {
      status = 1;
    }
    if (state == null) {
      state = STATE_ACTIVE;
    }
  }

  @PreUpdate
  protected void onPreUpdate() {
    updatedAt = Instant.now();
  }

  public String getId() {
    return id;
  }

  public void setId(String id) {
    this.id = id;
  }

  public Instant getCreatedAt() {
    return createdAt;
  }

  public void setCreatedAt(Instant createdAt) {
    this.createdAt = createdAt;
  }

  public Instant getUpdatedAt() {
    return updatedAt;
  }

  public void setUpdatedAt(Instant updatedAt) {
    this.updatedAt = updatedAt;
  }

  public Instant getDeletedAt() {
    return deletedAt;
  }

  public void setDeletedAt(Instant deletedAt) {
    this.deletedAt = deletedAt;
  }

  public String getCreatedBy() {
    return createdBy;
  }

  public void setCreatedBy(String createdBy) {
    this.createdBy = createdBy;
  }

  public String getUpdatedBy() {
    return updatedBy;
  }

  public void setUpdatedBy(String updatedBy) {
    this.updatedBy = updatedBy;
  }

  public String getDeletedBy() {
    return deletedBy;
  }

  public void setDeletedBy(String deletedBy) {
    this.deletedBy = deletedBy;
  }

  public Integer getStatus() {
    return status;
  }

  public void setStatus(Integer status) {
    this.status = status;
  }

  public Integer getState() {
    return state;
  }

  public void setState(Integer state) {
    this.state = state;
  }

  public void softDelete(String deletedByUserId) {
    this.state = STATE_DELETED;
    this.deletedAt = Instant.now();
    this.deletedBy = deletedByUserId;
  }
}
