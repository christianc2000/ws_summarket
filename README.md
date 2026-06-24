# ws_summarket — Backend API

Spring Boot monolith (modular packages) for Summarket inventory & sales.

## Stack

- Java 21 · Spring Boot 3.3 · GraphQL · JPA · Flyway · PostgreSQL 16 · Spring Security · JWT (JJWT)

## Quick start

### 1. Database

**Opción A — Docker**

```bash
cd ws_summarket
docker compose up -d
```

**Opción B — PostgreSQL instalado en Windows (sin Docker)**

1. Instala [PostgreSQL 16](https://www.postgresql.org/download/windows/) (o usa uno ya instalado).
2. Crea usuario y base de datos:

```powershell
cd ws_summarket
psql -U postgres -f scripts/init-db-local.sql
```

3. Copia variables de entorno:

```powershell
copy .env.example .env
```

Edita `.env` si tu PostgreSQL usa otro host, puerto, usuario o contraseña.

Flyway aplicará `V1`, `V2` y `V3` al primer arranque del API.

Connection defaults (también en `.env.example`):

| Variable | Default | Nota |
|---|---|---|
| `DB_HOST` | `localhost` | |
| `DB_PORT` | `5432` | En Windows puede ser otro (ej. `5434`). Revisa `postgresql.conf` → `port =` |
| `DB_NAME` | `summarket` |
| `DB_USER` | `summarket` |
| `DB_PASSWORD` | `summarket` |

Flyway runs `V1` (schema), `V2` (JWT permissions), `V3` (navigation menus seed) on startup.

### 2. Environment (JWT & bootstrap)

| Variable | Default | Description |
|---|---|---|
| `JWT_SECRET` | *(dev placeholder)* | HMAC secret, **min 32 chars** — change in production |
| `JWT_ISSUER` | `ws-summarket` | Token issuer claim |
| `JWT_ACCESS_MINUTES` | `15` | Access token TTL |
| `JWT_REFRESH_DAYS` | `7` | Refresh token TTL |
| `BOOTSTRAP_ADMIN_ENABLED` | `true` | Create initial admin if no users exist |
| `BOOTSTRAP_ADMIN_EMAIL` | `admin@summarket.local` | Bootstrap admin email |
| `BOOTSTRAP_ADMIN_PASSWORD` | `ChangeMe123!` | Bootstrap admin password |

### 3. Run API

**Importante:** ejecuta Maven desde la carpeta `ws_summarket` (donde está `pom.xml`), no desde `scripts\`.

```powershell
cd E:\LEANSOFT\Summarket\ws_summarket
mvn spring-boot:run
```

Con variables de entorno (sin depender de política de PowerShell):

```cmd
cd E:\LEANSOFT\Summarket\ws_summarket
scripts\run-local.cmd
```

O con PowerShell (si la ejecución de scripts está permitida):

```powershell
cd E:\LEANSOFT\Summarket\ws_summarket
.\scripts\run-local.ps1
```

Si `run-local.ps1` falla por *execution policy*, usa `run-local.cmd` o solo `mvn spring-boot:run` desde `ws_summarket`.

Copia `.env` antes del primer arranque:

```powershell
copy .env.example .env
```

Perfil `dev` (SQL en consola): define `SPRING_PROFILES_ACTIVE=dev` en `.env`.

### 4. Authenticate (GraphQL)

GraphiQL: http://localhost:8080/graphiql

**Login** (public mutation):

```graphql
mutation {
  login(input: { email: "admin@summarket.local", password: "ChangeMe123!" }) {
    accessToken
    refreshToken
    expiresIn
    user { id email permissions }
  }
}
```

Send subsequent requests with header:

```
Authorization: Bearer <accessToken>
```

**Refresh** (public mutation):

```graphql
mutation {
  refreshToken(input: { refreshToken: "<refreshToken>" }) {
    accessToken
    refreshToken
    expiresIn
  }
}
```

**Logout** (requires access token; revokes refresh token if provided):

```graphql
mutation {
  logout(input: { refreshToken: "<refreshToken>" })
}
```

**Current user**:

```graphql
query {
  me { id email displayName permissions }
  myMenus {
    code
    name
    routePath
    icon
    children { code name routePath }
  }
}
```

### 5. Core CRUD (requires permissions)

| Operation | Permission |
|---|---|
| `companies`, `company` | `core.company.view` |
| `createCompany` | `core.company.create` |
| `updateCompany` | `core.company.update` |
| `deleteCompany` | `core.company.delete` |
| `branches`, `branch` | `core.branch.view` |
| `createBranch` | `core.branch.create` |
| `updateBranch` | `core.branch.update` |
| `deleteBranch` | `core.branch.delete` |
| `modules` | `auth.module.view` |
| `roles` | `auth.role.view` |

Example (with Bearer token):

```graphql
mutation {
  createCompany(input: {
    legalName: "Acme Corp"
    taxId: "20123456789"
    countryCode: "PE"
  }) {
    id
    legalName
  }
}
```

### 6. Health (public)

```graphql
query {
  health {
    status
    database
    activeModules
    activeRoles
  }
}
```

## Security measures

- **Stateless JWT**: access tokens (short-lived) + refresh tokens (stored hashed, rotation on refresh)
- **Refresh token reuse detection**: revokes entire token family on reuse
- **BCrypt** password hashing (strength 12)
- **RBAC**: permissions in access token; `@PreAuthorize` on every resolver
- **HTTP headers**: HSTS, `X-Content-Type-Options`, `X-Frame-Options: DENY`
- **CORS**: localhost origins with credentials
- **Bootstrap admin**: only when database has zero users

## Project layout

```
src/main/java/com/summarket/system/
├── common/          # config, security, persistence, health, exceptions
├── core/            # company, branch
├── auth/            # user, role, module, permission, JWT
├── products/
├── inventory/
├── purchases/
├── treasury/
└── sales/
```

## Profiles

| Profile | Use |
|---|---|
| `dev` | SQL logging |
| `test` | Testcontainers PostgreSQL |

## Tests

```bash
mvn test
```

Requires Docker (Testcontainers).
