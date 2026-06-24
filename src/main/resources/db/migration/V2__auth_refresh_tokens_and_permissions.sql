-- Refresh tokens (rotation + revocation) and core permission seeds

CREATE TABLE auth.refresh_tokens (
    id            public_id   PRIMARY KEY,
    user_id       public_id   NOT NULL REFERENCES auth.users (id),
    token_hash    VARCHAR(64) NOT NULL,
    family_id     public_id   NOT NULL,
    expires_at    TIMESTAMPTZ NOT NULL,
    revoked_at    TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at    TIMESTAMPTZ,
    created_by    public_id   REFERENCES auth.users (id),
    updated_by    public_id   REFERENCES auth.users (id),
    deleted_by    public_id   REFERENCES auth.users (id),
    status        SMALLINT    NOT NULL DEFAULT 1 CHECK (status >= 0),
    state         SMALLINT    NOT NULL DEFAULT 1 CHECK (state IN (0, 1))
);

CREATE UNIQUE INDEX uq_auth_refresh_token_hash_active
    ON auth.refresh_tokens (token_hash)
    WHERE revoked_at IS NULL AND state = 1;

CREATE INDEX idx_auth_refresh_tokens_user
    ON auth.refresh_tokens (user_id, expires_at);

SELECT public.register_audit_triggers('auth', 'refresh_tokens');

-- Core permissions
INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'company.view', 'View companies', 1
FROM auth.modules m WHERE m.code = 'core' AND m.state = 1;

INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'company.create', 'Create companies', 2
FROM auth.modules m WHERE m.code = 'core' AND m.state = 1;

INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'company.update', 'Update companies', 3
FROM auth.modules m WHERE m.code = 'core' AND m.state = 1;

INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'company.delete', 'Delete companies', 4
FROM auth.modules m WHERE m.code = 'core' AND m.state = 1;

INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'branch.view', 'View branches', 1
FROM auth.modules m WHERE m.code = 'core' AND m.state = 1;

INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'branch.create', 'Create branches', 2
FROM auth.modules m WHERE m.code = 'core' AND m.state = 1;

INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'branch.update', 'Update branches', 3
FROM auth.modules m WHERE m.code = 'core' AND m.state = 1;

INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'branch.delete', 'Delete branches', 4
FROM auth.modules m WHERE m.code = 'core' AND m.state = 1;

-- Auth module read permissions
INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'module.view', 'View modules', 1
FROM auth.modules m WHERE m.code = 'auth' AND m.state = 1;

INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'role.view', 'View roles', 1
FROM auth.modules m WHERE m.code = 'auth' AND m.state = 1;

-- Grant all permissions to admin role
INSERT INTO auth.role_permissions (id, role_id, permission_id)
SELECT public.generate_public_id(), r.id, p.id
FROM auth.roles r
CROSS JOIN auth.permissions p
WHERE r.code = 'admin' AND r.state = 1 AND p.state = 1;
