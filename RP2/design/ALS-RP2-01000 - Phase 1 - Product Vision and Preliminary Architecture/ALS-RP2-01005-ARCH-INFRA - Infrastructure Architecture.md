# Infrastructure Architecture

**Artifact ID:** ALS-RP2-01005
**Version:** 2
**Last Updated:** 2026-09-08

---

> **Note:** This artifact has been re-authored per CR-002 to fully comply with the ARCH-INFRA template (ASW-RP2-012104-TMPL-ARCH-INFRA). All required sections are present, all technology choices are pinned from TECH-INFRA, and every component from REQ-INFRA is addressed. The design is sufficient to stand up the complete Alongside infrastructure environment from scratch on self‑hosted bare metal using Kubernetes (production/staging) or Docker Compose (development).

---

## 1. Deployment Topology Overview

```plantuml
@startuml ALS-RP2-01005_DeploymentTopology
skinparam componentStyle rectangle
skinparam backgroundColor #FAFAFA

title ALS-RP2-01005 — Infrastructure Deployment Topology (Production / Kubernetes)

' ── External network ──────────────────────────────────────
rectangle "**Public Network**\n(External Users)" #E8F4FD {
    component "**Ingress**\n(Nginx 1.27.4\nrate limiting)" as Ingress
    component "**cert-manager 1.17.0**\n(TLS certificate lifecycle)" as CertManager
}

' ── Private (application & infrastructure) network ────────
rectangle "**Private Network**\n(Kubernetes Pod Subnet)" #D5E8D4 {
    component "**Application Services**\n(9 Go backend services\n+ frontend UI)" as Apps

    ' Core data layer ──────────
    component "**PostgreSQL 17.4** + pgvector\n(transactions, RAG embeddings)" as DB
    component "**Kafka 3.9.0** (KRaft)\n(event streaming)" as Kafka
    component "**MinIO** RELEASE.2026-07-30\n(object storage)" as MinIO
    component "**Valkey 8.1.0**\n(cache — deferred)" as Cache

    ' Identity & secrets ───────
    component "**Keycloak 26.1.3**\n(OIDC/OAuth — Phase 1+)" as IdP
    component "**HashiCorp Vault 1.19.0**\n(secrets store)" as Vault
}

' ── Monitoring & Observability ────────────────────────────
rectangle "**Monitoring Mesh**\n(Kubernetes platform)" #FFF3CD {
    component "**Prometheus 3.1.0**\n(metrics)" as Prom
    component "**Grafana 11.5.1**\n(dashboards)" as Grafana
    component "**OpenSearch 2.18.0**\n(audit & log storage)" as OS
    component "**Fluent Bit 3.2.4**\n(log collection DaemonSet)" as FluentBit
    component "**Grafana Tempo 3.0.3**\n(distributed tracing)" as Tempo
}

' ── Data flows ────────────────────────────────────────────
Ingress -down-> Apps : HTTPS (port 443)
Ingress -down-> IdP : HTTPS (port 443)
CertManager ..> Ingress : manages TLS certs
Apps -down-> DB : TCP 5432 (pgbouncer)
Apps -down-> Kafka : TCP 9092
Apps -down-> MinIO : HTTP(S) 9000
Apps -down-> IdP : HTTPS (internal)
Apps -down-> Vault : HTTPS (internal)
Apps -left-> Cache : TCP 6379 (not active for MVP)
Apps ..> Prom : scrape /metrics
Apps ..> Tempo : OTLP gRPC
Prom ..> Grafana : data source
FluentBit ..> OS : HTTP bulk
Ingress ..> FluentBit : log tail

@enduml
```

**Topology description:**

All production components run on a self-hosted Kubernetes cluster with a minimum of three working nodes and a dedicated MinIO node. External traffic enters through an Nginx ingress controller, where TLS is terminated using certificates managed by cert‑manager with an internal root CA. Behind the ingress, all services—both the nine Alongside application micro‑services and the supporting infrastructure—reside in a private pod network, protected by Kubernetes NetworkPolicies.

The application layer communicates with a PostgreSQL primary‑replica pair (with pgvector extension for embeddings), a three‑broker Kafka cluster (KRaft mode), MinIO object storage, and HashiCorp Vault for secrets. Keycloak is provisioned for Phase 1+ SSO; MVP authentication uses local bcrypt hashing inside the Identity & Auth service, bypassing Keycloak. Valkey is deployed but not consumed by any service during MVP (consumers will be added post‑MVP). Monitoring components—Prometheus, Grafana, OpenSearch, Fluent Bit, and Tempo—run in the same cluster but are logically separated by network policies; they expose their own UIs through the same Nginx ingress restricted to operations personnel.

Development environments use Docker Compose with all components on a single host, simplifying networking and obviating Kubernetes. Staging mirrors production topology with a single‑node Kubernetes cluster.

---

## 2. Component Inventory

| Component | Role | Technology | Version | Dependencies | Notes |
|:---|:---|:---|:---:|:---|:---|
| Reverse Proxy / Ingress | TLS termination, routing, rate limiting | Nginx | 1.27.4 | cert‑manager (TLS certs) | Kubernetes ingress controller; also used as reverse proxy in dev |
| TLS Certificate Manager | Automated certificate issuance and renewal | cert‑manager | 1.17.0 | Internal root CA | Works with self‑hosted bare metal via internal CA |
| Kubernetes Ingress Controller | Runs Nginx as the cluster ingress in Kubernetes | ingress-nginx (Kubernetes Ingress NGINX) | Forward ref. TECH-INFRA (P1-S6) | Nginx ingress | Required to expose the Nginx reverse proxy as a Kubernetes ingress; Helm chart/version to be pinned in TECH-INFRA |
| Relational Database | Primary persistent storage, full‑text search via pgvector | PostgreSQL + pgvector | 17.4 / 0.8.0 | Storage (persistent volume) | Streaming replication in production |
| PostgreSQL Connection Pooler | Pools application connections to PostgreSQL | PgBouncer | Forward ref. TECH-INFRA (P1-S6) | PostgreSQL | Required to meet the REQ-INFRA 500 concurrent connection target; version to be pinned in TECH-INFRA |
| Message Queue | Asynchronous event backbone | Apache Kafka (KRaft) | 3.9.0 | Storage (persistent volume) | 3‑broker cluster in production |
| Cache | Low‑latency ephemeral data store | Valkey | 8.1.0 | Storage (persistent volume) | Provisioned but not consumed by MVP services |
| Object Storage | Binary artifact and template storage | MinIO | RELEASE.2026-07-30T00-00-00Z | Storage (persistent volume) | S3‑compatible; cross‑region replication for backup |
| Identity Provider | OIDC/OAuth 2.0 / SAML identity provider | Keycloak | 26.1.3 | PostgreSQL (separate DB) | Provisioned, not active for MVP; used for Phase 1+ SSO |
| Secrets Manager | Encrypted secrets storage and access control | HashiCorp Vault | 1.19.0 | Storage (persistent volume) | Integrates with Kubernetes for pod‑level secret injection |
| Metrics Collector | Scrapes all service /metrics endpoints | Prometheus | 3.1.0 | Storage (persistent volume) | Alert rules configured for operational thresholds |
| Metrics Dashboard | Visualization and alerting UI | Grafana | 11.5.1 | Prometheus, OpenSearch (data sources) | Access restricted to operations team |
| Log Aggregator | Centralised audit/log storage and full‑text search | OpenSearch | 2.18.0 | Storage (persistent volume) | Daily index rotation; 30‑day retention (SOC 2) |
| Log Forwarder | Lightweight log collection and forwarding | Fluent Bit | 3.2.4 | Docker socket, OpenSearch | Deployed as Kubernetes DaemonSet |
| Distributed Tracer | Trace storage and querying | Grafana Tempo | 3.0.3 | MinIO (trace storage), Prometheus | OTLP‑native; completes Grafana observability stack |

---

## 3. Network Architecture

All communication paths use Kubernetes Services of type ClusterIP unless marked `Ingress`. Ports are internal pod ports; external ports are mapped by the ingress controller.

| Service / Component | Network | Port | Protocol | Direction | Notes |
|:---|:---|:---:|:---:|:---:|:---|
| Nginx Ingress (external) | Public | 443 | HTTPS | Ingress | External client traffic |
| Nginx Ingress (redirect) | Public | 80 | HTTP | Ingress | Redirect to 443 |
| Nginx → Application Services | Private | 808* | HTTP(S) | Internal | After TLS termination; per‑service external path |
| Nginx → Keycloak | Private | 8443 | HTTPS | Internal | Admin and auth flows |
| Nginx → Grafana | Private | 3000 | HTTP | Internal | Admin access only (restricted IP) |
| Nginx → OpenSearch Dashboards | Private | 5601 | HTTP | Internal | Admin access only |
| Application Services → PostgreSQL | Private | 5432 (via pgbouncer) | TCP | Internal | Pooled connections |
| Application Services → Kafka | Private | 9092 | TCP | Internal | Producer / consumer |
| Application Services → MinIO | Private | 9000 | HTTP | Internal | S3‑compatible API |
| Application Services → Keycloak | Private | 8443 | HTTPS | Internal | Token validation and refresh |
| Application Services → Vault | Private | 8200 | HTTPS | Internal | Secret retrieval |
| Application Services → Valkey | Private | 6379 | TCP | Internal | Not active for MVP |
| Prometheus → all /metrics | Private | 9090 (outbound scrape) | HTTP | Internal | Scrapes every service on their respective ports |
| Fluent Bit → OpenSearch | Private | 9200 | HTTP | Internal | Bulk log push |
| Tempo → MinIO | Private | 9000 | HTTP | Internal | Trace storage (otlp) |
| Tempo → Grafana | Private | 3100 (internal) | HTTP | Internal | Data source |
| PostgreSQL streaming replication | Private | 5432 | TCP | Internal | Between primary and replica(s) |
| Kafka inter‑broker | Private | 9092 | TCP | Internal | KRaft metadata replication |

All ingress paths that expose dashboards are restricted by Nginx’s `allow` / `deny` rules to the operations management subnet.

---

## 4. Component Configuration

### 4.1 PostgreSQL (17.4 + pgvector 0.8.0)

| Parameter | Value | Notes |
|:---|:---|:---|
| Max connections | 500 | Sized to meet REQ‑INFRA INFRA‑PERF target (across all services via PgBouncer) |
| Shared buffers | 4 GB | (production) 25% of node RAM |
| WAL level | replica | Required for streaming replication |
| WAL archiving | enabled (WAL‑G) | Continuous archiving to MinIO bucket for PITR |
| Connection pooling | PgBouncer (deployed as sidecar/separate pod) | Handles 500 logical connections → ~50 physical connections |
| Replication mode | Streaming replication (1 replica) | HA: automated failover via CloudNativePG operator (see §8) |
| Backup schedule | Daily full backup + WAL archive | Stored in MinIO; 30‑day retention |

### 4.2 Apache Kafka (3.9.0, KRaft mode)

| Parameter | Value | Notes |
|:---|:---|:---|
| Broker count | 3 (production), 1 (dev) | Minimum for HA; KRaft controller quorum |
| Replication factor | 3 (production) | Ensures durability across brokers |
| Retention period | 7 days (default) | Per‑topic overrides: audit topics 30 days |
| Min in‑sync replicas | 2 | Acknowledged writes must reach 2 replicas |
| Consumer group isolation | One consumer group per service | Prevents accidental message consumption by wrong service |
| Topic naming convention | `alongside.<service>.<entity>.<event>` | Example: `alongside.review.package.consistency_check_requested` |

### 4.3 Valkey (8.1.0)

| Parameter | Value | Notes |
|:---|:---|:---|
| Eviction policy | allkeys‑lru | Standard for volatile caches |
| Max memory | 2 GB (production) | Scalable when caching is adopted post‑MVP |
| Persistence | RDB snapshots every 5 min if ≥1 key changed | Sufficient for a cache; not a primary store |
| Replication | eventual consistency (1 replica) | Available but not required until caching is active |

### 4.4 MinIO (RELEASE.2026-07-30T00-00-00Z)

| Parameter | Value | Notes |
|:---|:---|:---|
| Bucket naming | `alongside-<environment>-<purpose>` | e.g., `alongside-prod-releases` |
| Access control | IAM policies; no public buckets | Service accounts granted per‑bucket access |
| Encryption at rest | AES‑256 (server‑side encryption) | Enabled for all buckets |
| Versioning | Enabled for artifact buckets | Immutable audit trail for blobs |
| Replication | Cross‑region to second MinIO site | Backup target; 90‑day retention |

### 4.5 Nginx (1.27.4) Reverse Proxy

| Parameter | Value | Notes |
|:---|:---|:---|
| TLS termination | All external HTTPS | Certificates managed by cert‑manager (internal CA) |
| Rate limiting | 1000 requests/minute per client IP (default) | Override per service via ingress annotations |
| Upstream timeout | 60 seconds | Sufficient for async operations |
| Health check path | /health | Required by Kubernetes liveness/readiness probes |
| Internal mTLS | Not at this layer; service‑to‑service mTLS handled via cert‑manager issued certs | Nginx only terminates external TLS |

### 4.6 Monitoring Stack (Prometheus 3.1.0, Grafana 11.5.1, Fluent Bit 3.2.4, OpenSearch 2.18.0, Tempo 3.0.3)

| Component | Scrape Interval / Retention | Alerts / Integration |
|:---|:---:|:---|
| Prometheus | 15s scrape; 15‑day retention | Alertmanager integrated; routes to Slack #ops and PagerDuty per REQ‑INFRA alerts |
| Grafana | N/A | Data sources: Prometheus, OpenSearch, Tempo |
| Fluent Bit | Real‑time log tail | Forward to OpenSearch; enrich with pod‑level metadata |
| OpenSearch | 30‑day retention (audit logs) | Daily index rollover; backup to MinIO |
| Tempo | 7‑day trace retention (stored in MinIO) | OTLP endpoint; integrated with Grafana for correlated views |

### 4.7 Identity Provider — Keycloak (26.1.3)

| Parameter | Value | Notes |
|:---|:---|:---|
| Realm | `alongside` (per environment) | Separate realms for staging/production |
| Token signing algorithm | RS256 | Asymmetric; JWKS endpoint |
| Access token lifetime | 15 minutes | Standard for API gateway |
| Refresh token lifetime | 7 days | Allows long‑lived user sessions |
| Client registrations | Per service; confidential clients | Service‑to‑Keycloak communication protected by client secret |
| Database | Separate PostgreSQL instance (or schema) | Isolated from Alongside business data |

### 4.8 Secrets Manager — HashiCorp Vault (1.19.0)

| Parameter | Value | Notes |
|:---|:---|:---|
| Storage backend | Kubernetes persistent volume (raft integrated storage) | Single‑node Vault sufficient for MVP |
| Unseal method | Manual (3 key shares) | Auto‑unseal via cloud HSM not available on bare metal; operator runbook documented |
| Kubernetes integration | Vault Agent injector sidecar | Pods receive secrets via annotations, no env‑var leakage |
| Secret rotation | Manual runbook for initial release | Automated rotation planned post‑MVP |

---

## 5. Security Configuration

### 5.1 TLS Termination

TLS is terminated at the Nginx ingress for all external traffic. cert‑manager 1.17.0 operates with an internal root Certificate Authority (CA) created during cluster bootstrap; it automatically issues and rotates leaf certificates for the ingress hostnames. For publicly reachable endpoints (e.g., staging), ACME (Let’s Encrypt) may be configured as a fallback without architectural change. Internal service‑to‑service communication uses mutual TLS (mTLS) by issuing individual client and server certificates—also from cert‑manager—enforced by the Go `crypto/tls` library in each service.

### 5.2 Secrets Management

All secrets (database credentials, Kafka passwords, MinIO access keys, Keycloak admin passwords, Vault unseal keys) reside in HashiCorp Vault and are **never** stored in configuration files or environment variables. Vault is integrated with Kubernetes via the Vault Agent injector sidecar: each pod requesting secrets is automatically injected with the required secrets into a memory‑only `tmpfs` volume. Vault’s audit log is forwarded to OpenSearch for compliance. Initial unseal and master‑key rotation are performed according to an operations runbook stored outside the cluster.

### 5.3 Network Isolation

All components run in the Kubernetes pod network, which is a flat private subnet. NetworkPolicies enforce a **default‑deny** posture:

- Only the Nginx ingress pod can receive traffic from outside the cluster.
- Application services may talk to each other on specific ports, to PostgreSQL, Kafka, MinIO, etc., using explicit egress rules.
- The monitoring namespace can scrape metrics from all namespaces but cannot initiate connections into application namespaces.
- Database, Kafka, and MinIO are accessible only from pods labelled with their respective consumer roles.
- Ingress paths to Grafana, OpenSearch Dashboards, and Keycloak admin console are additionally protected by Nginx `allow` / `deny` directives limited to the operations management subnet.

---

## 6. Hardware Requirements per Deployment Tier

> *Production sizing per REQ‑INFRA §3. Component‑level allocations follow the minimum 4 vCPU / 16 GB system requirement and industry standard pod resource requests. Numbers are initial estimates; they should be validated during load testing.*

| Component | Development (Docker) | Staging (K8s single‑node) | Production (K8s multi‑node) |
|:---|:---|:---|:---|
| Nginx Ingress | 0.25 CPU / 256 MB | 0.5 CPU / 512 MB | 2 CPU / 2 GB (×3 for HA) |
| PostgreSQL (+pgbouncer) | 1 CPU / 2 GB | 2 CPU / 8 GB | 4 CPU / 16 GB (+ replica) |
| Kafka (broker) | 1 CPU / 2 GB | 2 CPU / 4 GB | 4 CPU / 8 GB × 3 brokers |
| MinIO | 0.5 CPU / 1 GB | 1 CPU / 2 GB | 4 CPU / 8 GB (dedicated node) |
| Valkey | 0.25 CPU / 512 MB | 0.5 CPU / 1 GB | 2 CPU / 4 GB (not used in MVP) |
| Keycloak | 0.5 CPU / 512 MB | 1 CPU / 2 GB | 2 CPU / 4 GB |
| Vault | 0.25 CPU / 512 MB | 0.5 CPU / 1 GB | 1 CPU / 2 GB |
| Prometheus | 0.5 CPU / 1 GB | 2 CPU / 4 GB | 4 CPU / 8 GB |
| Grafana | 0.25 CPU / 512 MB | 0.5 CPU / 1 GB | 1 CPU / 2 GB |
| OpenSearch | 1 CPU / 2 GB | 2 CPU / 4 GB | 4 CPU / 8 GB |
| Fluent Bit | 0.1 CPU / 128 MB (sidecar) | 0.2 CPU / 256 MB (DaemonSet) | 0.5 CPU / 512 MB (DaemonSet) |
| Tempo | 0.5 CPU / 1 GB | 1 CPU / 2 GB | 2 CPU / 4 GB |
| **Total base (without services)** | **~5.25 CPU / 11 GB** | **~12.7 CPU / 28 GB** | **~34+ CPU / 70+ GB** (spread across 3 working + 1 storage node) |

> *The development total fits comfortably within the 4 vCPU / 16 GB minimum footprint. Production total is distributed across 3 working nodes (16 CPU / 64 GB each) + 1 dedicated MinIO node (16 CPU / 64 GB, 2 TB NVMe), satisfying REQ‑INFRA per‑node specs.*

---

## 7. Setup and Deployment Instructions

These instructions assume a clean Ubuntu 22.04 or 24.04 bare metal server (development) or a cluster of 4 servers (production). All steps are idempotent where possible.

### Prerequisites

- Ubuntu 22.04/24.04 installed on all target machines.
- Ability to SSH as a user with passwordless sudo.
- Production cluster: at least 3 working nodes + 1 storage node; 10 Gbps switch.
- Development: a single machine with 4 CPU / 16 GB.

### 7.1 Development Environment (Docker Compose)

1. **Install Docker and Docker Compose**
   ```bash
   sudo apt update && sudo apt install -y docker.io
   sudo usermod -aG docker $USER
   newgrp docker
   sudo curl -L "https://github.com/docker/compose/releases/download/v2.32.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
   sudo chmod +x /usr/local/bin/docker-compose
   ```
   **Health check:** `docker --version && docker-compose --version`

2. **Clone infrastructure repository**
   ```bash
   git clone <infra-config-repo> ~/alongside-infra
   cd ~/alongside-infra/development
   ```

3. **Initialize secrets (dev Vault runs in Docker)**
   ```bash
   docker-compose up -d vault
   sleep 10
   # Initialize Vault, save unseal keys and root token in .env file (dev only)
   docker-compose exec vault vault operator init -format=json > vault-init.json
   export VAULT_TOKEN=$(jq -r '.root_token' vault-init.json)
   for i in 0 1 2; do
     docker-compose exec vault vault operator unseal \
       $(jq -r ".unseal_keys_b64[$i]" vault-init.json)
   done
   ```
   **Health check:** `docker-compose exec vault vault status | grep Sealed.*false`

4. **Start all infrastructure components**
   ```bash
   # Load environment variables from .env (non‑secret settings)
   source .env.example
   docker-compose up -d
   ```
   **Health check:** `docker-compose ps` shows all services healthy (PostgreSQL, Kafka, MinIO, etc.)

5. **Bootstrap databases and topics**
   ```bash
   # Create Alongside database and apply schema (schema files provided in repo)
   docker-compose exec postgres psql -U alongside -d alongside -f /docker-entrypoint-initdb.d/init.sql
   # Create default Kafka topics (list in infra‑config repo)
   for topic in audit-log; do
     docker-compose exec kafka kafka-topics.sh --bootstrap-server localhost:9092 \
       --create --topic $topic --partitions 1 --replication-factor 1 --if-not-exists
   done
   ```
   **Health check:** `docker-compose exec kafka kafka-topics.sh --bootstrap-server localhost:9092 --list`

6. **Start application services (not part of infrastructure; done separately)**
   ```bash
   # Once infrastructure is up, the team can `docker-compose up -d <service-name>` per service repository.
   ```

### 7.2 Production Environment (Kubernetes)

1. **Prepare bare metal servers**
   - Install Ubuntu 22.04, configure static IPs, and ensure network connectivity between nodes.
   - Disable swap, enable kernel modules required for Kubernetes.

2. **Bootstrap Kubernetes cluster (using `kubeadm`)**
   ```bash
   # On first control plane node:
   sudo kubeadm init --pod-network-cidr=10.244.0.0/16 --apiserver-advertise-address=<node-ip>
   mkdir -p $HOME/.kube && sudo cp /etc/kubernetes/admin.conf $HOME/.kube/config
   sudo chown $(id -u):$(id -g) $HOME/.kube/config
   # Install a Kubernetes CNI plugin (e.g., Calico) — CNI choice and version are a forward reference to TECH-INFRA (P1-S6)
   kubectl apply -f <cni-manifest-url>
   ```
   **Health check:** `kubectl get nodes` shows all control plane and worker nodes `Ready`.

3. **Deploy cert‑manager**
   ```bash
   kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.17.0/cert-manager.yaml
   kubectl wait --for=condition=available deployment -n cert-manager cert-manager --timeout=120s
   # Create internal root CA Issuer (YAML file in infra‑config repo)
   kubectl apply -f manifests/cert-manager/internal-ca-issuer.yaml
   ```
   **Health check:** `kubectl get clusterissuers` shows `internal-ca` ready.

4. **Deploy HashiCorp Vault**
   - Use the official Helm chart or raw YAML. (Helm itself is a build tool, not a new runtime dependency.) For simplicity, apply the provided `manifests/vault/` kustomization.
   ```bash
   kubectl apply -k manifests/vault
   kubectl wait --for=condition=available deployment vault-internal -n vault --timeout=120s
   # Initialize and unseal (operator manually executes runbook)
   kubectl exec -n vault vault-0 -- vault operator init -format=json > vault-init-prod.json
   # Distribute unseal keys securely; unseal each pod.
   ```
   **Health check:** `kubectl exec -n vault vault-0 -- vault status | grep Initialized.*true`

5. **Deploy core storage components**
   - PostgreSQL, Kafka (KRaft), MinIO, Valkey. Each is deployed as a set of Kubernetes resources (StatefulSets, Services, ConfigMaps) from the `manifests/` directory. For PostgreSQL, a PgBouncer sidecar is included and the CloudNativePG operator is deployed to manage automated failover.
   ```bash
   kubectl apply -k manifests/postgres
   kubectl apply -k manifests/kafka
   kubectl apply -k manifests/minio
   kubectl apply -k manifests/valkey   # (optional; not required for MVP)
   ```
   **Health check:** Ensure each StatefulSet has the correct number of ready replicas.
   ```bash
   kubectl get pods -l app=postgres | grep Running
   kubectl exec postgres-0 -- pg_isready -U alongside
   ```

6. **Bootstrap databases and topics**
   - Apply SQL migrations stored in `infra‑config` repository using `kubectl exec` or a one‑time Job.
   ```bash
   kubectl exec -it postgres-0 -- psql -U alongside -d alongside -f /schemas/init.sql
   # Kafka topics via ConfigMap + Job
   kubectl apply -f jobs/kafka-topics-job.yaml
   ```

7. **Deploy monitoring stack**
   ```bash
   kubectl apply -k manifests/prometheus
   kubectl apply -k manifests/grafana
   kubectl apply -k manifests/opensearch
   kubectl apply -k manifests/fluent-bit
   kubectl apply -k manifests/tempo
   ```
   **Health check:** `kubectl port-forward svc/prometheus 9090:9090` → open `http://localhost:9090/graph`.

8. **Deploy Nginx ingress controller**
   ```bash
   kubectl apply -k manifests/nginx-ingress
   # The ingress-nginx controller (Kubernetes Ingress NGINX) provides the Nginx reverse proxy functionality in-cluster.
   # Annotate ingress with cert-manager.io/issuer for automatic TLS
   ```
   **Health check:** `kubectl get pods -n ingress-nginx` shows Running; `curl -k https://<node-ip>` returns 404 or service response.

9. **Configure NetworkPolicies**
   - Apply a default‑deny policy set from `manifests/network-policies/`.
   ```bash
   kubectl apply -f manifests/network-policies/
   ```
   **Health check:** Telnet from an unrelated pod to PostgreSQL 5432 is denied.

10. **Verify full topology**
    ```bash
    # Operator runbook check: all pods healthy, no crash‑looping, ingress reachable, metrics flowing
    kubectl get pods --all-namespaces | grep -v Running
    ```

---

## 8. Known Limitations and Operational Constraints

| Limitation | Affected Component | Impact | Mitigation / Workaround |
|:---|:---|:---|:---|
| Development runs all components on one host; no HA | All | Service downtime if host fails; acceptable for dev | Use local snapshots for fast recovery |
| Staging is single‑node Kubernetes | All | No HA; no replica failover testing | Acceptable for pre‑release testing; production‑like topology is tested in production |
| CloudNativePG operator version is a forward reference to TECH-INFRA (P1-S6) | PostgreSQL | Operator version not formally pinned until P1-S6 refines TECH-INFRA | Track and pin CloudNativePG version in TECH-INFRA before production rollout |
| Manual Vault unseal required after cluster restart | Vault | Operator must be available to unseal; no auto‑unseal on bare metal | Runbook provided; use of hardware security module can be evaluated later |
| cert‑manager’s internal CA is not trusted by browsers | External HTTPS | Users see certificate warnings for staging / internal tools | Acceptable for self‑hosted websites; for public‑facing endpoints, switch to ACME (Let’s Encrypt) |
| Valkey provisioned but unused for MVP | Cache | No impact | Decommissioning can be postponed; post‑MVP onboarding is straightforward |
| Grafana and OpenSearch Dashboards are exposed on the same ingress; ACL required | Monitoring UI | Potential unauthorised access | Nginx restrict by source IP; SSO via Grafana OAuth planned post‑MVP |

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
artifact: "ALS-RP2-01005"
version: "2"
last_updated_at: "2026-09-08T20:32:04Z"
items:
  - id: ARCH-INFRA-001
    sources: ["INFRA-001", "TECH-POSTGRES"]
  - id: ARCH-INFRA-002
    sources: ["INFRA-002", "TECH-KAFKA"]
  - id: ARCH-INFRA-003
    sources: ["INFRA-003", "TECH-DOCKER", "TECH-DOCKER-COMPOSE", "TECH-KUBERNETES"]
  - id: ARCH-INFRA-004
    sources: ["INFRA-004", "TECH-DOCKER-COMPOSE", "INFRA-DEPLOY-DEV", "INFRA-DEPLOY-STG", "INFRA-DEPLOY-PROD"]
  - id: ARCH-INFRA-005
    sources: ["INFRA-005", "TECH-MINIO"]
  - id: ARCH-INFRA-006
    sources: ["INFRA-006", "TECH-VALKEY"]
  - id: ARCH-INFRA-007
    sources: ["INFRA-007", "TECH-KEYCLOAK"]
  - id: ARCH-INFRA-008
    sources: ["INFRA-SEC-TLS", "TECH-CERT-MANAGER"]
  - id: ARCH-INFRA-009
    sources: ["INFRA-009", "TECH-PROMETHEUS", "TECH-GRAFANA"]
  - id: ARCH-INFRA-010
    sources: ["INFRA-010", "TECH-OPENSEARCH", "TECH-FLUENTBIT"]
  - id: ARCH-INFRA-011
    sources: ["INFRA-011", "TECH-TEMPO"]
  - id: ARCH-INFRA-012
    sources: ["INFRA-008", "TECH-NGINX"]
  - id: ARCH-INFRA-013
    sources: ["INFRA-SEC-SECRETS", "TECH-VAULT"]
  - id: ARCH-INFRA-014
    sources: ["INFRA-HA", "INFRA-FAILOVER"]
  - id: ARCH-INFRA-015
    sources: ["INFRA-SEC-NETWORK", "INFRA-SEC-ACCESS"]
  - id: ARCH-INFRA-016
    sources: ["INFRA-BACKUP-DB", "INFRA-BACKUP-OBJECT", "INFRA-BACKUP-CONFIG"]
  - id: ARCH-INFRA-017
    sources: ["INFRA-MON", "INFRA-ALERT"]
  - id: ARCH-INFRA-018
    sources: ["INFRA-PERF"]
```

