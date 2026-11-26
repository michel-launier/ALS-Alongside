# Infrastructure Requirements

**Artifact ID:** ALS-RP2-01003
**Version:** 2
**Last Updated:** 2026-08-17

---

---

## 1. Infrastructure Technology Choices

| Component | Chosen Technology | Version | Rationale |
|:---|:---|:---:|:---|
| Relational Database | PostgreSQL with pgvector extension | 17.4 | Persistent storage for all artifacts, team/role data, user accounts, and audit logs. pgvector supports AI embedding workloads required by the AI Teammate Workforce (FEAT-001). PostgreSQL License (permissive). |
| Event / Message Bus | Apache Kafka | 3.9.0 | Asynchronous event backbone for Release Package workflow orchestration, consistency review triggers, and eventual consistency across services (FEAT-002, FEAT-004). Apache License 2.0. |
| Container Runtime | Docker | 27.3.1 | Standard containerization for all application services, enabling consistent packaging across development, staging, and production. Apache License 2.0. |
| Container Orchestration | Docker Compose (development)   Kubernetes (staging/production) | 2.32.0   1.32.0 | Simplified local development with Docker Compose; Kubernetes for scalable, production-grade orchestration with self-healing and rolling updates. Both under Apache License 2.0. |
| Object Storage | MinIO (self-hosted, S3-compatible) | RELEASE.2026-07-30T00-00-00Z | Storage for artifact version blobs, templates, and other binary content referenced by the Release Package Workflow Engine (FEAT-002). AGPLv3 license. |
| Cache | Valkey | 8.1.0 | Designated in-memory cache for Alongside when caching becomes necessary. Not provisioned by default for the MVP, but the technology choice is fixed to avoid later rework. BSD 3-Clause license. |
| Identity Provider | Local authentication (bcrypt hashing) — MVP   External OAuth 2.0 SSO (planned Phase 1+) | N/A (custom) | Per PCD §7: MVP uses local accounts with bcrypt; enterprise SSO (Azure AD, Okta) deferred to Phase 1+. No third‑party IdP required initially. |
| Reverse Proxy / Ingress | Nginx | 1.27.4 | TLS termination, routing, and load balancing for external and internal services. 2‑clause BSD license. |
| Monitoring / Metrics | Prometheus + Grafana | 3.1.0   11.5.1 | Infrastructure and application metrics collection and visualization. Prometheus: Apache 2.0; Grafana: AGPLv3. |
| Log Aggregation | OpenSearch | 2.18.0 | Centralized log storage and search for audit, debugging, and compliance (PCD §7, SOC 2 readiness). Apache License 2.0. |
| Distributed Tracing | Grafana Tempo | 2.7.0 | Distributed tracing storage and querying for workflow debugging and observability of asynchronous Release Package execution. OpenSearch remains the log aggregation backend; Tempo is the tracing backend. AGPLv3. |
| Backend Application Runtime | Go | 1.24.0 | Backend services written in Go for performance and concurrency. Go license (BSD‑style). |
| Frontend Application Framework | JavaScript / TypeScript (React or similar) | 19.0.0 | Frontend SPA for user interaction with the platform (FEAT‑002 visual blueprint, approval queue, etc.). MIT licensed ecosystem. |

---

## 2. Deployment Target

| Environment | Deployment Model | Rationale |
|:---|:---|:---|
| Development | Docker Compose on developer workstation | Rapid iteration, low overhead. All services run locally. |
| Staging | Lightweight Kubernetes (single-node) on a shared VM | Mirrors production Kubernetes topology at minimal cost; satisfies the 4 vCPU / 16 GB minimum footprint. |
| Production | Kubernetes on self-hosted bare metal | Scalable, self‑healing orchestration for a multi‑tenant SaaS platform. Self-hosted bare metal is the confirmed production hosting model. |

**Confirmed deployment target:** Kubernetes on self-hosted bare metal, self-managed.

---

## 3. Hardware and Hosting Requirements

> *Minimum system requirement across all deployment tiers: the complete Alongside system shall run on a minimum of 4 vCPUs and 16 GB RAM. Production capacity below is sized using industry-standard SaaS node profiles.*

### 3.1 Development Environment

| Resource | Minimum Requirement |
|:---|:---|
| CPU | 4 cores |
| RAM | 16 GB |
| Storage | 50 GB SSD |
| Network | Local loopback; no external access required |

### 3.2 Staging Environment

| Resource | Requirement |
|:---|:---|
| CPU | 4 vCPUs |
| RAM | 16 GB |
| Storage | 200 GB SSD |
| Network | Private network; HTTPS ingress on port 443 |

### 3.3 Production Environment

| Resource | Working Nodes (Application & Services) | Artifact Storage (MinIO) |
|:---|:---|:---|
| Node Count | Minimum 3 | 1 (expandable for high availability) |
| CPU | 16 vCPUs per node | 16 vCPUs |
| RAM | 64 GB per node | 64 GB |
| Storage | 500 GB NVMe per node | 2 TB NVMe |
| Network | Private network; load‑balanced HTTPS ingress; 10 Gbps node interconnect | Same private network; dedicated internal network for object storage traffic |

---

## 4. Operational Requirements

### 4.1 High Availability

All stateful components (database, event bus, object storage) must support active‑passive or active‑active replication to eliminate single points of failure for production data paths. Stateless services must be horizontally scalable. The specific HA configuration (e.g., PostgreSQL streaming replication, Kafka multi‑broker cluster) will be designed in ARCH-INFRA.

### 4.2 Failover Strategy

Database failover via automated replica promotion. Event bus partition reassignment on broker failure. Object storage replication across nodes. Maximum tolerated failover time for automated stateful failover: less than 5 minutes. Self‑healing through Kubernetes restarts for stateless containers.

### 4.3 Backup

| Component | Backup Frequency | Retention Period | Restore Target Time |
|:---|:---|:---|:---|
| Database | Daily full + continuous WAL archiving | 30 days (per PCD §7) | < 1 hour |
| Object Storage | Cross‑region replication to at least one geographically distributed location | 90 days | < 4 hours |
| Configuration / Secrets | GitOps‑managed; version‑controlled with encrypted backups | Indefinite in git | < 30 minutes |

### 4.4 Monitoring

- CPU, memory, disk utilization per node
- Database connection pool saturation and query latency
- Event bus consumer lag per topic
- Cache hit rate and eviction rate (when cache is deployed)
- Container health and restart counts
- Object storage I/O and free space

### 4.5 Alerting

| Alert Condition | Severity | Notification Channel | Owner |
|:---|:---:|:---|:---|
| Disk usage > 85% | High | PagerDuty + Slack #ops | Infrastructure Team |
| Database failover triggered | Critical | PagerDuty | On‑call engineer |
| Consumer lag > 10,000 messages | Medium | Slack #ops | Infrastructure Team |
| API error rate > 5% over 5 minutes | High | PagerDuty + Slack #ops | Application Team |

---

## 5. Security Requirements

### 5.1 TLS

All external HTTPS ingress must use TLS 1.2 or higher (PCD §7 specifies TLS 1.3). Inter‑service communication should use mutual TLS (mTLS) in production to protect east‑west traffic. Certificates are managed via cert-manager with an internal root CA for self-hosted bare-metal deployments; ACME (Let's Encrypt) remains an option for publicly reachable endpoints.

### 5.2 Secrets Management

All secrets (database passwords, API keys, TLS private keys) must be stored in a dedicated secrets manager such as HashiCorp Vault, Kubernetes Secrets with SOPS encryption, or an equivalent. No secrets in environment variables or unencrypted configuration files in version control (per PCD §7 data protection requirements).

### 5.3 Network Isolation

Services must operate in a private network namespace. Only the reverse proxy exposes public endpoints. Database, event bus, cache, and object storage must not be reachable from outside the private network. Kubernetes NetworkPolicies must enforce default‑deny with explicit allow‑rules.

### 5.4 Access Control

All infrastructure components must use role‑based access control with least‑privilege principles. SSH access to nodes restricted to infrastructure team via a bastion host. Application audit logs (basic audit trail) must be retained for a minimum of 30 days to support SOC 2 readiness (PCD §7). Full exportable compliance logs deferred to Phase 2 (PCD §8). Access to audit logs must be restricted to authorized personnel.

---

## 6. Performance and Scalability Targets

| Metric | Target | Notes |
|:---|:---|:---|
| Maximum concurrent database connections | 500 | Industry-standard target for the MVP service profile, across all services combined |
| Event bus throughput | 10,000 messages/second | Industry-standard peak steady-state for self-hosted Kafka |
| Object storage I/O | 1 GB/s read throughput | Industry-standard target for production artifact storage |
| Node horizontal scale limit | 10 nodes | Maximum before architecture review |
| Cold-start time (container) | < 30 seconds | From zero to accepting traffic |

> *These performance and scalability targets are industry-standard starting points and will be validated during operational readiness and load testing. The complete system shall run on a minimum footprint of 4 vCPUs / 16 GB RAM (see Section 3).*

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
artifact: "ALS-RP2-01003"
version: "2"
last_updated_at: "2026-08-17T03:32:56Z"
items:
  - id: INFRA-001
    sources: ["FEAT-001", "PCD §7"]
  - id: INFRA-002
    sources: ["FEAT-002", "FEAT-004", "PCD §7"]
  - id: INFRA-003
    sources: ["PCD §7"]
  - id: INFRA-004
    sources: ["PCD §7"]
  - id: INFRA-005
    sources: ["FEAT-002", "PCD §7"]
  - id: INFRA-006
    sources: ["PCD §7"]
  - id: INFRA-007
    sources: ["PCD §7"]
  - id: INFRA-008
    sources: ["FEAT-002", "PCD §7"]
  - id: INFRA-009
    sources: ["PCD §7"]
  - id: INFRA-010
    sources: ["PCD §7"]
  - id: INFRA-011
    sources: ["PCD §7"]
  - id: INFRA-012
    sources: ["FEAT-001", "PCD §7"]
  - id: INFRA-013
    sources: ["PCD §7"]
  - id: INFRA-DEPLOY-DEV
    sources: ["PCD §7"]
  - id: INFRA-DEPLOY-STG
    sources: ["PCD §7"]
  - id: INFRA-DEPLOY-PROD
    sources: ["PCD §7"]
  - id: INFRA-HW-DEV
    sources: ["PCD §7"]
  - id: INFRA-HW-STG
    sources: ["PCD §7"]
  - id: INFRA-HW-PROD-WORKING
    sources: ["PCD §7"]
  - id: INFRA-HW-PROD-MINIO
    sources: ["PCD §7"]
  - id: INFRA-HA
    sources: ["PCD §7"]
  - id: INFRA-FAILOVER
    sources: ["PCD §7"]
  - id: INFRA-BACKUP-DB
    sources: ["PCD §7"]
  - id: INFRA-BACKUP-OBJECT
    sources: ["PCD §7"]
  - id: INFRA-BACKUP-CONFIG
    sources: ["PCD §7"]
  - id: INFRA-MON
    sources: ["PCD §7"]
  - id: INFRA-ALERT
    sources: ["PCD §7"]
  - id: INFRA-SEC-TLS
    sources: ["PCD §7"]
  - id: INFRA-SEC-SECRETS
    sources: ["PCD §7"]
  - id: INFRA-SEC-NETWORK
    sources: ["PCD §7"]
  - id: INFRA-SEC-ACCESS
    sources: ["PCD §7"]
  - id: INFRA-PERF
    sources: ["PCD §7"]
```

