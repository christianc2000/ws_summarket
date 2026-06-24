-- Ejecutar como superusuario (postgres) en PostgreSQL local.
-- psql -U postgres -f scripts/init-db-local.sql
--
-- Si el usuario o la BD ya existen, ignora los errores correspondientes.

CREATE USER summarket WITH PASSWORD 'summarket';
CREATE DATABASE summarket OWNER summarket;
GRANT ALL PRIVILEGES ON DATABASE summarket TO summarket;
