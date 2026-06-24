-- =============================================================================
-- Summarket — Initial schema (PostgreSQL 16+)
-- Flyway: V1__initial_schema.sql
--
-- PostgreSQL schemas (aligned with application modules):
--   public     → extensions, types, functions
--   core       → company, branches, warehouses
--   auth       → users, RBAC, modules, menus, audit
--   products   → catalog, pricing, stock snapshot
--   inventory  → batches, movements, adjustments
--   purchases  → suppliers, purchases, AP
--   treasury   → cash registers, sessions, movements
--   sales      → customers, sales, AR
--
-- Conventions:
--   id     CHAR(15) public_id — 15 alphanumeric chars
--   status SMALLINT — business state (docs/business_statuses.md)
--   state  SMALLINT — 0=deleted, 1=active
-- =============================================================================

-- =============================================================================
-- SCHEMA: public — infrastructure
-- =============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE DOMAIN public_id AS CHAR(15)
    CHECK (VALUE ~ '^[0-9A-Za-z]{15}$');

COMMENT ON DOMAIN public_id IS '15-character alphanumeric public identifier.';

CREATE OR REPLACE FUNCTION public.generate_public_id()
RETURNS public_id LANGUAGE plpgsql VOLATILE AS $$
DECLARE
    v_chars CONSTANT TEXT := '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
    v_result TEXT := '';
    v_i INT;
BEGIN
    FOR v_i IN 1..15 LOOP
        v_result := v_result || substr(v_chars, 1 + floor(random() * 62)::INT, 1);
    END LOOP;
    RETURN v_result::public_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.trigger_set_public_id()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.id IS NULL THEN NEW.id := public.generate_public_id(); END IF;
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.trigger_touch_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := NOW();
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.register_audit_triggers(p_schema TEXT, p_table TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    EXECUTE format(
        'CREATE TRIGGER trg_%s_%s_set_id BEFORE INSERT ON %I.%I
         FOR EACH ROW EXECUTE FUNCTION public.trigger_set_public_id()',
        p_schema, p_table, p_schema, p_table);
    EXECUTE format(
        'CREATE TRIGGER trg_%s_%s_touch_updated_at BEFORE UPDATE ON %I.%I
         FOR EACH ROW EXECUTE FUNCTION public.trigger_touch_updated_at()',
        p_schema, p_table, p_schema, p_table);
END;
$$;

-- =============================================================================
-- SCHEMA: core
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS core;
COMMENT ON SCHEMA core IS 'Organization structure: company, branches, warehouses.';

CREATE TABLE core.companies (
    id           public_id    PRIMARY KEY,
    legal_name   VARCHAR(255) NOT NULL,
    tax_id       VARCHAR(64)  NOT NULL,
    country_code CHAR(2)      NOT NULL DEFAULT 'BO',
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at   TIMESTAMPTZ,
    created_by   public_id,
    updated_by   public_id,
    deleted_by   public_id,
    status       SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state        SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE UNIQUE INDEX uq_core_companies_tax_id_active
    ON core.companies (tax_id) WHERE state = 1;

CREATE TABLE core.branches (
    id          public_id    PRIMARY KEY,
    company_id  public_id    NOT NULL REFERENCES core.companies (id),
    name        VARCHAR(150) NOT NULL,
    address     VARCHAR(500),
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id,
    updated_by  public_id,
    deleted_by  public_id,
    status      SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE INDEX idx_core_branches_company ON core.branches (company_id);

CREATE TABLE core.warehouses (
    id             public_id    PRIMARY KEY,
    branch_id      public_id    NOT NULL REFERENCES core.branches (id),
    name           VARCHAR(150) NOT NULL,
    warehouse_type SMALLINT     NOT NULL DEFAULT 1 CHECK (warehouse_type BETWEEN 1 AND 4),
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at     TIMESTAMPTZ,
    created_by     public_id,
    updated_by     public_id,
    deleted_by     public_id,
    status         SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state          SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE INDEX idx_core_warehouses_branch ON core.warehouses (branch_id);

-- =============================================================================
-- SCHEMA: auth — users, role profiles, modules, menus, permissions
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS auth;
COMMENT ON SCHEMA auth IS 'Authentication, authorization (RBAC), modules, menus, audit.';

CREATE TABLE auth.users (
    id            public_id    PRIMARY KEY,
    email         VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    display_name  VARCHAR(150),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ,
    created_by    public_id,
    updated_by    public_id,
    deleted_by    public_id,
    status        SMALLINT     NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 3),
    state         SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE UNIQUE INDEX uq_auth_users_email_active ON auth.users (email) WHERE state = 1;

-- Application modules (maps to backend packages / frontend areas)
CREATE TABLE auth.modules (
    id           public_id    PRIMARY KEY,
    code         VARCHAR(50)  NOT NULL,
    name         VARCHAR(150) NOT NULL,
    description  VARCHAR(500),
    icon         VARCHAR(100),
    sort_order   INT          NOT NULL DEFAULT 0,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at   TIMESTAMPTZ,
    created_by   public_id    REFERENCES auth.users (id),
    updated_by   public_id    REFERENCES auth.users (id),
    deleted_by   public_id    REFERENCES auth.users (id),
    status       SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state        SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE UNIQUE INDEX uq_auth_modules_code_active ON auth.modules (code) WHERE state = 1;

-- Role profiles (perfiles de rol)
CREATE TABLE auth.roles (
    id           public_id    PRIMARY KEY,
    code         VARCHAR(50)  NOT NULL,
    name         VARCHAR(100) NOT NULL,
    description  VARCHAR(500),
    is_system    BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at   TIMESTAMPTZ,
    created_by   public_id    REFERENCES auth.users (id),
    updated_by   public_id    REFERENCES auth.users (id),
    deleted_by   public_id    REFERENCES auth.users (id),
    status       SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state        SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE UNIQUE INDEX uq_auth_roles_code_active ON auth.roles (code) WHERE state = 1;

-- Granular permissions bound to a module
CREATE TABLE auth.permissions (
    id           public_id    PRIMARY KEY,
    module_id    public_id    NOT NULL REFERENCES auth.modules (id),
    code         VARCHAR(100) NOT NULL,
    name         VARCHAR(150) NOT NULL,
    description  VARCHAR(500),
    action_type  SMALLINT     NOT NULL DEFAULT 1 CHECK (action_type BETWEEN 1 AND 5),
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at   TIMESTAMPTZ,
    created_by   public_id    REFERENCES auth.users (id),
    updated_by   public_id    REFERENCES auth.users (id),
    deleted_by   public_id    REFERENCES auth.users (id),
    status       SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state        SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (module_id, code)
);

CREATE INDEX idx_auth_permissions_module ON auth.permissions (module_id);

-- Navigation menus (tree); visibility driven by permission
CREATE TABLE auth.menus (
    id            public_id    PRIMARY KEY,
    module_id     public_id    NOT NULL REFERENCES auth.modules (id),
    parent_id     public_id    REFERENCES auth.menus (id),
    code          VARCHAR(100) NOT NULL,
    name          VARCHAR(150) NOT NULL,
    route_path    VARCHAR(255),
    icon          VARCHAR(100),
    menu_type     SMALLINT     NOT NULL DEFAULT 2 CHECK (menu_type BETWEEN 1 AND 3),
    sort_order    INT          NOT NULL DEFAULT 0,
    permission_id public_id    REFERENCES auth.permissions (id),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ,
    created_by    public_id    REFERENCES auth.users (id),
    updated_by    public_id    REFERENCES auth.users (id),
    deleted_by    public_id    REFERENCES auth.users (id),
    status        SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state         SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (module_id, code)
);

CREATE INDEX idx_auth_menus_parent ON auth.menus (parent_id);
CREATE INDEX idx_auth_menus_module ON auth.menus (module_id, sort_order);

-- Role profile ↔ permission
CREATE TABLE auth.role_permissions (
    id            public_id   PRIMARY KEY,
    role_id       public_id   NOT NULL REFERENCES auth.roles (id),
    permission_id public_id   NOT NULL REFERENCES auth.permissions (id),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ,
    created_by    public_id   REFERENCES auth.users (id),
    updated_by    public_id   REFERENCES auth.users (id),
    deleted_by    public_id   REFERENCES auth.users (id),
    status        SMALLINT    NOT NULL DEFAULT 1 CHECK (status >= 0),
    state         SMALLINT    NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (role_id, permission_id)
);

-- Optional: explicit menu grants for a role (in addition to permission-based visibility)
CREATE TABLE auth.role_menus (
    id          public_id   PRIMARY KEY,
    role_id     public_id   NOT NULL REFERENCES auth.roles (id),
    menu_id     public_id   NOT NULL REFERENCES auth.menus (id),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id   REFERENCES auth.users (id),
    updated_by  public_id   REFERENCES auth.users (id),
    deleted_by  public_id   REFERENCES auth.users (id),
    status      SMALLINT    NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT    NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (role_id, menu_id)
);

-- User ↔ role profile
CREATE TABLE auth.user_roles (
    id          public_id   PRIMARY KEY,
    user_id     public_id   NOT NULL REFERENCES auth.users (id),
    role_id     public_id   NOT NULL REFERENCES auth.roles (id),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id   REFERENCES auth.users (id),
    updated_by  public_id   REFERENCES auth.users (id),
    deleted_by  public_id   REFERENCES auth.users (id),
    status      SMALLINT    NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT    NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (user_id, role_id)
);

-- Direct user permission override (grant or deny)
CREATE TABLE auth.user_permissions (
    id            public_id   PRIMARY KEY,
    user_id       public_id   NOT NULL REFERENCES auth.users (id),
    permission_id public_id   NOT NULL REFERENCES auth.permissions (id),
    is_granted    BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ,
    created_by    public_id   REFERENCES auth.users (id),
    updated_by    public_id   REFERENCES auth.users (id),
    deleted_by    public_id   REFERENCES auth.users (id),
    status        SMALLINT    NOT NULL DEFAULT 1 CHECK (status >= 0),
    state         SMALLINT    NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (user_id, permission_id)
);

-- User scope per branch
CREATE TABLE auth.user_branches (
    id          public_id   PRIMARY KEY,
    user_id     public_id   NOT NULL REFERENCES auth.users (id),
    branch_id   public_id   NOT NULL REFERENCES core.branches (id),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id   REFERENCES auth.users (id),
    updated_by  public_id   REFERENCES auth.users (id),
    deleted_by  public_id   REFERENCES auth.users (id),
    status      SMALLINT    NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT    NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (user_id, branch_id)
);

CREATE TABLE auth.audit_logs (
    id          public_id    PRIMARY KEY,
    user_id     public_id    REFERENCES auth.users (id),
    action_code VARCHAR(100) NOT NULL,
    entity_type VARCHAR(100) NOT NULL,
    entity_id   public_id,
    detail      JSONB,
    ip_address  INET,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id    REFERENCES auth.users (id),
    updated_by  public_id    REFERENCES auth.users (id),
    deleted_by  public_id    REFERENCES auth.users (id),
    status      SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE INDEX idx_auth_audit_logs_user ON auth.audit_logs (user_id, created_at DESC);
CREATE INDEX idx_auth_audit_logs_entity ON auth.audit_logs (entity_type, entity_id);

-- User self-reference and core audit FKs
ALTER TABLE auth.users
    ADD CONSTRAINT fk_auth_users_created_by FOREIGN KEY (created_by) REFERENCES auth.users (id),
    ADD CONSTRAINT fk_auth_users_updated_by FOREIGN KEY (updated_by) REFERENCES auth.users (id),
    ADD CONSTRAINT fk_auth_users_deleted_by FOREIGN KEY (deleted_by) REFERENCES auth.users (id);

ALTER TABLE core.companies
    ADD CONSTRAINT fk_core_companies_created_by FOREIGN KEY (created_by) REFERENCES auth.users (id),
    ADD CONSTRAINT fk_core_companies_updated_by FOREIGN KEY (updated_by) REFERENCES auth.users (id),
    ADD CONSTRAINT fk_core_companies_deleted_by FOREIGN KEY (deleted_by) REFERENCES auth.users (id);

ALTER TABLE core.branches
    ADD CONSTRAINT fk_core_branches_created_by FOREIGN KEY (created_by) REFERENCES auth.users (id),
    ADD CONSTRAINT fk_core_branches_updated_by FOREIGN KEY (updated_by) REFERENCES auth.users (id),
    ADD CONSTRAINT fk_core_branches_deleted_by FOREIGN KEY (deleted_by) REFERENCES auth.users (id);

ALTER TABLE core.warehouses
    ADD CONSTRAINT fk_core_warehouses_created_by FOREIGN KEY (created_by) REFERENCES auth.users (id),
    ADD CONSTRAINT fk_core_warehouses_updated_by FOREIGN KEY (updated_by) REFERENCES auth.users (id),
    ADD CONSTRAINT fk_core_warehouses_deleted_by FOREIGN KEY (deleted_by) REFERENCES auth.users (id);

-- =============================================================================
-- SCHEMA: products
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS products;
COMMENT ON SCHEMA products IS 'Product catalog, categories, attributes, pricing.';

CREATE TABLE products.categories (
    id          public_id    PRIMARY KEY,
    parent_id   public_id    REFERENCES products.categories (id),
    name        VARCHAR(150) NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id    REFERENCES auth.users (id),
    updated_by  public_id    REFERENCES auth.users (id),
    deleted_by  public_id    REFERENCES auth.users (id),
    status      SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE INDEX idx_products_categories_parent ON products.categories (parent_id);

CREATE TABLE products.tags (
    id          public_id    PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id    REFERENCES auth.users (id),
    updated_by  public_id    REFERENCES auth.users (id),
    deleted_by  public_id    REFERENCES auth.users (id),
    status      SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE UNIQUE INDEX uq_products_tags_name_active ON products.tags (name) WHERE state = 1;

CREATE TABLE products.attribute_definitions (
    id             public_id    PRIMARY KEY,
    category_id    public_id    NOT NULL REFERENCES products.categories (id),
    name           VARCHAR(150) NOT NULL,
    attribute_type SMALLINT     NOT NULL DEFAULT 1 CHECK (attribute_type BETWEEN 1 AND 4),
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at     TIMESTAMPTZ,
    created_by     public_id    REFERENCES auth.users (id),
    updated_by     public_id    REFERENCES auth.users (id),
    deleted_by     public_id    REFERENCES auth.users (id),
    status         SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state          SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE products.products (
    id              public_id      PRIMARY KEY,
    category_id     public_id      NOT NULL REFERENCES products.categories (id),
    internal_code   VARCHAR(64)    NOT NULL,
    barcode         VARCHAR(64),
    name            VARCHAR(255)   NOT NULL,
    description     TEXT,
    tracks_batch    BOOLEAN        NOT NULL DEFAULT FALSE,
    average_cost    NUMERIC(19, 4) NOT NULL DEFAULT 0,
    base_sale_price NUMERIC(19, 4) NOT NULL DEFAULT 0,
    created_at      TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at      TIMESTAMPTZ,
    created_by      public_id      REFERENCES auth.users (id),
    updated_by      public_id      REFERENCES auth.users (id),
    deleted_by      public_id      REFERENCES auth.users (id),
    status          SMALLINT       NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 3),
    state           SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE UNIQUE INDEX uq_products_products_code_active
    ON products.products (internal_code) WHERE state = 1;

CREATE TABLE products.product_tags (
    id          public_id   PRIMARY KEY,
    product_id  public_id   NOT NULL REFERENCES products.products (id),
    tag_id      public_id   NOT NULL REFERENCES products.tags (id),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id   REFERENCES auth.users (id),
    updated_by  public_id   REFERENCES auth.users (id),
    deleted_by  public_id   REFERENCES auth.users (id),
    status      SMALLINT    NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT    NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (product_id, tag_id)
);

CREATE TABLE products.attribute_values (
    id           public_id    PRIMARY KEY,
    product_id   public_id    NOT NULL REFERENCES products.products (id),
    attribute_id public_id    NOT NULL REFERENCES products.attribute_definitions (id),
    value        VARCHAR(500) NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at   TIMESTAMPTZ,
    created_by   public_id    REFERENCES auth.users (id),
    updated_by   public_id    REFERENCES auth.users (id),
    deleted_by   public_id    REFERENCES auth.users (id),
    status       SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state        SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (product_id, attribute_id)
);

CREATE TABLE products.units_of_measure (
    id          public_id    PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    symbol      VARCHAR(20)  NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id    REFERENCES auth.users (id),
    updated_by  public_id    REFERENCES auth.users (id),
    deleted_by  public_id    REFERENCES auth.users (id),
    status      SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE UNIQUE INDEX uq_products_units_symbol_active
    ON products.units_of_measure (symbol) WHERE state = 1;

CREATE TABLE products.product_units (
    id                public_id      PRIMARY KEY,
    product_id        public_id      NOT NULL REFERENCES products.products (id),
    unit_id           public_id      NOT NULL REFERENCES products.units_of_measure (id),
    is_base_unit      BOOLEAN        NOT NULL DEFAULT FALSE,
    conversion_factor NUMERIC(19, 6) NOT NULL DEFAULT 1 CHECK (conversion_factor > 0),
    created_at        TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at        TIMESTAMPTZ,
    created_by        public_id      REFERENCES auth.users (id),
    updated_by        public_id      REFERENCES auth.users (id),
    deleted_by        public_id      REFERENCES auth.users (id),
    status            SMALLINT       NOT NULL DEFAULT 1 CHECK (status >= 0),
    state             SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (product_id, unit_id)
);

CREATE TABLE products.price_lists (
    id          public_id    PRIMARY KEY,
    name        VARCHAR(150) NOT NULL,
    description VARCHAR(500),
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id    REFERENCES auth.users (id),
    updated_by  public_id    REFERENCES auth.users (id),
    deleted_by  public_id    REFERENCES auth.users (id),
    status      SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE products.product_prices (
    id            public_id      PRIMARY KEY,
    product_id    public_id      NOT NULL REFERENCES products.products (id),
    price_list_id public_id      NOT NULL REFERENCES products.price_lists (id),
    price         NUMERIC(19, 4) NOT NULL CHECK (price >= 0),
    created_at    TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ,
    created_by    public_id      REFERENCES auth.users (id),
    updated_by    public_id      REFERENCES auth.users (id),
    deleted_by    public_id      REFERENCES auth.users (id),
    status        SMALLINT       NOT NULL DEFAULT 1 CHECK (status >= 0),
    state         SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (product_id, price_list_id)
);

CREATE TABLE products.product_warehouse_stock (
    id            public_id      PRIMARY KEY,
    product_id    public_id      NOT NULL REFERENCES products.products (id),
    warehouse_id  public_id      NOT NULL REFERENCES core.warehouses (id),
    current_stock NUMERIC(19, 4) NOT NULL DEFAULT 0,
    minimum_stock NUMERIC(19, 4) NOT NULL DEFAULT 0,
    version       BIGINT         NOT NULL DEFAULT 0,
    created_at    TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ,
    created_by    public_id      REFERENCES auth.users (id),
    updated_by    public_id      REFERENCES auth.users (id),
    deleted_by    public_id      REFERENCES auth.users (id),
    status        SMALLINT       NOT NULL DEFAULT 1 CHECK (status >= 0),
    state         SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (product_id, warehouse_id)
);

-- =============================================================================
-- SCHEMA: inventory
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS inventory;
COMMENT ON SCHEMA inventory IS 'Batches, stock movements, physical counts.';

CREATE TABLE inventory.suppliers (
    id            public_id    PRIMARY KEY,
    name          VARCHAR(255) NOT NULL,
    tax_id        VARCHAR(64),
    contact_name  VARCHAR(150),
    payment_terms VARCHAR(255),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ,
    created_by    public_id    REFERENCES auth.users (id),
    updated_by    public_id    REFERENCES auth.users (id),
    deleted_by    public_id    REFERENCES auth.users (id),
    status        SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state         SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE inventory.batches (
    id              public_id    PRIMARY KEY,
    product_id      public_id    NOT NULL REFERENCES products.products (id),
    supplier_id     public_id    REFERENCES inventory.suppliers (id),
    batch_number    VARCHAR(100) NOT NULL,
    manufactured_at DATE,
    expires_at      DATE,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at      TIMESTAMPTZ,
    created_by      public_id    REFERENCES auth.users (id),
    updated_by      public_id    REFERENCES auth.users (id),
    deleted_by      public_id    REFERENCES auth.users (id),
    status          SMALLINT     NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 3),
    state           SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (product_id, batch_number)
);

CREATE TABLE inventory.batch_stock (
    id                 public_id      PRIMARY KEY,
    batch_id           public_id      NOT NULL REFERENCES inventory.batches (id),
    warehouse_id       public_id      NOT NULL REFERENCES core.warehouses (id),
    available_quantity NUMERIC(19, 4) NOT NULL DEFAULT 0,
    version            BIGINT         NOT NULL DEFAULT 0,
    created_at         TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at         TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at         TIMESTAMPTZ,
    created_by         public_id      REFERENCES auth.users (id),
    updated_by         public_id      REFERENCES auth.users (id),
    deleted_by         public_id      REFERENCES auth.users (id),
    status             SMALLINT       NOT NULL DEFAULT 1 CHECK (status >= 0),
    state              SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (batch_id, warehouse_id)
);

CREATE TABLE inventory.physical_counts (
    id           public_id   PRIMARY KEY,
    warehouse_id public_id   NOT NULL REFERENCES core.warehouses (id),
    started_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    closed_at    TIMESTAMPTZ,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at   TIMESTAMPTZ,
    created_by   public_id   REFERENCES auth.users (id),
    updated_by   public_id   REFERENCES auth.users (id),
    deleted_by   public_id   REFERENCES auth.users (id),
    status       SMALLINT    NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 3),
    state        SMALLINT    NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE inventory.inventory_adjustments (
    id                public_id    PRIMARY KEY,
    warehouse_id      public_id    NOT NULL REFERENCES core.warehouses (id),
    physical_count_id public_id    REFERENCES inventory.physical_counts (id),
    reason            VARCHAR(500) NOT NULL,
    adjusted_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    user_id           public_id    NOT NULL REFERENCES auth.users (id),
    created_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at        TIMESTAMPTZ,
    created_by        public_id    REFERENCES auth.users (id),
    updated_by        public_id    REFERENCES auth.users (id),
    deleted_by        public_id    REFERENCES auth.users (id),
    status            SMALLINT     NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 2),
    state             SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE inventory.inventory_movements (
    id                      public_id      PRIMARY KEY,
    movement_type           SMALLINT       NOT NULL CHECK (movement_type BETWEEN 1 AND 5),
    product_id              public_id      NOT NULL REFERENCES products.products (id),
    batch_id                public_id      REFERENCES inventory.batches (id),
    source_warehouse_id     public_id      REFERENCES core.warehouses (id),
    target_warehouse_id     public_id      REFERENCES core.warehouses (id),
    inventory_adjustment_id public_id      REFERENCES inventory.inventory_adjustments (id),
    quantity                NUMERIC(19, 4) NOT NULL CHECK (quantity > 0),
    unit_cost               NUMERIC(19, 4) NOT NULL DEFAULT 0,
    occurred_at             TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    user_id                 public_id      NOT NULL REFERENCES auth.users (id),
    reference_code          VARCHAR(100),
    created_at              TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at              TIMESTAMPTZ,
    created_by              public_id      REFERENCES auth.users (id),
    updated_by              public_id      REFERENCES auth.users (id),
    deleted_by              public_id      REFERENCES auth.users (id),
    status                  SMALLINT       NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 2),
    state                   SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE INDEX idx_inventory_movements_product
    ON inventory.inventory_movements (product_id, occurred_at DESC);

-- =============================================================================
-- SCHEMA: purchases
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS purchases;
COMMENT ON SCHEMA purchases IS 'Purchases, supplier invoices, accounts payable.';

CREATE TABLE purchases.purchases (
    id             public_id      PRIMARY KEY,
    supplier_id    public_id      NOT NULL REFERENCES inventory.suppliers (id),
    warehouse_id   public_id      NOT NULL REFERENCES core.warehouses (id),
    purchase_date  DATE           NOT NULL DEFAULT CURRENT_DATE,
    invoice_number VARCHAR(100),
    total_amount   NUMERIC(19, 4) NOT NULL DEFAULT 0,
    created_at     TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at     TIMESTAMPTZ,
    created_by     public_id      REFERENCES auth.users (id),
    updated_by     public_id      REFERENCES auth.users (id),
    deleted_by     public_id      REFERENCES auth.users (id),
    status         SMALLINT       NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 3),
    state          SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE purchases.purchase_items (
    id          public_id      PRIMARY KEY,
    purchase_id public_id      NOT NULL REFERENCES purchases.purchases (id),
    product_id  public_id      NOT NULL REFERENCES products.products (id),
    batch_id    public_id      REFERENCES inventory.batches (id),
    quantity    NUMERIC(19, 4) NOT NULL CHECK (quantity > 0),
    unit_cost   NUMERIC(19, 4) NOT NULL CHECK (unit_cost >= 0),
    created_at  TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id      REFERENCES auth.users (id),
    updated_by  public_id      REFERENCES auth.users (id),
    deleted_by  public_id      REFERENCES auth.users (id),
    status      SMALLINT       NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE purchases.accounts_payable (
    id             public_id      PRIMARY KEY,
    purchase_id    public_id      NOT NULL UNIQUE REFERENCES purchases.purchases (id),
    pending_amount NUMERIC(19, 4) NOT NULL CHECK (pending_amount >= 0),
    due_date       DATE           NOT NULL,
    created_at     TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at     TIMESTAMPTZ,
    created_by     public_id      REFERENCES auth.users (id),
    updated_by     public_id      REFERENCES auth.users (id),
    deleted_by     public_id      REFERENCES auth.users (id),
    status         SMALLINT       NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 5),
    state          SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

-- =============================================================================
-- SCHEMA: treasury
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS treasury;
COMMENT ON SCHEMA treasury IS 'Cash registers per branch, sessions, income/expense movements.';

CREATE TABLE treasury.cash_registers (
    id           public_id    PRIMARY KEY,
    branch_id    public_id    NOT NULL REFERENCES core.branches (id),
    warehouse_id public_id    REFERENCES core.warehouses (id),
    name         VARCHAR(100) NOT NULL,
    code         VARCHAR(32)  NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at   TIMESTAMPTZ,
    created_by   public_id    REFERENCES auth.users (id),
    updated_by   public_id    REFERENCES auth.users (id),
    deleted_by   public_id    REFERENCES auth.users (id),
    status       SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state        SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1)),
    UNIQUE (branch_id, code)
);

CREATE TABLE treasury.cash_movement_categories (
    id            public_id    PRIMARY KEY,
    branch_id     public_id    REFERENCES core.branches (id),
    name          VARCHAR(100) NOT NULL,
    category_type SMALLINT     NOT NULL CHECK (category_type IN (1, 2)),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ,
    created_by    public_id    REFERENCES auth.users (id),
    updated_by    public_id    REFERENCES auth.users (id),
    deleted_by    public_id    REFERENCES auth.users (id),
    status        SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state         SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE treasury.cash_register_sessions (
    id                      public_id      PRIMARY KEY,
    cash_register_id        public_id      NOT NULL REFERENCES treasury.cash_registers (id),
    user_id                 public_id      NOT NULL REFERENCES auth.users (id),
    opening_amount          NUMERIC(19, 4) NOT NULL DEFAULT 0,
    expected_closing_amount NUMERIC(19, 4),
    declared_closing_amount NUMERIC(19, 4),
    difference_amount       NUMERIC(19, 4),
    opened_at               TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    closed_at               TIMESTAMPTZ,
    created_at              TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at              TIMESTAMPTZ,
    created_by              public_id      REFERENCES auth.users (id),
    updated_by              public_id      REFERENCES auth.users (id),
    deleted_by              public_id      REFERENCES auth.users (id),
    status                  SMALLINT       NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 2),
    state                   SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE UNIQUE INDEX uq_treasury_open_session
    ON treasury.cash_register_sessions (cash_register_id)
    WHERE status = 1 AND state = 1;

CREATE TABLE treasury.cash_movements (
    id             public_id      PRIMARY KEY,
    session_id     public_id      NOT NULL REFERENCES treasury.cash_register_sessions (id),
    movement_type  SMALLINT       NOT NULL CHECK (movement_type BETWEEN 1 AND 6),
    amount         NUMERIC(19, 4) NOT NULL CHECK (amount > 0),
    category_id    public_id      REFERENCES treasury.cash_movement_categories (id),
    description    VARCHAR(255)   NOT NULL,
    reference_type VARCHAR(50),
    reference_id   public_id,
    occurred_at    TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    user_id        public_id      NOT NULL REFERENCES auth.users (id),
    created_at     TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at     TIMESTAMPTZ,
    created_by     public_id      REFERENCES auth.users (id),
    updated_by     public_id      REFERENCES auth.users (id),
    deleted_by     public_id      REFERENCES auth.users (id),
    status         SMALLINT       NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 2),
    state          SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

-- =============================================================================
-- SCHEMA: sales
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS sales;
COMMENT ON SCHEMA sales IS 'Customers, POS sales, accounts receivable.';

CREATE TABLE sales.customers (
    id            public_id    PRIMARY KEY,
    name          VARCHAR(255) NOT NULL,
    tax_id        VARCHAR(64),
    customer_type SMALLINT     NOT NULL DEFAULT 1 CHECK (customer_type IN (1, 2)),
    email         VARCHAR(255),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ,
    created_by    public_id    REFERENCES auth.users (id),
    updated_by    public_id    REFERENCES auth.users (id),
    deleted_by    public_id    REFERENCES auth.users (id),
    status        SMALLINT     NOT NULL DEFAULT 1 CHECK (status >= 0),
    state         SMALLINT     NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE sales.sales (
    id              public_id      PRIMARY KEY,
    customer_id     public_id      REFERENCES sales.customers (id),
    warehouse_id    public_id      NOT NULL REFERENCES core.warehouses (id),
    cash_session_id public_id      NOT NULL REFERENCES treasury.cash_register_sessions (id),
    sold_at         TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    total_amount    NUMERIC(19, 4) NOT NULL DEFAULT 0,
    created_at      TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at      TIMESTAMPTZ,
    created_by      public_id      REFERENCES auth.users (id),
    updated_by      public_id      REFERENCES auth.users (id),
    deleted_by      public_id      REFERENCES auth.users (id),
    status          SMALLINT       NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 4),
    state           SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE INDEX idx_sales_sales_sold_at ON sales.sales (sold_at DESC);

CREATE TABLE sales.sale_items (
    id          public_id      PRIMARY KEY,
    sale_id     public_id      NOT NULL REFERENCES sales.sales (id),
    product_id  public_id      NOT NULL REFERENCES products.products (id),
    batch_id    public_id      REFERENCES inventory.batches (id),
    quantity    NUMERIC(19, 4) NOT NULL CHECK (quantity > 0),
    unit_price  NUMERIC(19, 4) NOT NULL CHECK (unit_price >= 0),
    unit_cost   NUMERIC(19, 4) NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id      REFERENCES auth.users (id),
    updated_by  public_id      REFERENCES auth.users (id),
    deleted_by  public_id      REFERENCES auth.users (id),
    status      SMALLINT       NOT NULL DEFAULT 1 CHECK (status >= 0),
    state       SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE sales.sale_payments (
    id             public_id      PRIMARY KEY,
    sale_id        public_id      NOT NULL REFERENCES sales.sales (id),
    payment_method SMALLINT       NOT NULL CHECK (payment_method BETWEEN 1 AND 4),
    amount         NUMERIC(19, 4) NOT NULL CHECK (amount > 0),
    created_at     TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at     TIMESTAMPTZ,
    created_by     public_id      REFERENCES auth.users (id),
    updated_by     public_id      REFERENCES auth.users (id),
    deleted_by     public_id      REFERENCES auth.users (id),
    status         SMALLINT       NOT NULL DEFAULT 1 CHECK (status >= 0),
    state          SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE TABLE sales.accounts_receivable (
    id          public_id      PRIMARY KEY,
    sale_id     public_id      NOT NULL UNIQUE REFERENCES sales.sales (id),
    balance     NUMERIC(19, 4) NOT NULL CHECK (balance >= 0),
    due_date    DATE           NOT NULL,
    created_at  TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    deleted_at  TIMESTAMPTZ,
    created_by  public_id      REFERENCES auth.users (id),
    updated_by  public_id      REFERENCES auth.users (id),
    deleted_by  public_id      REFERENCES auth.users (id),
    status      SMALLINT       NOT NULL DEFAULT 1 CHECK (status BETWEEN 1 AND 5),
    state       SMALLINT       NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

-- =============================================================================
-- Triggers on all tables
-- =============================================================================

DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT n.nspname AS schema_name, c.relname AS table_name
        FROM pg_class c
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE c.relkind = 'r'
          AND n.nspname IN ('core', 'auth', 'products', 'inventory', 'purchases', 'treasury', 'sales')
        ORDER BY n.nspname, c.relname
    LOOP
        PERFORM public.register_audit_triggers(r.schema_name, r.table_name);
    END LOOP;
END;
$$;

-- =============================================================================
-- Seed: system modules (RBAC bootstrap)
-- =============================================================================

INSERT INTO auth.modules (id, code, name, sort_order, description) VALUES
    (public.generate_public_id(), 'core',      'Core',       10, 'Company, branches, warehouses'),
    (public.generate_public_id(), 'auth',      'Security',   20, 'Users, roles, permissions, menus'),
    (public.generate_public_id(), 'products',  'Products',   30, 'Catalog and pricing'),
    (public.generate_public_id(), 'inventory', 'Inventory',  40, 'Stock, batches, movements'),
    (public.generate_public_id(), 'purchases', 'Purchases',  50, 'Suppliers and purchases'),
    (public.generate_public_id(), 'treasury',  'Treasury',   60, 'Cash registers and movements'),
    (public.generate_public_id(), 'sales',     'Sales',      70, 'POS and customers'),
    (public.generate_public_id(), 'dashboard', 'Dashboard',  80, 'Reports and analytics');

-- Default role profiles (assign permissions after admin user exists)
INSERT INTO auth.roles (id, code, name, description, is_system) VALUES
    (public.generate_public_id(), 'admin',    'Administrator', 'Full system access',        TRUE),
    (public.generate_public_id(), 'cashier',  'Cashier',       'POS and cash operations',   TRUE),
    (public.generate_public_id(), 'warehouse','Warehouse',     'Inventory operations',    TRUE),
    (public.generate_public_id(), 'purchases','Purchases',     'Purchasing module',         TRUE),
    (public.generate_public_id(), 'readonly', 'Read Only',     'View-only access',          TRUE);

-- Recommended search_path for application connections:
-- SET search_path TO core, auth, products, inventory, purchases, treasury, sales, public;
