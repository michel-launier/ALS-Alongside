# Alongside Infrastructure Environment Comparison

**Document ID:** ALS-RP2-01012-INFRA  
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
| ALS-RP2-01003-REQ-INFRA | 1 | Infrastructure Requirements |
| ALS-RP2-01004-TECH-INFRA | 1 | Third-Party Technology Specifications |
| ALS-RP2-01011-INFRA | 1 | Alongside Third-Party Technologies Kubernetes |

**References:**
- ALS-RP1-00004-SWAD — Alongside Service Architecture
- ALS-RP2-01003-REQ-INFRA — Infrastructure Requirements
- ALS-RP2-01004-TECH-INFRA — Third-Party Technology Specifications
- ALS-RP2-01011-INFRA — Alongside Third-Party Technologies Kubernetes

---

## Table of Contents

1. [Purpose & Target Use Cases](#1-purpose--target-use-cases)
2. [Technology Count Overview](#2-technology-count-overview)
3. [Shared Technologies](#3-shared-technologies)
4. [Environment-Specific Technologies](#4-environment-specific-technologies)
5. [Category-by-Category Comparison](#5-category-by-category-comparison)
6. [Operational Characteristics](#6-operational-characteristics)
7. [Decision Guide](#7-decision-guide)
8. [Migration Path](#8-migration-path)

---

## 1. Purpose & Target Use Cases

Alongside supports two distinct deployment environments. Both are cloud-agnostic and can run on-premise or on any cloud provider. They are differentiated by their operational complexity, scalability characteristics, and target deployment scenarios.

| | Docker Compose | Kubernetes |
|---|---|---|
| **Primary purpose** | Development, evaluation, on-premise single-server | Production, multi-node, enterprise deployments |
| **Deployment targets** | Local workstation, single Linux server (bare metal or VM) | Multi-node cluster (on-premise or cloud-managed) |
| **Typical users** | Developers, small teams, proof-of-concept evaluators | DevOps / Platform teams, production operators |
| **Cloud providers** | Any VM with Docker (EC2, Hetzner, GCP Compute, etc.) | AWS EKS, GCP GKE, Azure AKS, or K3s on bare metal |
| **On-premise** | Single Ubuntu server (8-core, 32GB RAM minimum) | 3-node cluster minimum (K3s or vanilla K8s) |
| **High availability** | No (single point of failure) | Yes (multi-replica pods, node failover) |
| **Horizontal scaling** | No (manual container duplication) | Yes (HPA + KEDA event-driven autoscaling) |
| **Setup complexity** | Low — single `docker-compose up` command | High — Helm charts, operators, cluster provisioning |
| **Operational overhead** | Low | High |
| **Time to first deployment** | Minutes | Hours to days |

---

## 2. Technology Count Overview

| Category | Docker Compose | Kubernetes | Delta |
|---|:---:|:---:|:---:|
| Container Runtime & Orchestration | 2 | 3 | +1 |
| Data Storage | 4 | 4 | — |
| Event Streaming | 2 | 1 | −1 |
| Identity & Auth | 1 | 1 | — |
| Search & Audit | 2 | 2 | — |
| Observability | 3 | 6 | +3 |
| Networking & Ingress | 1 | 2 | +1 |
| Security | 0 | 4 | +4 |
| Storage & Backup | 0 | 2 | +2 |
| Scaling & Reliability | 0 | 3 | +3 |
| Backend Runtime | 1 | 2 | +1 |
| Frontend Runtime | 2 | 2 | — |
| External SaaS APIs | 5 | 5 | — |
| **Total** | **23** | **37** | **+14** |

The 14 additional technologies in Kubernetes address concerns that Docker Compose leaves to the operator: secrets management, runtime security, distributed tracing, automated TLS, pod-level network isolation, event-driven autoscaling, cluster backup, and distributed block storage.

---

## 3. Shared Technologies

The following 18 technologies are common to both environments. They form the stable core of the Alongside platform regardless of deployment model.

| Category | Technology | Version |
|---|---|---|
| **Data Storage** | PostgreSQL | 16 |
| **Data Storage** | pgvector | 0.7+ |
| **Data Storage** | Valkey | 7.2 |
| **Data Storage** | MinIO | RELEASE.2024+ |
| **Event Streaming** | Apache Kafka | 3.7 |
| **Identity & Auth** | Keycloak | 24 |
| **Search & Audit** | OpenSearch | 2.11 |
| **Search & Audit** | OpenSearch Dashboards | 2.11 |
| **Observability** | Prometheus | latest stable |
| **Observability** | Grafana | latest stable |
| **Observability** | Fluent Bit | latest stable |
| **Networking** | nginx | latest stable |
| **Backend Runtime** | Go | 1.22 |
| **Frontend Runtime** | Node.js | 20 LTS |
| **External SaaS** | Anthropic Claude API | — |
| **External SaaS** | Abacus AI | — |
| **External SaaS** | Stripe | — |
| **External SaaS** | Google OAuth 2.0 / Apple Sign-In | — |

---

## 4. Environment-Specific Technologies

### 4.1 Docker Compose Only

| Technology | Purpose | Why Not in Kubernetes |
|---|---|---|
| **Docker Engine** | Container runtime | Replaced by Kubernetes container runtime (containerd) |
| **Docker Compose** | Multi-container orchestration | Replaced by Kubernetes itself |
| **Apache ZooKeeper** | Kafka broker coordination | Kubernetes uses Kafka KRaft mode (ZooKeeper-free) via Strimzi |

### 4.2 Kubernetes Only

| Category | Technology | Purpose |
|---|---|---|
| **Orchestration** | Helm | Package manager for Kubernetes; templated chart deployments |
| **Orchestration** | ArgoCD | GitOps continuous delivery; Git-to-cluster declarative reconciliation |
| **Event Streaming** | Strimzi Operator | Manages Kafka lifecycle in Kubernetes (KRaft mode, no ZooKeeper) |
| **Observability** | kube-prometheus-stack | Prometheus Operator bundle with cluster-level metrics |
| **Observability** | OpenTelemetry Collector | Distributed tracing pipeline across all 9 services |
| **Observability** | Jaeger | Distributed tracing backend and UI |
| **Networking** | cert-manager | Automated TLS certificate lifecycle (Let's Encrypt / corporate CA) |
| **Security** | HashiCorp Vault | Secrets management; dynamic credentials; encryption-as-a-service |
| **Security** | Falco | Runtime security monitoring; anomalous container behaviour detection |
| **Security** | Kubernetes Network Policies | Pod-level zero-trust network isolation |
| **Security** | Calico / Cilium | CNI plugin enabling Network Policies and eBPF observability |
| **Storage** | Longhorn | Distributed block storage for on-premise persistent volumes |
| **Storage** | Velero | Cluster-level backup and restore to object storage |
| **Scaling** | KEDA | Event-driven autoscaling based on Kafka consumer lag |
| **Scaling** | Horizontal Pod Autoscaler | CPU/memory-based pod scaling |
| **Scaling** | PodDisruptionBudget | Guaranteed minimum replicas during maintenance and upgrades |
| **Runtime** | Distroless base image | Minimal attack-surface container base image for Go services |

---

## 5. Category-by-Category Comparison

### 5.1 Container Orchestration

| Concern | Docker Compose | Kubernetes |
|---|---|---|
| **Runtime** | Docker Engine | containerd (via Kubernetes) |
| **Orchestration** | Docker Compose v2 | Kubernetes 1.29+ (K3s on-premise) |
| **Package management** | — | Helm 3 |
| **Delivery model** | Manual `docker-compose up` | GitOps via ArgoCD |
| **Rolling updates** | Manual (recreate containers) | Automated rolling deployments with zero-downtime |
| **Self-healing** | Container restart policy only | Pod rescheduling across nodes; node failure recovery |

### 5.2 Event Streaming (Kafka)

| Concern | Docker Compose | Kubernetes |
|---|---|---|
| **Kafka management** | Confluent Platform container image | Strimzi Kafka Operator |
| **ZooKeeper** | Required (bundled Confluent image) | Not required — KRaft mode |
| **Configuration** | Environment variables in compose file | Kafka custom resources (CRDs) |
| **Scaling** | Manual (single broker) | Multi-broker cluster via Strimzi |

### 5.3 Observability

| Concern | Docker Compose | Kubernetes |
|---|---|---|
| **Metrics** | Prometheus + Grafana (standalone) | kube-prometheus-stack (Prometheus Operator + cluster metrics) |
| **Log collection** | Fluent Bit (Docker log driver) | Fluent Bit DaemonSet (node-level collection) |
| **Distributed tracing** | Not included | OpenTelemetry Collector + Jaeger |
| **Alerting** | Prometheus Alertmanager (manual config) | Alertmanager (bundled in kube-prometheus-stack) |
| **Cluster-level metrics** | Not available | Node exporter, kube-state-metrics (bundled) |

### 5.4 Networking & TLS

| Concern | Docker Compose | Kubernetes |
|---|---|---|
| **Ingress / reverse proxy** | nginx (static config file) | nginx Ingress Controller (dynamic, annotation-driven) |
| **TLS certificates** | Manual (self-signed or file-based) | cert-manager (automated — Let's Encrypt or corporate CA) |
| **Certificate renewal** | Manual rotation | Automatic renewal before expiry |
| **Network isolation** | Docker bridge network (all containers share) | Kubernetes Network Policies via Calico/Cilium (zero-trust) |
| **Service discovery** | Docker DNS (container name) | Kubernetes DNS (service name + namespace) |

### 5.5 Security

| Concern | Docker Compose | Kubernetes |
|---|---|---|
| **Secrets management** | `.env` files (manual, operator-managed) | HashiCorp Vault (dynamic secrets, automatic rotation) |
| **Runtime security** | None | Falco (syscall-level anomaly detection) |
| **Network isolation** | None (shared Docker bridge) | Network Policies + CNI (Calico/Cilium) |
| **Image security** | Standard Docker images | Distroless base images (no shell, minimal attack surface) |
| **RBAC** | None (host-level access control) | Kubernetes RBAC (namespaced, fine-grained) |

### 5.6 Storage & Backup

| Concern | Docker Compose | Kubernetes |
|---|---|---|
| **Persistent volumes** | Docker named volumes (host-local) | PVCs — Longhorn (on-premise) or cloud PVC provisioner |
| **Distributed storage** | Not available (single host) | Longhorn (replicated across nodes) |
| **Backup** | Manual scripts (`pg_dump`, `opensearch-init.sh`) | Velero (automated cluster + PV backup to object storage) |
| **Backup target** | Local filesystem / NFS | MinIO (on-premise) or S3/GCS/Azure Blob (cloud) |
| **Recovery** | Manual restore procedures | Velero restore command |

### 5.7 Scaling & Reliability

| Concern | Docker Compose | Kubernetes |
|---|---|---|
| **Horizontal scaling** | Manual (duplicate service definition) | HPA (CPU/memory-based, automatic) |
| **Event-driven scaling** | Not available | KEDA (scales on Kafka consumer lag) |
| **High availability** | Single point of failure | Multi-replica pods; multi-node scheduling |
| **Maintenance resilience** | Service downtime during updates | PodDisruptionBudget ensures minimum replicas during upgrades |
| **Load balancing** | nginx round-robin (single upstream) | Kubernetes Service (cluster-internal load balancing across all pods) |

---

## 6. Operational Characteristics

| Characteristic | Docker Compose | Kubernetes |
|---|---|---|
| **Setup time** | Minutes | Hours to days |
| **Operational complexity** | Low | High |
| **Team skill requirement** | Docker fundamentals | Kubernetes, Helm, GitOps, operator patterns |
| **Minimum hardware** | 1 server (8-core, 32GB RAM) | 3 nodes (4-core, 16GB RAM each) |
| **High availability** | No | Yes |
| **Auto-scaling** | No | Yes (HPA + KEDA) |
| **Zero-downtime deployments** | No | Yes (rolling updates) |
| **Automated TLS renewal** | No | Yes (cert-manager) |
| **Secrets rotation** | Manual | Automated (Vault) |
| **Distributed tracing** | No | Yes (OpenTelemetry + Jaeger) |
| **Runtime security monitoring** | No | Yes (Falco) |
| **Cluster backup** | Manual scripts | Automated (Velero) |
| **GitOps delivery** | No | Yes (ArgoCD) |
| **Multi-tenant isolation at network level** | No | Yes (Network Policies) |
| **Cloud portability** | Any VM | Any managed K8s or bare metal |

---

## 7. Decision Guide

```
Start here:
  │
  ├─ Is this a production deployment?
  │     YES → Kubernetes
  │     NO  ↓
  │
  ├─ Do you need high availability or auto-scaling?
  │     YES → Kubernetes
  │     NO  ↓
  │
  ├─ Is this for local development or evaluation?
  │     YES → Docker Compose
  │     NO  ↓
  │
  ├─ Is this a single-server on-premise deployment?
  │     YES → Docker Compose
  │     NO  ↓
  │
  ├─ Do you have a dedicated DevOps/Platform team?
  │     YES → Kubernetes
  │     NO  → Docker Compose
```

### Summary Recommendation

| Scenario | Recommended Environment |
|---|---|
| Local developer workstation | Docker Compose |
| Proof-of-concept / evaluation | Docker Compose |
| Staging / QA environment (small team) | Docker Compose |
| Single-server on-premise deployment | Docker Compose |
| Production SaaS (cloud or on-premise) | Kubernetes |
| Enterprise on-premise with HA requirements | Kubernetes |
| Multi-region deployment | Kubernetes |
| SOC 2 / HIPAA compliant deployment | Kubernetes |

---

## 8. Migration Path

The Docker Compose environment is explicitly designed as the entry point, with a clear and incremental path to Kubernetes. The shared technology core (Section 3) ensures that all service configurations, data schemas, and external integrations transfer directly.

### Migration Steps

| Step | Action | Effort |
|---|---|---|
| 1 | Provision Kubernetes cluster (K3s on-premise or managed cloud K8s) | Low–Medium |
| 2 | Install cluster tooling: Helm, ArgoCD, cert-manager, nginx Ingress | Low |
| 3 | Deploy infrastructure operators: CloudNativePG, Strimzi, OpenSearch Operator, MinIO Operator | Medium |
| 4 | Migrate persistent data: PostgreSQL dump/restore, OpenSearch snapshot, MinIO sync | Medium |
| 5 | Deploy Kafka in KRaft mode via Strimzi (ZooKeeper not needed) | Low |
| 6 | Deploy HashiCorp Vault; migrate secrets from `.env` files | Medium |
| 7 | Deploy kube-prometheus-stack; import existing Grafana dashboards | Low |
| 8 | Deploy Fluent Bit DaemonSet; OpenTelemetry Collector + Jaeger | Low |
| 9 | Configure Network Policies and Calico/Cilium | Medium |
| 10 | Deploy Falco DaemonSet; configure alert rules | Low |
| 11 | Deploy KEDA scalers for Kafka consumer services | Low |
| 12 | Configure Velero backups to MinIO or cloud object storage | Low |
| 13 | Switch DNS / load balancer to Kubernetes nginx Ingress | Low |
| 14 | Decommission Docker Compose environment | Low |

**Estimated total migration effort:** 2–3 weeks for a 2-person DevOps team.

### What Does Not Change During Migration

- All 9 Alongside application service codebases (Go)
- PostgreSQL schema and data (dump/restore)
- Keycloak realm configuration (export/import)
- OpenSearch index mappings and data (snapshot/restore)
- All external SaaS API integrations (Anthropic, Abacus AI, Stripe, Google, Apple)
- Kafka topic definitions and consumer group configurations
- Prometheus scrape configs and Grafana dashboard definitions
- MinIO bucket structure and object data

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
