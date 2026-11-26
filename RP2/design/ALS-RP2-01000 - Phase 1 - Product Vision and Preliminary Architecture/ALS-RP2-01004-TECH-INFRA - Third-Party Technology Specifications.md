# Third-Party Technology Specification

**Artifact ID:** ALS-RP2-01004
**Version:** 3
**Last Updated:** 2026-09-08

---

## 1. Technology Inventory

### 1.1 Data Storage

| Technology | Version (pinned) | License | Purpose | Consumers | Deployment Notes |
|:---|:---:|:---|:---|:---|:---|
| PostgreSQL | 17.4 | PostgreSQL License | Primary relational data store for all domain entities, user accounts, roles, and audit logs; multi-tenant row-level security | All 9 services with persistent state | Self-hosted container; streaming replication for HA |
| pgvector | 0.8.0 | PostgreSQL License | Vector similarity extension for PostgreSQL; stores and queries RAG embeddings | RAG & Knowledge (S6) | Self-hosted PostgreSQL extension; bundled with PostgreSQL container |
| PgBouncer | 1.23.0 | BSD-2-Clause | Connection pooling for PostgreSQL; reduces connection overhead and enforces per-service connection limits | All backend services that access PostgreSQL | Self-hosted container; sidecar alongside PostgreSQL or standalone pod – required to meet 500 concurrent connection target |
| CloudNativePG | 1.25.0 | Apache-2.0 | Kubernetes operator for automated PostgreSQL cluster management, failover, backups, and self-healing | PostgreSQL instances (operator itself) | Self-hosted as Kubernetes CRD; operator runs in system namespace; manages PostgreSQL StatefulSet |
| WAL‑G | 3.0.3 | Apache-2.0 | Continuous WAL archiving and basebackup tool for PostgreSQL; stores backups and WAL segments to MinIO | PostgreSQL (used by operator and cron jobs) | Self-hosted binary bundled with PostgreSQL container or as a separate init container; backup scheduling through CloudNativePG or a Kubernetes CronJob |
| Valkey | 8.1.0 | BSD-3-Clause | In-memory cache; deferred for MVP — provisioned for post-MVP session cache, JWT short-circuit validation, rate-limit counters, distributed locks | Identity & Auth (S1), AI Teammate (S3), Workflow Orchestration (S4) — post-MVP | Self-hosted container; not provisioned by default for MVP; technology choice fixed to avoid later rework |
| MinIO | RELEASE.2026-07-30T00-00-00Z | AGPL-3.0 | S3-compatible object storage; stores artifact version blobs, templates, and binary content | Artifact & Review (S5), RAG & Knowledge (S6) | Self-hosted container; cross-region replication for backup |

### 1.2 Event Streaming

| Technology | Version (pinned) | License | Purpose | Consumers | Deployment Notes |
|:---|:---:|:---|:---|:---|:---|
| Apache Kafka | 3.9.0 | Apache-2.0 | Asynchronous event bus for inter-service messaging, Release Package workflow orchestration, and Outbox Pattern relay for audit logs | All services as producer/consumer | Self-hosted; KRaft mode (no ZooKeeper); multi-broker cluster for HA |

### 1.3 Monitoring and Observability

| Technology | Version (pinned) | License | Purpose | Consumers | Deployment Notes |
|:---|:---:|:---|:---|:---|:---|
| Prometheus | 3.1.0 | Apache-2.0 | Metrics collection and alerting; scrapes all service `/metrics` endpoints | All services, infrastructure monitoring | Self-hosted container |
| Grafana | 11.5.1 | AGPL-3.0 | Metrics visualization and dashboards; operational monitoring UI | Operations team | Self-hosted container |
| OpenSearch | 2.18.0 | Apache-2.0 | Centralized log aggregation and storage; full-text search over audit events; 30-day retention for SOC 2 readiness | Audit & Compliance (S9), all services (log producers) | Self-hosted container; daily index rotation |
| Fluent Bit | 3.2.4 | Apache-2.0 | Lightweight log aggregation agent; collects Docker container logs and forwards to OpenSearch | All services (log producers) | Self-hosted container; sidecar or DaemonSet |
| Grafana Tempo | 3.0.3 | AGPL-3.0 | Distributed tracing storage and querying; stores traces in MinIO object storage; OpenTelemetry/OTLP-native | All services (trace producers) | Self-hosted container; completes Grafana observability stack (Prometheus metrics + Grafana + Loki logs in future) |

### 1.4 Identity and Access Management

| Technology | Version (pinned) | License | Purpose | Consumers | Deployment Notes |
|:---|:---:|:---|:---|:---|:---|
| Keycloak | 26.1.3 | Apache-2.0 | OIDC/OAuth 2.0/SAML identity provider; SSO (Google, Apple, enterprise SAML) — planned Phase 1+; JWT issuance and JWKS endpoint | Identity & Auth (S1); JWT validated locally by all services | Self-hosted container; MVP uses local bcrypt authentication per REQ-INFRA INFRA-007; Keycloak provisioned for Phase 1+ SSO |

### 1.5 Container and Orchestration Runtime

| Technology | Version (pinned) | License | Purpose | Consumers | Deployment Notes |
|:---|:---:|:---|:---|:---|:---|
| Docker Engine | 27.3.1 | Apache-2.0 | Container runtime for all services; consistent packaging across environments | Development environment, CI runner | Developer workstation |
| Docker Compose | 2.32.0 | Apache-2.0 | Multi-container orchestration for development; dependency ordering, health checks | Development environment | Developer workstation |
| Kubernetes | 1.32.0 | Apache-2.0 | Production and staging container orchestration; self-healing, rolling updates, scaling | Production and staging environments | Self-hosted on bare metal; single-node for staging, 3+ nodes for production |
| Calico | 3.29.0 | Apache-2.0 | Container Network Interface (CNI) for Kubernetes; provides pod networking and NetworkPolicy enforcement | Kubernetes cluster networking | Self-hosted; deployed as DaemonSet per node |

### 1.6 Networking and Ingress

| Technology | Version (pinned) | License | Purpose | Consumers | Deployment Notes |
|:---|:---:|:---|:---|:---|:---|
| Nginx | 1.27.4 | BSD-2-Clause | Reverse proxy and TLS termination; routes to all services; rate limiting | External clients | Self-hosted container |
| cert-manager | 1.17.0 | Apache-2.0 | Automated TLS certificate lifecycle; internal root CA for self-hosted bare metal; ACME (Let's Encrypt) for publicly reachable endpoints | Kubernetes ingress | Kubernetes operator; internal root CA for production bare metal |
| ingress-nginx | 1.12.0 | Apache-2.0 | Kubernetes Ingress controller that runs Nginx as the cluster ingress; exposes services via Ingress resources with TLS, routing, and rate limiting | All exposed services (Ingress resources) | Self-hosted; deployed via Helm chart as a DaemonSet or Deployment |

### 1.7 Build and CI/CD Tooling

| Technology | Version (pinned) | License | Purpose | Consumers | Deployment Notes |
|:---|:---:|:---|:---|:---|:---|
| Go | 1.24.0 | BSD-style (Go License) | Primary programming language for all 9 backend services; stateless, compiled microservices | All backend service builds, CI runner | CI runner |
| Node.js | 22.12.0 LTS | MIT | Frontend build toolchain; TypeScript/JavaScript compilation and bundling | Frontend application build, CI runner | CI runner |
| Docker BuildKit | 0.19.0 | Apache-2.0 | Container image build | CI pipeline | CI runner |

### 1.8 Secrets Management

| Technology | Version (pinned) | License | Purpose | Consumers | Deployment Notes |
|:---|:---:|:---|:---|:---|:---|
| HashiCorp Vault | 1.19.0 | BUSL-1.1 (HashiCorp Business Source License) | Secrets storage and access control; database passwords, API keys, TLS private keys | All services, infrastructure | Self-hosted container; integration with Kubernetes for pod-level secret injection |

### 1.9 External SaaS APIs

| Technology | Version (pinned) | License | Purpose | Consumers | Deployment Notes |
|:---|:---:|:---|:---|:---|:---|
| Anthropic Claude API | N/A — SaaS | Proprietary (Anthropic) | Primary LLM for AI Teammate execution, AI-Prompt Wizard generation, and RAG synthesis | AI Teammate (S3), RAG & Knowledge (S6) | External SaaS; HTTPS API |
| Abacus AI API | N/A — SaaS | Proprietary (Abacus AI) | Secondary LLM provider; fine-tuned custom AI Teammate models; Anthropic fallback | AI Teammate (S3), RAG & Knowledge (S6) | External SaaS; HTTPS API |
| Stripe API | N/A — SaaS | Proprietary (Stripe) | Payment processing, subscription billing, invoice generation, webhook-driven payment events | Marketplace (S7), Billing & Usage (S8) | External SaaS; HTTPS API with webhooks |
| Google OAuth 2.0 | N/A — SaaS | Proprietary (Google) | SSO identity provider for Google-authenticated users (Phase 1+) | Identity & Auth (S1) via Keycloak federation | External SaaS; OAuth 2.0 protocol |
| Apple Sign-In | N/A — SaaS | Proprietary (Apple) | SSO identity provider for Apple-authenticated users (Phase 1+) | Identity & Auth (S1) via Keycloak federation | External SaaS; OAuth 2.0 protocol |

---

## 2. License Compliance Summary

License compliance: PROVISIONAL — documented from public sources; formal legal/compliance review pending and required before G1 gate passage. This applies to all 30 technologies listed in Section 1.

> *Note: AGPL-3.0 licenses (e.g., MinIO, Grafana, Grafana Tempo) and BUSL-1.1 (HashiCorp Vault) require legal review if the product is distributed as SaaS or if these components are modified. Proprietary SaaS APIs require commercial agreements. Marked as "Review Required" — obtain written legal sign-off before approving.*

---

## 3. Technology Rationale

### 3.1 Data Storage

- **PostgreSQL 17.4:** Selected per REQ-INFRA INFRA-001 for persistent storage of all domain entities, team/role data, user accounts, and audit logs. PostgreSQL License is permissive and compatible with self-hosted bare-metal deployment. Version 17.4 is the current latest stable release.
- **pgvector 0.8.0:** Bundled with PostgreSQL to support AI embedding workloads required by the AI Teammate Workforce (FEAT-001). Eliminates need for a separate vector database. Version 0.8.0 is the latest stable release compatible with PostgreSQL 17.4.
- **PgBouncer 1.23.0:** Connection pooler required to meet REQ-INFRA’s 500 concurrent connection target (ARCH-INFRA §2 component inventory). Reduces PostgreSQL connection overhead without modifying application code. BSD‑2‑Clause license is permissive. Alternatives considered: pgpool‑II (more features but higher complexity), direct application connection pooling (not viable for microservice isolation). Version 1.23.0 is the latest stable release.
- **CloudNativePG 1.25.0:** Kubernetes operator selected per FLAG‑002@r2 human decision to automate PostgreSQL failover and backup. Provides declarative cluster management (ARCH-INFRA §4.1). Apache‑2.0 license. Alternatives: Patroni (operator not native K8s, higher complexity), manual failover (rejected for HA requirement). Version 1.25.0 is the latest stable release.
- **WAL‑G 3.0.3:** Continuous WAL archiving and basebackup tool used for PostgreSQL to MinIO backups (ARCH-INFRA §4.1). Apache‑2.0 license. Lightweight alternative to pgBackRest; chosen for MinIO/S3 compatibility and active community support. Version 3.0.3 is the latest stable release.
- **Valkey 8.1.0:** Chosen per REQ-INFRA INFRA-006 as the designated in-memory cache. Deferred for MVP — deferred per FLAG-005@r5 decision. BSD-3-Clause license is permissive. Redis-compatible for ecosystem tooling familiarity.
- **MinIO RELEASE.2026-07-30T00-00-00Z:** S3-compatible object storage per REQ-INFRA INFRA-005 for artifact version blobs, templates, and binary content. AGPL-3.0 license requires legal review for SaaS distribution but is compatible with self-hosted bare metal if unmodified. Pinned to the latest release available at the time of REQ-INFRA versioning.

### 3.2 Event Streaming

- **Apache Kafka 3.9.0:** Event backbone per REQ-INFRA INFRA-002 for Release Package workflow orchestration (FEAT-002), consistency review triggers (FEAT-004), and cross-service eventual consistency. Apache-2.0 license is permissive. KRaft mode eliminates ZooKeeper dependency, simplifying the deployment topology. Version 3.9.0 is the current latest stable release.

### 3.3 Monitoring and Observability

- **Prometheus 3.1.0:** Metrics collection per REQ-INFRA INFRA-009. Apache-2.0 license. Version 3.1.0 is the pinned latest stable release.
- **Grafana 11.5.1:** Metrics visualization per REQ-INFRA INFRA-009. AGPL-3.0 license requires legal review. Version 11.5.1 is the pinned latest stable release.
- **OpenSearch 2.18.0:** Log aggregation and audit log store per REQ-INFRA INFRA-010 for centralized log storage with 30-day retention (SOC 2 readiness per PCD §7). Apache-2.0 license. Version 2.18.0 is the pinned latest stable release. Also serves as the audit log backend for Audit & Compliance (S9).
- **Fluent Bit 3.2.4:** Log collection agent per prior technology specification. Apache-2.0 license. Lightweight alternative to Logstash for containerized environments. Version 3.2.4 is the current latest stable release.
- **Grafana Tempo 3.0.3:** Distributed tracing backend per FLAG-004@r5 decision. AGPL-3.0 license requires legal review. Completes the Grafana observability stack (Prometheus metrics + Grafana dashboards) under one pane. Stores traces in MinIO object storage — no separate datastore required. OpenTelemetry/OTLP-native for standard instrumentation. Version 3.0.3 is the pinned latest stable release (per FLAG-002 decision).

### 3.4 Identity and Access Management

- **Keycloak 26.1.3:** OIDC/OAuth 2.0 identity provider per REQ-INFRA INFRA-007 for Phase 1+ SSO (Google, Apple, enterprise SAML). Apache-2.0 license. MVP uses local bcrypt authentication — Keycloak is provisioned but not active for MVP. Version 26.1.3 is the current latest stable release.

### 3.5 Container and Orchestration Runtime

- **Docker Engine 27.3.1:** Container runtime per REQ-INFRA INFRA-003 for consistent packaging across environments. Apache-2.0. Version 27.3.1 is the pinned latest stable release.
- **Docker Compose 2.32.0:** Development orchestration per REQ-INFRA INFRA-004 for local development with dependency ordering and health checks. Apache-2.0. Version 2.32.0 is the pinned latest stable release.
- **Kubernetes 1.32.0:** Production orchestration per REQ-INFRA INFRA-004 for self-hosted bare-metal deployment. Apache-2.0. Version 1.32.0 is the pinned latest stable release.
- **Calico 3.29.0:** Container Network Interface (CNI) for Kubernetes networking, required for pod communication and NetworkPolicy enforcement (ARCH-INFRA §7.2). Apache‑2.0 license. Widely used, well‑integrated with bare metal Kubernetes. Alternatives: Flannel (simpler but fewer NetworkPolicy features), Cilium (eBPF‑based; considered but Calico chosen for maturity with `kubeadm`). Version 3.29.0 is the latest stable release.

### 3.6 Networking and Ingress

- **Nginx 1.27.4:** Reverse proxy and TLS termination per REQ-INFRA INFRA-008. BSD-2-Clause license. Version 1.27.4 is the pinned latest stable release.
- **cert-manager 1.17.0:** TLS certificate lifecycle per REQ-INFRA INFRA-SEC-TLS. Apache-2.0. Internal root CA mode for self-hosted bare metal per FLAG-002@r2 decision. Version 1.17.0 is the current latest stable release.
- **ingress-nginx 1.12.0:** Kubernetes Ingress controller that runs Nginx as the cluster ingress, providing TLS termination, routing, and rate limiting (ARCH-INFRA §2, §7.2 step 8). Apache‑2.0 license. Selected because it is the official community Ingress controller and integrates seamlessly with cert‑manager and our existing Nginx knowledge. Alternative: Traefik (fewer examples in our target documentation). Version 1.12.0 is the latest stable release.

### 3.7 Build and CI/CD Tooling

- **Go 1.24.0:** Backend programming language per REQ-INFRA INFRA-012. BSD-style Go License. Version 1.24.0 is the pinned version from REQ-INFRA.
- **Node.js 22.12.0 LTS:** Frontend build toolchain per REQ-INFRA INFRA-013. MIT license. Version 22.12.0 is the current LTS release.
- **Docker BuildKit 0.19.0:** Container image build tooling. Apache-2.0. Version 0.19.0 is the current latest stable release.

### 3.8 Secrets Management

- **HashiCorp Vault 1.19.0:** Secrets management per REQ-INFRA INFRA-SEC-SECRETS for database passwords, API keys, and TLS private keys. BUSL-1.1 license requires legal review for production use. Self-hosted container with Kubernetes integration. Version 1.19.0 is the current latest stable release.

### 3.9 External SaaS APIs

- **Anthropic Claude API:** Primary LLM provider per prior technology specification. Proprietary SaaS — requires commercial agreement. No self-hosted alternative.
- **Abacus AI API:** Secondary LLM provider per prior technology specification. Proprietary SaaS — requires commercial agreement. No self-hosted alternative.
- **Stripe API:** Payment processing per prior technology specification. Proprietary SaaS — requires commercial agreement. No self-hosted alternative.
- **Google OAuth 2.0:** SSO provider per prior technology specification. Proprietary SaaS — requires commercial agreement. Phase 1+ feature.
- **Apple Sign-In:** SSO provider per prior technology specification. Proprietary SaaS — requires commercial agreement. Phase 1+ feature.

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| | | |
| | | |

---

## Traceability

```trace
schema: 1
artifact: "ALS-RP2-01004"
version: "3"
last_updated_at: "2026-09-08T21:51:46Z"
items:
  - id: TECH-POSTGRES
    sources: ["INFRA-001"]
  - id: TECH-PGVECTOR
    sources: ["INFRA-001"]
  - id: TECH-PGBOUNCER
    sources: ["ARCH-INFRA-001"]
  - id: TECH-CNPG
    sources: ["ARCH-INFRA-001"]
  - id: TECH-WALG
    sources: ["ARCH-INFRA-001"]
  - id: TECH-VALKEY
    sources: ["INFRA-006"]
  - id: TECH-MINIO
    sources: ["INFRA-005"]
  - id: TECH-KAFKA
    sources: ["INFRA-002"]
  - id: TECH-PROMETHEUS
    sources: ["INFRA-009"]
  - id: TECH-GRAFANA
    sources: ["INFRA-009"]
  - id: TECH-OPENSEARCH
    sources: ["INFRA-010"]
  - id: TECH-FLUENTBIT
    sources: ["INFRA-010"]
  - id: TECH-TEMPO
    sources: ["INFRA-011"]
  - id: TECH-KEYCLOAK
    sources: ["INFRA-007"]
  - id: TECH-DOCKER
    sources: ["INFRA-003"]
  - id: TECH-DOCKER-COMPOSE
    sources: ["INFRA-004"]
  - id: TECH-KUBERNETES
    sources: ["INFRA-004"]
  - id: TECH-CALICO
    sources: ["ARCH-INFRA-003"]
  - id: TECH-NGINX
    sources: ["INFRA-008"]
  - id: TECH-CERT-MANAGER
    sources: ["INFRA-SEC-TLS"]
  - id: TECH-INGRESS-NGINX
    sources: ["ARCH-INFRA-012"]
  - id: TECH-GO
    sources: ["INFRA-012"]
  - id: TECH-NODEJS
    sources: ["INFRA-013"]
  - id: TECH-BUILDKIT
    sources: ["INFRA-003"]
  - id: TECH-VAULT
    sources: ["INFRA-SEC-SECRETS"]
  - id: TECH-ANTHROPIC
    sources: ["INFRA-001"]
  - id: TECH-ABACUS
    sources: ["INFRA-001"]
  - id: TECH-STRIPE
    sources: ["FEAT-007"]
  - id: TECH-GOOGLE-OAUTH
    sources: ["INFRA-007"]
  - id: TECH-APPLE-SIGNIN
    sources: ["INFRA-007"]
```

