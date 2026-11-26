# Alongside Docker Compose Service Access Reference

**Document ID:** ALS-RP2-01013-INFRA  
**Revision:** 1  
**Status:** Draft  
**Phase:** 1 — Product Vision and Preliminary Architecture  
**Date Created:** 2026-06-18  
**Date Modified:** 2026-06-18  
**Produced By:** Infrastructure Engineer (AI)  
**Approved By:** —  

**Inputs:**
| Document ID | Revision | Title |
|:---|:---:|:---|
| ALS-RP2-01005-ARCH-INFRA | 1 | Infrastructure Architecture |
| ALS-RP2-01004-TECH-INFRA | 1 | Third-Party Technology Specifications |
| ALS-RP2-01012-INFRA | 1 | Alongside Infrastructure Environment Comparison |

**References:**
- ALS-RP2-01005-ARCH-INFRA — Infrastructure Architecture
- ALS-RP2-01004-TECH-INFRA — Third-Party Technology Specifications
- ALS-RP2-01012-INFRA — Alongside Infrastructure Environment Comparison

---

## Purpose

This document is the single source of truth for how each service in the Docker Compose environment is accessed. It must be updated whenever a service is added, modified, or removed.

---

## 1. Access Summary

All services run on the `alongside` Docker bridge network and are accessible from the host machine via the ports listed below.

The host name used in all public URLs is controlled by the `SERVER_HOST` environment variable in `.env` (default: `localhost`). When deploying on a local network server, set `SERVER_HOST` to the server's IP address or hostname (e.g., `192.168.1.100` or `alongside.local`). The `scripts/start.sh` script reads this value and automatically generates a TLS certificate with the correct Subject Alternative Name (SAN) for the configured host.

### 1.1 Via Reverse Proxy (nginx)

All routes below are served through `https://<SERVER_HOST>` (TLS, self-signed cert). HTTP on port 80 redirects to HTTPS automatically.

| Service | Route | Notes |
|---|---|---|
| Hello World API | `https://<SERVER_HOST>/api/` | Integration validator; rate-limited 100 req/min |
| Hello World health | `https://<SERVER_HOST>/health` | Liveness probe (no rate limit) |
| Hello World ready | `https://<SERVER_HOST>/ready` | Readiness probe (no rate limit) |
| Hello World live | `https://<SERVER_HOST>/live` | Liveness probe (no rate limit) |
| Keycloak | `https://<SERVER_HOST>/auth/` | Admin console at `/auth/admin/`; no rate limit (dev) |
| Grafana | `https://<SERVER_HOST>/grafana/` | Dashboards & visualization |
| OpenSearch Dashboards | `https://<SERVER_HOST>/dashboards/` | Audit log UI; no login required (security disabled) |
| MinIO S3 API | `https://<SERVER_HOST>/s3/` | S3-compatible object storage API; 1 GB max upload |
| Swagger UI | `https://<SERVER_HOST>/api-docs/` | OpenAPI 3.1 documentation for all 9 Alongside services |

### 1.2 Direct Port Access

Services accessible directly on the host, bypassing nginx. Replace `<SERVER_HOST>` with the value set in `.env` (default: `localhost`).

| Service | URL | Credentials |
|---|---|---|
| nginx HTTP redirect | `http://<SERVER_HOST>:80` | — (redirects to HTTPS) |
| nginx HTTPS | `https://<SERVER_HOST>:443` | — |
| PostgreSQL | `<SERVER_HOST>:5432` | `POSTGRES_USER` / `POSTGRES_PASSWORD` (.env) |
| OpenSearch | `http://<SERVER_HOST>:9200` | None (security plugin disabled) |
| Kafka (external) | `<SERVER_HOST>:29092` | None |
| ZooKeeper | `<SERVER_HOST>:2181` | None |
| Valkey | `<SERVER_HOST>:6379` | None |
| Keycloak | `http://<SERVER_HOST>:8080/auth/` | `KEYCLOAK_ADMIN_USER` / `KEYCLOAK_ADMIN_PASSWORD` (.env) |
| Prometheus | `http://<SERVER_HOST>:9090` | None |
| Grafana | `http://<SERVER_HOST>:3000` | `admin` / `GRAFANA_ADMIN_PASSWORD` (.env) |
| OpenSearch Dashboards | `http://<SERVER_HOST>:5601` | None (security plugin disabled) |
| Fluent Bit metrics | `http://<SERVER_HOST>:2020` | None |
| MinIO S3 API | `http://<SERVER_HOST>:9000` | `MINIO_ROOT_USER` / `MINIO_ROOT_PASSWORD` (.env) |
| MinIO Console | `http://<SERVER_HOST>:9001` | `MINIO_ROOT_USER` / `MINIO_ROOT_PASSWORD` (.env) |
| Hello World | `http://<SERVER_HOST>:8081` | None |
| Swagger UI | `http://<SERVER_HOST>:8082` | None (internal port; use nginx route in practice) |

---

## 2. Service Details

### 2.1 PostgreSQL
- **Image:** `pgvector/pgvector:pg16`
- **Container:** `alongside-postgres`
- **Extensions:** `pgcrypto`, `vector` (pgvector 0.8+)
- **Databases:** `alongside` (application), `keycloak` (Keycloak internal)
- **Internal URL:** `postgres:5432`
- **Notes:** SSL disabled on the server; connect with `sslmode=disable`.

### 2.2 OpenSearch
- **Image:** `opensearchproject/opensearch:2.11.0`
- **Container:** `alongside-opensearch`
- **Internal URL:** `http://opensearch:9200`
- **Notes:** Security plugin disabled (`DISABLE_SECURITY_PLUGIN=true`). No authentication required. Used for audit log storage via Fluent Bit.

### 2.3 Apache Kafka
- **Image:** `confluentinc/cp-kafka:7.5.3`
- **Container:** `alongside-kafka`
- **Internal URL:** `kafka:9092` (inter-service), `localhost:29092` (host access)
- **Depends on:** ZooKeeper
- **Notes:** Auto topic creation disabled. Single broker (dev only).

### 2.4 ZooKeeper
- **Image:** `confluentinc/cp-zookeeper:7.5.3`
- **Container:** `alongside-zookeeper`
- **Internal URL:** `zookeeper:2181`
- **Notes:** Required by Kafka in Docker Compose. Replaced by KRaft mode in the Kubernetes environment.

### 2.5 Valkey
- **Image:** `valkey/valkey:7.2`
- **Container:** `alongside-valkey`
- **Internal URL:** `redis://valkey:6379`
- **Notes:** Redis-compatible. Connect using a Redis client with the `redis://valkey:6379` URL.

### 2.6 Keycloak
- **Image:** `quay.io/keycloak/keycloak:26.0`
- **Container:** `alongside-keycloak`
- **Internal URL:** `http://keycloak:8080/auth`
- **Public URL:** `https://<SERVER_HOST>/auth/`
- **Admin console:** `https://<SERVER_HOST>/auth/admin/`
- **Depends on:** PostgreSQL (healthy)
- **Notes:** Runs in `start-dev` mode. Context path set to `/auth` via `KC_HTTP_RELATIVE_PATH`. Served behind nginx with `KC_PROXY_HEADERS=xforwarded` and `KC_HOSTNAME_URL=https://<SERVER_HOST>/auth`. The hostname is derived from `SERVER_HOST`.

### 2.7 Prometheus
- **Image:** `prom/prometheus:latest`
- **Container:** `alongside-prometheus`
- **Internal URL:** `http://prometheus:9090`
- **Config:** `configs/prometheus.yml`
- **Notes:** Scrapes metrics from Prometheus itself, OpenSearch, Kafka, and the Hello World service.

### 2.8 Grafana
- **Image:** `grafana/grafana:latest`
- **Container:** `alongside-grafana`
- **Internal URL:** `http://grafana:3000`
- **Public URL:** `https://<SERVER_HOST>/grafana/`
- **Depends on:** Prometheus
- **Notes:** Served at subpath via `GF_SERVER_SERVE_FROM_SUB_PATH=true` and `GF_SERVER_ROOT_URL=https://<SERVER_HOST>/grafana/`. The hostname is derived from `SERVER_HOST`.

### 2.9 OpenSearch Dashboards
- **Image:** `opensearchproject/opensearch-dashboards:2.11.0`
- **Container:** `alongside-dashboards`
- **Internal URL:** `http://opensearch-dashboards:5601`
- **Public URL:** `https://<SERVER_HOST>/dashboards/`
- **Depends on:** OpenSearch (healthy)
- **Notes:** Security plugin disabled (`DISABLE_SECURITY_DASHBOARDS_PLUGIN=true`). Served at subpath via `SERVER_BASEPATH=/dashboards` and `SERVER_REWRITEBASEPATH=true`.

### 2.10 Fluent Bit
- **Image:** `fluent/fluent-bit:latest`
- **Container:** `alongside-fluent-bit`
- **Internal URL:** `http://fluent-bit:2020` (metrics endpoint)
- **Depends on:** OpenSearch (healthy)
- **Config:** `configs/fluent-bit.conf`, `configs/fluent-bit-parsers.conf`
- **Notes:** Tails Docker container log files (`/var/lib/docker/containers/**/*-json.log`) and ships them to OpenSearch under the `alongside-log-*` index pattern.

### 2.11 nginx
- **Image:** `nginx:latest`
- **Container:** `alongside-nginx`
- **Ports:** `80` (HTTP→HTTPS redirect), `443` (HTTPS)
- **Config:** `configs/nginx.conf`
- **TLS:** Self-signed cert at `configs/certs/cert.pem` / `configs/certs/key.pem`; generated by `scripts/start.sh` with CN and SAN set to `SERVER_HOST`
- **Depends on:** Hello World (healthy)
- **Notes:** Acts as the single HTTPS entry point. Rate limit: 100 req/min on `/api/`. Uses `server_name _` (catch-all) so it responds to requests on any hostname, including IP addresses.

### 2.12 MinIO
- **Image:** `minio/minio:latest`
- **Container:** `alongside-minio`
- **S3 API internal URL:** `http://minio:9000`
- **S3 API public URL:** `https://<SERVER_HOST>/s3/`
- **Console URL:** `http://<SERVER_HOST>:9001` (direct only — not proxied)
- **Notes:** S3-compatible object storage. Console cannot be proxied at a subpath; access it directly on port 9001. Max upload size through nginx is 1 GB.

### 2.13 Swagger UI
- **Image:** `swaggerapi/swagger-ui:latest`
- **Container:** `alongside-swagger-ui`
- **Internal URL:** `http://swagger-ui:8080`
- **Public URL:** `https://<SERVER_HOST>/api-docs/`
- **Config:** `configs/swagger/specs/*.yaml`
- **Notes:** Serves OpenAPI 3.1 documentation for all 9 Alongside services via a dropdown selector. Spec files are in `configs/swagger/specs/` — replace placeholder files with real specs as services are implemented. Uses `BASE_URL=/api-docs` so all asset paths resolve correctly through nginx.

### 2.14 Hello World
- **Image:** Built from `src/services/hello-world`
- **Container:** `alongside-hello-world`
- **Internal URL:** `http://hello-world:8081`
- **Public URL:** `https://<SERVER_HOST>/api/`
- **Depends on:** PostgreSQL, OpenSearch, Kafka, Valkey, Keycloak (all healthy)
- **Endpoints:**

| Endpoint | Method | Description |
|---|---|---|
| `/health` | GET | Full component health check (DB, Kafka, Valkey) |
| `/ready` | GET | Readiness probe |
| `/live` | GET | Liveness probe |
| `/metrics` | GET | Prometheus metrics |

---

## 3. Internal Service-to-Service URLs

Application services connecting to infrastructure components from within the Docker network should use these URLs:

| Component | Internal URL |
|---|---|
| PostgreSQL | `postgresql://alongside:<password>@postgres:5432/alongside?sslmode=disable` |
| OpenSearch | `http://opensearch:9200` |
| Kafka brokers | `kafka:9092` |
| Valkey | `redis://valkey:6379` |
| Keycloak | `http://keycloak:8080/auth` |
| MinIO S3 API | `http://minio:9000` |
| Prometheus | `http://prometheus:9090` |

---

## 4. Environment Variables

All credentials and ports are configured via `.env` (copy from `.env.example`). Never commit `.env` to version control.

| Variable | Service | Default in .env.example |
|---|---|---|
| `SERVER_HOST` | nginx / Keycloak / Grafana / Kafka | `localhost` |
| `POSTGRES_DB` | PostgreSQL | `alongside` |
| `POSTGRES_USER` | PostgreSQL | `alongside` |
| `POSTGRES_PASSWORD` | PostgreSQL | — |
| `POSTGRES_PORT` | PostgreSQL | `5432` |
| `KEYCLOAK_ADMIN_USER` | Keycloak | `admin` |
| `KEYCLOAK_ADMIN_PASSWORD` | Keycloak | — |
| `KEYCLOAK_DATABASE_PASSWORD` | Keycloak / PostgreSQL | — |
| `KEYCLOAK_PORT` | Keycloak | `8080` |
| `GRAFANA_ADMIN_PASSWORD` | Grafana | — |
| `GRAFANA_PORT` | Grafana | `3000` |
| `MINIO_ROOT_USER` | MinIO | `alongside` |
| `MINIO_ROOT_PASSWORD` | MinIO | — |
| `MINIO_PORT` | MinIO S3 API | `9000` |
| `MINIO_CONSOLE_PORT` | MinIO Console | `9001` |
| `OPENSEARCH_PORT` | OpenSearch | `9200` |
| `DASHBOARDS_PORT` | OpenSearch Dashboards | `5601` |
| `PROMETHEUS_PORT` | Prometheus | `9090` |
| `VALKEY_PORT` | Valkey | `6379` |
| `ZOOKEEPER_PORT` | ZooKeeper | `2181` |
| `FLUENT_BIT_PORT` | Fluent Bit | `2020` |
| `HELLO_WORLD_PORT` | Hello World | `8081` |
| `SWAGGER_UI_PORT` | Swagger UI | `8082` |

---

## 5. Network Deployment

By default the environment runs on `localhost` (single-workstation development). To expose services on a local network server:

1. Set `SERVER_HOST` in `.env` to the server's IP address or DNS hostname:
   ```
   SERVER_HOST=192.168.1.100      # by IP
   SERVER_HOST=alongside.local    # by hostname (requires DNS or /etc/hosts on clients)
   ```
2. Run `scripts/start.sh`. The script detects when `SERVER_HOST` differs from the current TLS certificate's CN and regenerates the cert automatically with the correct SAN (`IP:<addr>` for IP addresses, `DNS:<name>` for hostnames).
3. On client machines, import `configs/certs/cert.pem` as a trusted CA to avoid browser TLS warnings, or use `-k`/`--insecure` for curl-based access.

Services that embed the public URL in their configuration (`Keycloak`, `Grafana`, `Kafka`) automatically use `SERVER_HOST` via environment variable substitution in `docker-compose.yml`.

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
