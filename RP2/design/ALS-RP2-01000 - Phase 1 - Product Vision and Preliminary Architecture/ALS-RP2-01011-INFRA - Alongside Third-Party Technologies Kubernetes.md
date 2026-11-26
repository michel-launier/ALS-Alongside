# Alongside Third-Party Technologies — Kubernetes Environment

**Document ID:** ALS-RP2-01011-INFRA  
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
| ALS-RP2-01010-INFRA | 1 | Alongside Self Hosting Infrastructure |
| ALS-RP2-01004-TECH-INFRA | 1 | Third-Party Technology Specifications |

**References:**
- ALS-RP1-00004-SWAD — Alongside Service Architecture
- ALS-RP2-01003-REQ-INFRA — Infrastructure Requirements
- ALS-RP2-01010-INFRA — Alongside Self-Hosting Infrastructure
- ALS-RP2-01004-TECH-INFRA — Third-Party Technology Specifications

---

## Overview

This document defines all third-party technologies required to operate the Alongside platform in a **Kubernetes environment**. This environment targets **production deployments**, both **cloud-hosted** (AWS EKS, GCP GKE, Azure AKS) and **on-premise self-hosted** (K3s or vanilla Kubernetes on bare metal). It provides high availability, horizontal scaling, automated failover, GitOps-driven delivery, and enterprise-grade security.

Each technology entry notes whether it is deployed as a self-hosted Kubernetes workload or consumed as a managed cloud service, enabling teams to choose based on their operational model.

---

## 1. Container Orchestration & Delivery

| Technology | Version | License | Purpose | On-Premise | Cloud-Managed |
|---|---|---|---|---|---|
| **Kubernetes** | 1.29+ | Apache 2.0 | Container orchestration; pod scheduling, self-healing, rolling deployments, RBAC, resource quotas | K3s 1.29 (lightweight, single-binary) | AWS EKS, GCP GKE, Azure AKS |
| **Helm** | 3.14+ | Apache 2.0 | Kubernetes package manager; templated chart deployments for all infrastructure components | Self-hosted CLI | Same (CLI tool) |
| **ArgoCD** | 2.10+ | Apache 2.0 | GitOps continuous delivery; declarative reconciliation of Kubernetes state from Git; rollback and drift detection | Self-hosted in-cluster | ArgoCD Cloud |

---

## 2. Data Storage

| Technology | Version | License | Purpose | Alongside Services | On-Premise | Cloud-Managed |
|---|---|---|---|---|---|---|
| **PostgreSQL** | 16 | PostgreSQL License (open source) | Primary transactional database; multi-tenant row-level security via `tenant_id` predicates; stores all domain entities | All 9 services | CloudNativePG Operator | AWS RDS, GCP Cloud SQL, Azure Database for PostgreSQL |
| **pgvector** | 0.7+ | PostgreSQL License (open source) | Vector similarity extension for PostgreSQL; stores and queries RAG embeddings | RAG & Knowledge (S6) | Deployed via CloudNativePG extension | Same (RDS supports pgvector) |
| **Valkey** | 7.2 | BSD-3-Clause | Redis-compatible in-memory cache; session cache, JWT short-circuit validation, rate-limit counters, distributed locks | Identity & Auth (S1), AI Teammate (S3), Workflow Orchestration (S4) | Bitnami Valkey Helm chart | AWS ElastiCache, GCP Memorystore |
| **MinIO** | RELEASE.2024+ | AGPL-3.0 (self-hosted) | S3-compatible object storage; stores artifact file payloads, release package archives, and AI Teammate output blobs | Artifact & Review (S5), RAG & Knowledge (S6) | MinIO Operator (distributed mode) | AWS S3, GCP Cloud Storage, Azure Blob Storage |

---

## 3. Event Streaming

| Technology | Version | License | Purpose | Alongside Services | On-Premise | Cloud-Managed |
|---|---|---|---|---|---|---|
| **Apache Kafka** | 3.7 | Apache 2.0 | Distributed event bus; decouples all 9 services via async domain events; Outbox Pattern relay for audit log; durable event replay | All services (producer/consumer) | Strimzi Kafka Operator | AWS MSK, Confluent Cloud |

> **Note:** Kafka 3.7 KRaft mode (ZooKeeper-free) is used in the Kubernetes environment. ZooKeeper is not required. This is managed transparently by the Strimzi Operator.

---

## 4. Identity & Authentication

| Technology | Version | License | Purpose | Alongside Services | On-Premise | Cloud-Managed |
|---|---|---|---|---|---|---|
| **Keycloak** | 24 | Apache 2.0 | OIDC/OAuth 2.0/SAML identity provider; SSO (Google, Apple, enterprise SAML); MFA (TOTP); RBAC realm management; JWT issuance and JWKS endpoint | Identity & Auth (S1); JWT validated locally by all services | Keycloak Operator | AWS Cognito, Azure AD B2C (require OIDC federation with Keycloak or full replacement) |

---

## 5. Search & Audit Logging

| Technology | Version | License | Purpose | Alongside Services | On-Premise | Cloud-Managed |
|---|---|---|---|---|---|---|
| **OpenSearch** | 2.11 | Apache 2.0 | Immutable append-only audit log store; full-text search over audit events; daily index rotation; 7-year retention; tamper-evident hash-chained entries | Audit & Compliance (S9) | OpenSearch Operator | AWS OpenSearch Service |
| **OpenSearch Dashboards** | 2.11 | Apache 2.0 | Web UI for querying and visualizing audit logs and compliance reports | Operations / Compliance | Deployed alongside OpenSearch Operator | AWS OpenSearch Service (bundled) |

---

## 6. Observability

| Technology | Version | License | Purpose | On-Premise | Cloud-Managed |
|---|---|---|---|---|---|
| **kube-prometheus-stack** | latest stable | Apache 2.0 | Helm chart bundle including Prometheus Operator, Prometheus, Alertmanager, and Grafana; scrapes all service and cluster metrics | Self-hosted Helm chart | AWS CloudWatch (partial), Datadog |
| **Prometheus** | latest stable | Apache 2.0 | Metrics collection and time-series storage; scrapes all service `/metrics` endpoints and Kubernetes node/pod metrics | Part of kube-prometheus-stack | Same |
| **Grafana** | latest stable | AGPL-3.0 (self-hosted) | Dashboards and visualization; operational monitoring and alerting UI | Part of kube-prometheus-stack | Grafana Cloud |
| **Fluent Bit** | latest stable | Apache 2.0 | DaemonSet log collector; collects pod logs from all nodes and forwards to OpenSearch | Self-hosted DaemonSet | AWS Firehose, GCP Cloud Logging |
| **OpenTelemetry Collector** | latest stable | Apache 2.0 | Distributed tracing pipeline; collects traces from all services and exports to a tracing backend (Jaeger or Tempo) | Self-hosted Deployment | AWS X-Ray, GCP Cloud Trace |
| **Jaeger** | 1.55+ | Apache 2.0 | Distributed tracing backend; trace visualization and latency analysis across all 9 services | Self-hosted Helm chart | Grafana Tempo (managed) |

---

## 7. Networking & Ingress

| Technology | Version | License | Purpose | On-Premise | Cloud-Managed |
|---|---|---|---|---|---|
| **nginx Ingress Controller** | 1.10+ | Apache 2.0 | Kubernetes ingress routing; TLS termination; rate limiting; path-based routing to all services | Self-hosted via Helm | AWS ALB Ingress Controller, GCP Cloud Load Balancing |
| **cert-manager** | 1.14+ | Apache 2.0 | Automated TLS certificate lifecycle management; integrates with Let's Encrypt (public) or internal corporate CA (on-premise) | Self-hosted Helm chart | Managed TLS via cloud load balancer |

---

## 8. Security

| Technology | Version | License | Purpose | On-Premise | Cloud-Managed |
|---|---|---|---|---|---|
| **HashiCorp Vault** | 1.16+ | BSL 1.1 (self-hosted) | Secrets management; dynamic database credentials, API key injection, encryption-as-a-service; Kubernetes service account authentication | Vault Operator (self-hosted) | HCP Vault (HashiCorp Cloud) |
| **Falco** | 0.37+ | Apache 2.0 | Runtime security monitoring; detects anomalous container behavior, privilege escalations, and unauthorized syscalls | Self-hosted DaemonSet | AWS GuardDuty (partial coverage) |
| **Kubernetes Network Policies** | Native | Apache 2.0 | Pod-level network isolation; enforces zero-trust inter-service communication; blocks lateral movement | Native Kubernetes (requires CNI: Calico or Cilium) | Supported by all managed K8s |
| **Calico / Cilium** | latest stable | Apache 2.0 | CNI plugin enabling Network Policies and eBPF-based observability; required for enforcing pod network isolation | Self-hosted | EKS (Cilium add-on), GKE (Calico) |

---

## 9. Storage & Backup

| Technology | Version | License | Purpose | On-Premise | Cloud-Managed |
|---|---|---|---|---|---|
| **Longhorn** | 1.6+ | Apache 2.0 | Cloud-native distributed block storage for on-premise Kubernetes; provides replicated persistent volumes across nodes | Self-hosted via Helm | Not applicable (use cloud PVC provisioners) |
| **Velero** | 1.13+ | Apache 2.0 | Cluster-level backup and restore; backs up Kubernetes resources and persistent volumes to object storage (MinIO on-premise, S3 on cloud) | Self-hosted Helm chart | AWS Backup (partial), native cloud snapshots |

> **Cloud deployments** use the cloud provider's native PVC storage class (AWS EBS, GCP Persistent Disk, Azure Disk) instead of Longhorn.

---

## 10. Scaling & Reliability

| Technology | Version | License | Purpose | On-Premise | Cloud-Managed |
|---|---|---|---|---|---|
| **KEDA** | 2.13+ | Apache 2.0 | Kubernetes Event-Driven Autoscaler; scales Kafka consumer pods based on consumer group lag; enables efficient burst handling for AI Teammate and Workflow Orchestration services | Self-hosted Helm chart | Same (KEDA runs in any K8s) |
| **Horizontal Pod Autoscaler (HPA)** | Native | Apache 2.0 | CPU/memory-based pod scaling for all stateless services | Native Kubernetes | Same |
| **PodDisruptionBudget (PDB)** | Native | Apache 2.0 | Guarantees minimum available replicas during node maintenance and rolling upgrades | Native Kubernetes | Same |

---

## 11. Backend Runtime

| Technology | Version | License | Purpose |
|---|---|---|---|
| **Go** | 1.22 | BSD-3-Clause | Primary language runtime for all 9 Alongside backend services; stateless, containerized microservices |
| **gcr.io/distroless/base-debian12** | latest | Apache 2.0 | Minimal base image for production Go service containers; no shell, no package manager, minimal attack surface |

---

## 12. Frontend Runtime

| Technology | Version | License | Purpose |
|---|---|---|---|
| **Node.js** | 20 LTS | MIT | Frontend build toolchain (TypeScript/JavaScript compilation, bundling) |
| **nginx** | latest stable | BSD-2-Clause | Static asset serving for the compiled SPA; deployed as a Kubernetes Deployment behind nginx Ingress |

---

## 13. External API Services (SaaS — No Self-Hosting)

These services are consumed over HTTPS from any deployment environment. No Kubernetes-hosted alternative exists.

| Technology | Purpose | Alongside Services |
|---|---|---|
| **Anthropic Claude API** | Primary LLM for AI Teammate execution, AI-Prompt Wizard generation, and RAG synthesis | AI Teammate (S3), RAG & Knowledge (S6) |
| **Abacus AI** | Secondary LLM provider; fine-tuned Custom-level AI Teammate models; Anthropic fallback | AI Teammate (S3), RAG & Knowledge (S6) |
| **Stripe** | Payment processing (Marketplace purchases), subscription billing, invoice generation, webhook-driven payment events | Marketplace (S7), Billing & Usage (S8) |
| **Google OAuth 2.0** | SSO identity provider for Google-authenticated users | Identity & Auth (S1) via Keycloak federation |
| **Apple Sign-In** | SSO identity provider for Apple-authenticated users | Identity & Auth (S1) via Keycloak federation |

---

## 14. Technology Summary

| Category | Count | Technologies |
|---|---|---|
| Container Orchestration & Delivery | 3 | Kubernetes, Helm, ArgoCD |
| Data Storage | 4 | PostgreSQL, pgvector, Valkey, MinIO |
| Event Streaming | 1 | Apache Kafka (KRaft, via Strimzi) |
| Identity & Auth | 1 | Keycloak |
| Search & Audit | 2 | OpenSearch, OpenSearch Dashboards |
| Observability | 6 | kube-prometheus-stack, Prometheus, Grafana, Fluent Bit, OpenTelemetry Collector, Jaeger |
| Networking & Ingress | 2 | nginx Ingress Controller, cert-manager |
| Security | 4 | HashiCorp Vault, Falco, Kubernetes Network Policies, Calico/Cilium |
| Storage & Backup | 2 | Longhorn (on-premise), Velero |
| Scaling & Reliability | 3 | KEDA, HPA, PodDisruptionBudget |
| Backend Runtime | 2 | Go, Distroless base image |
| Frontend Runtime | 2 | Node.js, nginx |
| External SaaS APIs | 5 | Anthropic, Abacus AI, Stripe, Google OAuth, Apple Sign-In |
| **Total** | **37** | |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
