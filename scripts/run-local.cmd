@echo off
setlocal
cd /d "%~dp0.."

if not exist pom.xml (
  echo [ERROR] No se encontro pom.xml. Este script debe vivir en ws_summarket\scripts\
  exit /b 1
)

if not exist .env (
  echo [AVISO] No hay archivo .env — Spring usara valores por defecto de application.yml
  echo         Copia .env.example a .env si necesitas personalizar la BD:
  echo           copy .env.example .env
  echo.
)

echo Arrancando ws_summarket desde %CD%
echo GraphQL: http://localhost:8080/graphql
echo.

mvn spring-boot:run
exit /b %ERRORLEVEL%
