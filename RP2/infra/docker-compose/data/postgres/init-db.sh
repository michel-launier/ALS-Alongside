#!/bin/bash
# =============================================================
# Alongside — PostgreSQL Initialization Script
# Runs automatically on first container start via
# /docker-entrypoint-initdb.d/ (only when data volume is empty).
#
# Environment variables available here come from the postgres
# service definition in docker-compose.yml.
# =============================================================
set -e

# ------------------------------------------------------------
# Keycloak database & user
# Password is injected from KEYCLOAK_DATABASE_PASSWORD env var.
# ------------------------------------------------------------
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-EOSQL
    CREATE DATABASE keycloak;
    CREATE USER keycloak WITH PASSWORD '${KEYCLOAK_DATABASE_PASSWORD}';
    GRANT ALL PRIVILEGES ON DATABASE keycloak TO keycloak;
EOSQL

# Grant schema access (required for PostgreSQL 15+)
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "keycloak" <<-EOSQL
    GRANT ALL ON SCHEMA public TO keycloak;
EOSQL

# ------------------------------------------------------------
# Alongside application schema
# ------------------------------------------------------------
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    CREATE EXTENSION IF NOT EXISTS "pgcrypto";
    CREATE EXTENSION IF NOT EXISTS "vector";

    CREATE TABLE IF NOT EXISTS tenant (
        id         UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
        name       VARCHAR(255) NOT NULL,
        created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
    );

    CREATE TABLE IF NOT EXISTS audit_log (
        id         UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
        tenant_id  UUID         NOT NULL REFERENCES tenant(id),
        action     VARCHAR(255) NOT NULL,
        actor      VARCHAR(255),
        created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
    );

    CREATE INDEX IF NOT EXISTS idx_audit_log_tenant_id      ON audit_log(tenant_id);
    CREATE INDEX IF NOT EXISTS idx_audit_log_created_at     ON audit_log(created_at);
    CREATE INDEX IF NOT EXISTS idx_audit_log_tenant_created ON audit_log(tenant_id, created_at);

    INSERT INTO tenant (name) VALUES ('Test Tenant') ON CONFLICT DO NOTHING;
EOSQL

echo "Database initialization complete."
