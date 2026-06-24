-- Navigation menus for Summarket Phase 0 + menu.view permission

INSERT INTO auth.permissions (id, module_id, code, name, action_type)
SELECT public.generate_public_id(), m.id, 'menu.view', 'View navigation menus', 1
FROM auth.modules m
WHERE m.code = 'auth' AND m.state = 1
  AND NOT EXISTS (
    SELECT 1 FROM auth.permissions p
    WHERE p.module_id = m.id AND p.code = 'menu.view' AND p.state = 1
  );

-- Dashboard (no permission required)
INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order)
SELECT public.generate_public_id(), m.id, NULL, 'dashboard', 'Dashboard', '/summarket/dashboard', 'fa-th-large', 2, 10
FROM auth.modules m
WHERE m.code = 'dashboard' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'dashboard' AND state = 1);

-- Core group
INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order)
SELECT public.generate_public_id(), m.id, NULL, 'core_group', 'Core', NULL, 'fa-building', 1, 20
FROM auth.modules m
WHERE m.code = 'core' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'core_group' AND state = 1);

INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order, permission_id)
SELECT public.generate_public_id(), m.id, parent.id, 'core_companies', 'Companies', '/summarket/core/companies', 'fa-briefcase', 2, 21, p.id
FROM auth.modules m
JOIN auth.menus parent ON parent.code = 'core_group' AND parent.state = 1
JOIN auth.permissions p ON p.module_id = m.id AND p.code = 'company.view' AND p.state = 1
WHERE m.code = 'core' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'core_companies' AND state = 1);

INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order, permission_id)
SELECT public.generate_public_id(), m.id, parent.id, 'core_branches', 'Branches', '/summarket/core/branches', 'fa-map-marker', 2, 22, p.id
FROM auth.modules m
JOIN auth.menus parent ON parent.code = 'core_group' AND parent.state = 1
JOIN auth.permissions p ON p.module_id = m.id AND p.code = 'branch.view' AND p.state = 1
WHERE m.code = 'core' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'core_branches' AND state = 1);

-- Security group
INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order)
SELECT public.generate_public_id(), m.id, NULL, 'auth_group', 'Security', NULL, 'fa-shield', 1, 30
FROM auth.modules m
WHERE m.code = 'auth' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'auth_group' AND state = 1);

INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order, permission_id)
SELECT public.generate_public_id(), m.id, parent.id, 'auth_modules', 'Modules', '/summarket/auth/modules', 'fa-cubes', 2, 31, p.id
FROM auth.modules m
JOIN auth.menus parent ON parent.code = 'auth_group' AND parent.state = 1
JOIN auth.permissions p ON p.module_id = m.id AND p.code = 'module.view' AND p.state = 1
WHERE m.code = 'auth' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'auth_modules' AND state = 1);

INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order, permission_id)
SELECT public.generate_public_id(), m.id, parent.id, 'auth_roles', 'Roles', '/summarket/auth/roles', 'fa-users', 2, 32, p.id
FROM auth.modules m
JOIN auth.menus parent ON parent.code = 'auth_group' AND parent.state = 1
JOIN auth.permissions p ON p.module_id = m.id AND p.code = 'role.view' AND p.state = 1
WHERE m.code = 'auth' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'auth_roles' AND state = 1);

-- Phase 1 placeholders (visible structure, routes TBD)
INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order)
SELECT public.generate_public_id(), m.id, NULL, 'products_group', 'Products', NULL, 'fa-tags', 1, 40
FROM auth.modules m
WHERE m.code = 'products' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'products_group' AND state = 1);

INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order)
SELECT public.generate_public_id(), m.id, NULL, 'inventory_group', 'Inventory', NULL, 'fa-cubes', 1, 50
FROM auth.modules m
WHERE m.code = 'inventory' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'inventory_group' AND state = 1);

INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order)
SELECT public.generate_public_id(), m.id, NULL, 'purchases_group', 'Purchases', NULL, 'fa-truck', 1, 60
FROM auth.modules m
WHERE m.code = 'purchases' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'purchases_group' AND state = 1);

INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order)
SELECT public.generate_public_id(), m.id, NULL, 'treasury_group', 'Treasury', NULL, 'fa-money', 1, 70
FROM auth.modules m
WHERE m.code = 'treasury' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'treasury_group' AND state = 1);

INSERT INTO auth.menus (id, module_id, parent_id, code, name, route_path, icon, menu_type, sort_order)
SELECT public.generate_public_id(), m.id, NULL, 'sales_group', 'Sales', NULL, 'fa-shopping-cart', 1, 80
FROM auth.modules m
WHERE m.code = 'sales' AND m.state = 1
  AND NOT EXISTS (SELECT 1 FROM auth.menus WHERE code = 'sales_group' AND state = 1);

-- Grant new permission to admin
INSERT INTO auth.role_permissions (id, role_id, permission_id)
SELECT public.generate_public_id(), r.id, p.id
FROM auth.roles r
JOIN auth.permissions p ON p.state = 1
JOIN auth.modules m ON m.id = p.module_id AND m.code = 'auth' AND p.code = 'menu.view'
WHERE r.code = 'admin' AND r.state = 1
  AND NOT EXISTS (
    SELECT 1 FROM auth.role_permissions rp
    WHERE rp.role_id = r.id AND rp.permission_id = p.id AND rp.state = 1
  );

-- Link all menus to admin role
INSERT INTO auth.role_menus (id, role_id, menu_id)
SELECT public.generate_public_id(), r.id, m.id
FROM auth.roles r
CROSS JOIN auth.menus m
WHERE r.code = 'admin' AND r.state = 1 AND m.state = 1
  AND NOT EXISTS (
    SELECT 1 FROM auth.role_menus rm
    WHERE rm.role_id = r.id AND rm.menu_id = m.id AND rm.state = 1
  );
