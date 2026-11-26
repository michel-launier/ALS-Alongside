# Alongside Third-Party Technologies — Docker Compose Environment

**Document ID:** ALS-RP1-00011-INFRA
**Version:** 1.0.1
**Status:** Draft
**Date:** 2026-04-12
**Audience:** Engineering, DevOps, Architecture

**Related Documents:**
- ALS-RP1-00004-SWAD — Alongside Service Architecture
- ALS-RP1-00008-REQ — Alongside Infrastructure Requirements
- ALS-RP1-00009-INFRA — Alongside Docker Compose Infrastructure

---

## Overview

This document defines all third-party technologies required to operate the Alongside platform in a **Docker Compose environment**. This environment targets **local development**, **on-premise single-server deployments**, and **evaluation / staging** setups. It is cloud-agnostic: the same `docker-compose.yml` runs on any Linux host, whether self-hosted on bare metal or on a cloud VM.

All services are containerized. No managed cloud services are required, though cloud-hosted equivalents are noted where applicable for teams choosing a hybrid approach.

---

## 1. Container Runtime & Orchestration

| Technology | Version | License | Purpose |
|---|---|---|---|
| **Docker Engine** | 26+ | Apache 2.0 | Container runtime for all services |
| **Docker Compose** | v2.24+ | Apache 2.0 | Multi-container orchestration, dependency ordering, health checks |

**Deployment:** Self-hosted on any Linux host (Ubuntu 22.04 LTS / 24.04 LTS recommended).
**Cloud equivalent:** Any cloud VM (AWS EC2, GCP Compute Engine, Hetzner, etc.) running Docker.

---

## 2. Data Storage

| Technology | Version | License | Purpose | Alongside Services |
|---|---|---|---|---|
| **PostgreSQL** | 16 | PostgreSQL License (open source) | Primary transactional database; multi-tenant row-level security via `tenant_id` predicates; stores all domain entities | All 9 services |
| **pgvector** | 0.7+ | PostgreSQL License (open source) | Vector similarity extension for PostgreSQL; stores and queries RAG embeddings without a separate vector store | RAG & Knowledge (S6) |
| **Valkey** | 7.2 | BSD-3-Clause | Redis-compatible in-memory cache; session cache, JWT short-circuit validation, rate-limit counters, distributed locks | Identity & Auth (S1), AI Teammate (S3), Workflow Orchestration (S4) |
| **MinIO** | RELEASE.2024+ | AGPL-3.0 (self-hosted) | S3-compatible object storage; stores artifact file payloads, release package archives, and AI Teammate output blobs | Artifact & Review (S5), RAG & Knowledge (S6) |

**Deployment:** All self-hosted as Docker containers.
**Cloud equivalent:** AWS RDS (PostgreSQL), AWS ElastiCache (Valkey/Redis), AWS S3 or GCS (MinIO).

---

## 3. Event Streaming

| Technology | Version | License | Purpose | Alongside Services |
|---|---|---|---|---|
| **Apache Kafka** | 3.7 (Confluent Platform 7.5.3) | Apache 2.0 | Distributed event bus; decouples all 9 services via async domain events; Outbox Pattern relay for audit log; durable event log | All services (event producer/consumer) |
| **Apache ZooKeeper** | 3.8 (bundled with Confluent 7.5.3) | Apache 2.0 | Kafka broker coordination and metadata management | Required by Kafka (can be replaced by KRaft in Kafka 3.7+) |

> **Note:** Kafka KRaft mode (ZooKeeper-free) is available in Kafka 3.7+ and is the recommended path for new deployments. ZooKeeper is listed here for compatibility with the Confluent Platform image currently in use.

**Deployment:** Self-hosted Docker containers.
**Cloud equivalent:** Confluent Cloud, AWS MSK.

---

## 4. Identity & Authentication

| Technology | Version | License | Purpose | Alongside Services |
|---|---|---|---|---|
| **Keycloak** | 24 | Apache 2.0 | OIDC/OAuth 2.0/SAML identity provider; SSO (Google, Apple, enterprise SAML); MFA (TOTP); RBAC realm management; JWT issuance and JWKS endpoint | Identity & Auth (S1); JWT validated locally by all services |

**Deployment:** Self-hosted Docker container.
**Cloud equivalent:** Auth0, AWS Cognito, Azure AD B2C (all require Keycloak replacement or OIDC federation).

---

## 5. Search & Audit Logging

| Technology | Version | License | Purpose | Alongside Services |
|---|---|---|---|---|
| **OpenSearch** | 2.11.0 | Apache 2.0 | Immutable append-only audit log store; full-text search over audit events; daily index rotation; 7-year retention policy; tamper-evident via hash-chained entries | Audit & Compliance (S9) |
| **OpenSearch Dashboards** | 2.11.0 | Apache 2.0 | Web UI for querying and visualizing audit logs and compliance reports | Operations / Compliance teams |

**Deployment:** Self-hosted Docker containers.
**Cloud equivalent:** AWS OpenSearch Service.

---

## 6. Observability

| Technology | Version | License | Purpose | Alongside Services |
|---|---|---|---|---|
| **Prometheus** | latest stable | Apache 2.0 | Metrics collection and alerting; scrapes all service `/metrics` endpoints; stores time-series data | All services (metrics producer) |
| **Grafana** | latest stable | AGPL-3.0 (self-hosted) | Dashboards and visualization for Prometheus metrics; operational monitoring and alerting UI | Operations team |
| **Fluent Bit** | latest stable | Apache 2.0 | Lightweight log aggregation agent; collects Docker container logs and forwards to OpenSearch | All services (log producer) |

**Deployment:** Self-hosted Docker containers.
**Cloud equivalent:** AWS CloudWatch, GCP Cloud Monitoring, Datadog (all require agent-side reconfiguration only).

---

## 7. API Gateway & Reverse Proxy

| Technology | Version | License | Purpose |
|---|---|---|---|
| **nginx** | latest stable | BSD-2-Clause | Reverse proxy and TLS termination; routes `/api/*`, `/auth/*`, `/grafana/*`, `/dashboards/*`; rate limiting (100 req/min API, 10 req/min auth); HTTP→HTTPS redirect |

**Deployment:** Self-hosted Docker container.
**TLS:** Self-signed certificates (development/on-premise); replace with Let's Encrypt or corporate CA certificates for production.
**Cloud equivalent:** AWS ALB, GCP Cloud Load Balancing, Traefik (all drop-in replacements).

---

## 8. Backend Runtime

| Technology | Version | License | Purpose |
|---|---|---|---|
| **Go** | 1.22 | BSD-3-Clause | Primary language runtime for all 9 Alongside backend services; stateless, containerized microservices |

---

## 9. Frontend Runtime

| Technology | Version | License | Purpose |
|---|---|---|---|
| **Node.js** | 20 LTS | MIT | Frontend build toolchain (TypeScript/JavaScript compilation, bundling) |
| **nginx** | latest stable | BSD-2-Clause | Static asset serving for the compiled SPA |

---

## 10. External API Services (SaaS — No Self-Hosting)

These services are consumed over HTTPS from any deployment environment (on-premise or cloud). No containerized alternative exists.

| Technology | Purpose | Alongside Services |
|---|---|---|
| **Anthropic Claude API** | Primary LLM for AI Teammate execution, AI-Prompt Wizard generation, and RAG synthesis | AI Teammate (S3), RAG & Knowledge (S6) |
| **Abacus AI** | Secondary LLM provider; fine-tuned Custom-level AI Teammate models; Anthropic fallback | AI Teammate (S3), RAG & Knowledge (S6) |
| **Stripe** | Payment processing (Marketplace purchases), subscription billing, invoice generation, webhook-driven payment events | Marketplace (S7), Billing & Usage (S8) |
| **Google OAuth 2.0** | SSO identity provider for Google-authenticated users | Identity & Auth (S1) via Keycloak federation |
| **Apple Sign-In** | SSO identity provider for Apple-authenticated users | Identity & Auth (S1) via Keycloak federation |

---

## 11. Technology Summary

| Category | Count | Technologies |
|---|---|---|
| Container Runtime | 2 | Docker Engine, Docker Compose |
| Data Storage | 4 | PostgreSQL, pgvector, Valkey, MinIO |
| Event Streaming | 2 | Apache Kafka, Apache ZooKeeper |
| Identity & Auth | 1 | Keycloak |
| Search & Audit | 2 | OpenSearch, OpenSearch Dashboards |
| Observability | 3 | Prometheus, Grafana, Fluent Bit |
| API Gateway | 1 | nginx |
| Backend Runtime | 1 | Go |
| Frontend Runtime | 2 | Node.js, nginx |
| External SaaS APIs | 5 | Anthropic, Abacus AI, Stripe, Google OAuth, Apple Sign-In |
| **Total** | **23** | |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
