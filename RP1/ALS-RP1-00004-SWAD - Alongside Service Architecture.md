# Alongside — High-Level Service Architecture

**Document ID:** ALS-RP1-00004-SWAD
**Version:** 2.0.4
**Status:** Draft
**Date:** 2026-04-12
**Audience:** Senior Engineering, Architecture, Product Leadership

**Source Documents:**
- ALS-RP1-00009-FEAT v1.2.0 — Alongside Feature Description
- ALS-RP1-00001-SDD v1.2.0 — Alongside Front-End Analysis
- ALS-RP1-00005-DATA v2.0.0 — Alongside Data Model
- ALS-RP1-00015-TERM v1.3.0 — Alongside Terminology

---

## Table of Contents

1. [Confirmed Architecture Parameters](#1-confirmed-architecture-parameters)
2. [Service Definition](#2-service-definition)
3. [Dependency Graph](#3-dependency-graph)
4. [Service Contracts](#4-service-contracts)
5. [External Integrations](#5-external-integrations)
6. [Architecture Rationale](#6-architecture-rationale)
7. [Failure Modes & Blast Radius](#7-failure-modes--blast-radius)
8. [Future Evolution Paths](#8-future-evolution-paths)
9. [Feasibility Assessment](#9-feasibility-assessment)

---

## 1. Confirmed Architecture Parameters

### 1.1 Confirmed Values

| Parameter | Confirmed Value |
|---|---|
| **Authentication & SSO** | Keycloak (primary IdP) + Google OAuth 2.0 + Apple Sign-In; SAML/OIDC for Enterprise tenant SSO; MFA via TOTP mandatory for Administrator role |
| **LLM Providers** | Anthropic Claude API (primary — AI Teammate execution, RAG synthesis, AI-Prompt Wizard); Abacus AI (secondary / Custom-level fine-tuned models, fallback synthesis) |
| **Tool Access Protocol** | MCP (Model Context Protocol) — all AI Teammate external tool integrations exposed as MCP servers; Integration Config stores per-teammate MCP server URLs and credentials |
| **Payment & Billing** | Stripe — purchase processing (Marketplace), subscription billing, invoice generation, webhook-driven payment event handling |
| **User Base & Scale** | MVP: 5 tenants / 500 users; Year 1: 5,000 tenants / 25,000 users; Year 3: 500,000+ users; ≥10,000 concurrent tenants at full scale |
| **Consistency Model** | Eventual consistency acceptable for all operations except: billing ledger (ACID), audit log (Outbox co-committed), artifact state transitions, approval decisions, and authentication sessions |
| **Feature Scope** | All 15 features (F-001 through F-015) are P0 / MVP — no phased exclusions |
| **Deployment Model** | Multi-tenant SaaS, cloud-native (Kubernetes), stateless services; single-tenant Enterprise planned post-MVP |
| **Compliance** | 100% tenant isolation; AES-256 at rest; TLS 1.3 in transit; daily isolation scans; 7-year audit retention; SOC 2 / HIPAA compliance reports |

### 1.2 Explicit Assumptions

- Multi-tenant SaaS on cloud infrastructure (Kubernetes-native, stateless services). Physical single-tenant deployment is post-MVP.
- PostgreSQL (or equivalent RDBMS) as primary transactional store; separate vector store (pgvector or Pinecone) for RAG embeddings. Row-level security + `tenant_id` predicates enforce isolation on a shared cluster.
- A message broker (Kafka or equivalent) provides the async backbone for all event-driven communication. Specific broker selection is technology-agnostic at this architecture stage.
- Keycloak is deployed as a managed dependency (not a custom service). It is the authoritative identity source; all other services validate JWTs locally via JWKS, reducing Auth as a synchronous bottleneck.
- Anthropic Claude API is the primary LLM for all AI Teammate execution, AI-Prompt Wizard generation, and RAG synthesis. Abacus AI serves as the secondary provider for Custom-level fine-tuned teammates and as the Anthropic fallback.
- MCP (Model Context Protocol) is the universal adapter for all AI Teammate external tool integrations. MCP server URLs and credentials are stored per-teammate in `integration_config` — no custom tool adapters in core services.
- Stripe is the sole payment processor for both Marketplace purchases and subscription billing.
- "Department" is used consistently throughout per TERM v1.3.0 — equivalent to "Department" in earlier document versions.
- The front-end is a single SPA consuming service APIs — not modeled as a service.
- Eventual consistency is acceptable for all operations unless explicitly noted as requiring strong consistency.

---

## 2. Service Definition

The Alongside platform is decomposed into **9 services** — within the 3–10 service constraint. The decomposition follows DDD bounded context boundaries derived from the 15 P0 features, their data ownership requirements, and their distinct scaling characteristics.

**Service role legend:**
- **Infrastructure Source** — no upstream service dependencies; depended upon by others
- **Core Domain** — implements the primary business value
- **Supporting** — enables platform operations (commerce, billing)
- **Infrastructure Sink** — no downstream dependencies; pure consumer

| # | Service | Role | Primary Responsibility | Data Ownership | Sync Dependencies | Async Events | External Integrations |
|---|---|---|---|---|---|---|---|
| 1 | **Identity & Auth** | Infra Source | Authentication, session management, MFA enforcement, RBAC permission evaluation, JWT issuance | `user`, `authentication_session`, `authentication_policy`, `rbac_role`, `permission`, `role_permission` | ← Called by all services for token validation and RBAC evaluation | Produces: `user.created`, `user.suspended`, `session.revoked` | Keycloak (IdP), Google SSO, Apple SSO, SAML/OIDC |
| 2 | **Tenant & Department** | Infra Source | Tenant lifecycle, department hierarchy, cross-department exception policies, onboarding orchestration, tenant isolation scans | `tenant`, `department`, `department_policy`, `user_department_access`, `onboarding_step`, `isolation_scan_result` | → Identity (RBAC on config ops) | Produces: `tenant.provisioned`, `department.created`, `department.archived`; Consumes: `user.created` | — |
| 3 | **AI Teammate** | Core Domain | AI Role catalog, Teammate instantiation/configuration, experience level governance, execution engine (invocation, concurrency, token budget), AI Team assembly, AI-Prompt Wizard | `ai_teammate_role`, `ai_teammate`, `ai_team`, `team_member`, `prompt_template`, `template_customization`, `integration_config` | → Identity (RBAC); → RAG (context at execution); → Artifact (write output); → Billing (cost record) | Produces: `teammate.approved`, `teammate.execution.started`, `teammate.execution.completed`, `teammate.level_changed`; Consumes: `artifact.approved` | Anthropic Claude API (primary LLM), Abacus AI (secondary/fine-tuned), MCP servers (tool access) |
| 4 | **Release Package Orchestration** | Core Domain | Release Package Process Blueprint lifecycle (Draft→Published→Archived), artifact workflow DAG persistence, execution orchestration (sequential/parallel/conditional), step dependency artifact handoff, execution record tracking, RP Process Blueprint access control | `rp_process_blueprint`, `blueprint_step`, `blueprint_step_dependency`, `rp_blueprint_access`, `release_package_execution`, `blueprint_step_execution` | → AI Teammate (invoke step); → Artifact (associate produced artifacts); → Billing (aggregate cost) | Produces: `rp.execution.started`, `rp.step.completed`, `rp.execution.completed`; Consumes: scheduled/event triggers from event bus | Cron / Event Bridge (scheduled triggers) |
| 5 | **Artifact & Review** | Core Domain | Artifact CRUD, lifecycle FSM (Draft→In Review→Consistency Review→Approved→Archived), version history, immutable version records, Review orchestration (multi-reviewer assignment, feedback aggregation, conflict detection), Release Package lifecycle, consistency check orchestration (triggers AI analysis of RP artifacts on every approval) | `artifact`, `artifact_version`, `artifact_template`, `artifact_access_rule`, `sensitivity_classification`, `artifact_dependency`, `review`, `reviewer_feedback`, `artifact_lifecycle_event`, `approval_event`, `release_package`, `consistency_report`, `consistency_report_finding` | → Identity (RBAC every state transition); → RAG (trigger index on approval); → AI Teammate (invoke consistency check on approval) | Produces: `artifact.created`, `artifact.submitted`, `artifact.approved`, `artifact.archived`, `artifact.review.completed`, `artifact.consistency_check.started`, `artifact.consistency_check.completed`; Consumes: `teammate.execution.completed`, `teammate.consistency_check.completed` | — |
| 6 | **RAG & Knowledge** | Core Domain | Approved artifact indexing (embedding generation), semantic search, RAG query execution (retrieval + LLM synthesis), tenant/department-scoped index partitioning, privacy classification filtering on retrieval | `document_storage`, embedding vectors (vector store), `api_usage_log` (RAG token costs) | → Identity (privacy classification authorization per chunk at query time); ← Called by AI Teammate (context retrieval) and front-end (RAG query) | Produces: `rag.indexed`, `rag.deindexed`; Consumes: `artifact.approved` (enqueue index), `artifact.archived` (de-index) | Vector DB (pgvector / Pinecone), Anthropic Embeddings API, Abacus AI (synthesis fallback) |
| 7 | **Marketplace** | Supporting | Marketplace catalog (Release Package Process Blueprints, AI Roles), browse/search, purchase flow, provisioning trigger post-purchase, ratings | `api_marketplace_item`, `marketplace_category`, `marketplace_rating`, `purchase_order` | → Identity (RBAC); → Billing (record purchase); → Release Package Orchestration (provision RP Process Blueprint); → AI Teammate (provision purchased Role) | Produces: `marketplace.purchased` *(payload: `tenant_id`, `item_id`, `item_type`, `purchase_order_id`)*, `marketplace.item.published` | Stripe (payment processing) |
| 8 | **Billing & Usage** | Supporting | Usage metering (execution costs, token consumption, licensing fees), credit calculation, overage computation, invoice generation, budget alerts, payment processing | `billing_account`, `billing_record`, `execution_cost_record`, `billing_invoice`, `budget_alert`, `cost_event` | → Identity (Admin RBAC on billing ops) | Produces: `billing.invoice.generated`, `billing.alert.triggered`, `billing.payment.failed`; Consumes: `teammate.execution.completed`, `workflow.execution.completed`, `marketplace.purchased` | Stripe (payment gateway & invoicing) |
| 9 | **Audit & Compliance** | Infra Sink | Immutable append-only audit log (hash-chained), tamper detection, compliance report generation, data retention policy enforcement, 7-year retention | `audit_log_entry`, `compliance_report`, `data_retention_policy` | ← All services write via Outbox Pattern (co-committed with domain write, relayed via CDC) | Consumes: all domain events (fan-in). Produces: nothing. | — |

---

## 3. Dependency Graph

### 3.1 Acyclicity Validation

The dependency graph is a valid Directed Acyclic Graph (DAG). Proof by topological ordering:

1. **Identity & Auth (1)** — pure source; no upstream dependencies.
2. **Tenant & Department (2)** — depends only on Identity (1).
3. **Billing & Usage (8)** — depends only on Identity (1); receives async metering events.
4. **RAG & Knowledge (6)** — depends only on Identity (1). No service depends on RAG except as a caller.
5. **Artifact & Review (5)** — depends on Identity (1), RAG (6). RAG does not call back to Artifact. ✓ No cycle.
6. **AI Teammate (3)** — depends on Identity (1), RAG (6), Artifact (5), Billing (8). No upstream service depends on AI Teammate (3) except Workflow (4) and Marketplace (7), which are downstream. ✓ No cycle.
7. **Release Package Orchestration (4)** — depends on AI Teammate (3), Artifact (5), Billing (8). Owns RP Process Blueprint entities and orchestrates Release Package executions (artifact workflow by artifact workflow). AI Teammate (3) does not depend on Release Package Orchestration (4). ✓ No cycle.
8. **Marketplace (7)** — depends on Identity (1), Billing (8), AI Teammate (3), Release Package Orchestration (4). Sells RP Process Blueprints (provisioned via Release Package Orchestration) and Roles (provisioned via AI Teammate). None of these depend on Marketplace. ✓ No cycle.
9. **Audit & Compliance (9)** — pure sink; depends on nothing; all services write to it. ✓

### 3.2 Architecture Diagram

```
Legend: → sync call   ⟶ async event   ← reverse sync   [n] = service number

┌──────────────────────────────────────────────────────────────────────────────┐
│   [1] Identity & Auth Service                       INFRASTRUCTURE SOURCE   │
│   Keycloak + Google SSO + Apple SSO                 (no upstream deps)      │
└────────────────────────────────┬───────────────────────────────────────────┘
         ← RBAC eval (sync) ─────┼──── called by ALL services ───────────────
                                 │
      ┌──────────────────────────┼─────────────────────────────────┐
      │                          │                                 │
┌─────▼──────────┐  ┌────────────▼───────────┐  ┌────────────────▼────────────┐
│ [2] Tenant &   │  │ [7] Marketplace        │  │ [8] Billing & Usage         │
│ Department     │  │ Stripe (purchases)      │  │ Stripe (payments)           │
└────────────────┘  └────────────┬────────────┘  └─────────────▲───────────────┘
  tenant.provisioned ⟶           │ marketplace.purchased ⟶     │
                          ┌──────▼────────────────────────────┐ │ (metering events)
                          │  [3] AI Teammate Service           │─┘
                          │  Anthropic API + Abacus AI + MCP   │
                          └──────┬─────────────┬───────────────┘
                  step invoc →   │             │ → Artifact (writes output)
                         ┌───────▼───────┐     │ teammate.execution.completed ⟶
                         │ [4] Workflow  │     │
                         │ Orchestration │─────┘
                         │ + Scheduler   │ workflow.execution.completed ⟶
                         └───────┬───────┘
                  artifact assoc →│
                         ┌────────▼─────────────────────────┐
                         │  [5] Artifact & Review Service    │
                         │  (lifecycle FSM + Release Pkg)    │
                         └────────┬─────────────────────────┘
                  artifact.approved ⟶
                         ┌────────▼─────────────────────────┐
                         │  [6] RAG & Knowledge Service      │
                         │  Anthropic Embeddings + pgvector  │
                         └──────────────────────────────────┘

  All services ──(Outbox Pattern, CDC relay)──► [9] Audit & Compliance  [SINK]
                                                    (hash-chained, append-only)
```

### 3.3 Mermaid Graph

```mermaid
graph TD
    AUTH["[1] Identity & Auth"]
    TENANT["[2] Tenant & Department"]
    MARKET["[7] Marketplace"]
    BILLING["[8] Billing & Usage"]
    TEAMMATE["[3] AI Teammate"]
    WORKFLOW["[4] Release Package Orchestration"]
    ARTIFACT["[5] Artifact & Review"]
    RAG["[6] RAG & Knowledge"]
    AUDIT["[9] Audit & Compliance"]

    AUTH --> TENANT
    AUTH --> MARKET
    AUTH --> BILLING
    AUTH --> TEAMMATE
    AUTH --> WORKFLOW
    AUTH --> ARTIFACT
    AUTH --> RAG

    MARKET --> BILLING
    MARKET --> TEAMMATE
    MARKET --> WORKFLOW

    WORKFLOW --> TEAMMATE
    WORKFLOW --> ARTIFACT
    WORKFLOW --> BILLING

    TEAMMATE --> RAG
    TEAMMATE --> ARTIFACT
    TEAMMATE --> BILLING

    ARTIFACT --> RAG

    TENANT --> AUDIT
    MARKET --> AUDIT
    BILLING --> AUDIT
    TEAMMATE --> AUDIT
    WORKFLOW --> AUDIT
    ARTIFACT --> AUDIT
    RAG --> AUDIT
    AUTH --> AUDIT
```

---

## 4. Service Contracts

All APIs are REST/JSON unless otherwise noted. Service-to-service calls use mTLS with service account credentials.

### [1] Identity & Auth Service

**Key APIs:**
```
POST /auth/token                      → JWT (access + refresh), MFA challenge if required
POST /auth/token/refresh              → Rotated JWT
DELETE /auth/sessions/{id}            → Revoke session
GET  /auth/authorize                  → RBAC eval: {user_id, resource, action} → {allowed, reason}
POST /users                           → Create user identity (during onboarding)
PATCH /users/{id}/status              → Suspend / activate
```

**Events produced:** `user.created`, `user.suspended`, `session.revoked`

**Consistency:** Strong. JWT TTL 15 min; JWKS public key cached in each service for local validation. Token revocation propagates via introspection or short TTL.

**Error semantics:**
- `401` — invalid/expired token
- `403` — RBAC denied
- `429` — brute-force lockout (configurable policy per tenant role)
- All failures emit audit event before returning to caller

---

### [2] Tenant & Department Service

**Key APIs:**
```
POST /tenants                              → Provision tenant (async, 5-min SLA to first login)
GET  /tenants/{id}/onboarding             → Onboarding progress state machine
POST /departments                          → Create department (under tenant)
GET  /departments/{id}/children           → Hierarchy subtree (max 5 nesting levels)
POST /departments/{id}/exceptions         → Create cross-department access exception
DELETE /departments/{id}/exceptions/{eid} → Revoke exception
POST /tenants/{id}/isolation-scan         → Trigger isolation scan (idempotent)
```

**Events produced:** `tenant.provisioned`, `department.created`, `department.archived`, `isolation.scan.completed`

**Consistency:** Tenant provisioning eventual (5-min SLA). Department config strong (write-through). Isolation scan results lag ≤24h (scheduled daily). Cross-department exception expiration enforced by TTL scheduler.

**Error semantics:**
- `409` — tenant slug conflict
- `404` — parent department not found
- `403` — RBAC denied
- `400` — nesting depth exceeds 5 levels

---

### [3] AI Teammate Service

**Key APIs:**
```
POST /teammate-roles                         → Register new Role blueprint
POST /teammates                              → Instantiate from Role (Draft state)
PATCH /teammates/{id}/config                 → Update config (Draft only, versioned)
POST /teammates/{id}/submit-for-review       → Draft → In Review
POST /teammates/{id}/approve                 → In Review → Approved
POST /teammates/{id}/execute                 → Invoke execution (Approved only; async)
GET  /teammates/{id}/executions/{eid}        → Execution status + produced artifacts (poll)
POST /ai-teams                               → Assemble AI Team
POST /prompt-wizard/sessions                 → Start AI-Prompt Wizard session
POST /prompt-wizard/sessions/{sid}/generate  → Generate system prompt from answers
```

**Events produced:** `teammate.approved`, `teammate.execution.started`, `teammate.execution.completed` *(payload: `execution_id`, `tokens_consumed`, `cost_amount`, `artifacts_produced[]`)*, `teammate.level_changed`

**Events consumed:** `artifact.approved` *(updates RAG eligibility context for teammates using that artifact as knowledge)*

**Consistency:** Configuration writes strong (immutability enforced at DB; `409` on any write to Approved-state teammate). Execution async — clients poll or subscribe via WebSocket for `execution.completed`. Concurrency limit enforced via distributed counter with TTL (not a DB row lock). Token budget checked pre-submission — overspend is impossible, not corrected after the fact.

**Error semantics:**
- `409` — attempt to modify Approved-state teammate (config immutability violation)
- `429` — concurrency limit reached (level-based: 5/10/20/dedicated)
- `402` — tenant billing account suspended
- Execution failures trigger per-level retry policy; after exhaustion emits `teammate.execution.failed`

---

### [4] Release Package Orchestration Service

**Key APIs:**
```
POST /rp-templates                                     → Create Release Package Process Blueprint (Draft)
POST /rp-templates/{id}/steps                          → Add artifact workflow to blueprint
POST /rp-templates/{id}/steps/{sid}/dependencies       → Add artifact workflow dependency
POST /rp-templates/{id}/publish                        → Validate artifact workflow DAG; Draft → Published
GET  /rp-templates/{id}                                → Blueprint detail with all steps
POST /rp-templates/{id}/access                         → Grant DL instantiation access
DELETE /rp-templates/{id}/access/{uid}                 → Revoke DL instantiation access

POST /release-packages/{id}/execute                    → Trigger Release Package execution
GET  /release-packages/{id}/executions/{eid}           → Execution status + produced artifacts
```

**Events produced:** `rp.execution.started`, `rp.step.completed`, `rp.execution.completed`

**Events consumed:** Scheduled and event-driven triggers from event bus (cron bridge, domain events); `marketplace.purchased` *(item_type = RPTemplate → provision template to tenant)*

**Orchestration semantics:** Each Release Package execution runs artifact workflows according to their `blueprint_step_dependency` records (Sequential | Parallel). Sequential execution waits for the prior step's `rp.step.completed` before initiating the next. Parallel steps are co-initiated. Execution state is persisted before downstream calls (at-least-once delivery; idempotent execution IDs prevent duplicate invocations).

**Error semantics:**
- `400` — cyclic dependency detected at publish time (dependency_workflow_ids forms a cycle)
- `409` — publish with zero artifact workflows
- `503` — depended-upon step execution not yet Completed
- Artifact workflow execution failure suspends the Release Package execution (no auto-rollback in v1); emits `rp.execution.failed`

---

### [5] Artifact & Review Service

**Key APIs:**
```
POST /artifacts                                   → Create artifact (Draft; release_package_id required)
PATCH /artifacts/{id}                             → Edit content (Draft only)
POST /artifacts/{id}/submit                       → Draft → In Review
POST /reviews/{artifact_id}                       → Create review (assign reviewers)
POST /reviews/{rid}/feedback                      → Submit reviewer feedback
POST /reviews/{rid}/aggregate                     → Admin: trigger aggregation + conflict detection
POST /artifacts/{id}/approve                      → In Review → Approved; triggers consistency check if artifact is in a Release Package
GET  /artifacts/{id}/archive                      → Approved → Archived
POST /artifacts/{id}/rollback                     → Revert to prior version
GET  /artifacts/{id}/versions                     → Version history

POST /release-packages                            → Instantiate Release Package from RP Process Blueprint
PATCH /release-packages/{id}/status              → Lifecycle transition (Draft→In Progress, etc.)
GET  /release-packages/{id}/consistency-reports  → All consistency reports for a package

POST /consistency-reports/{rid}/findings/{fid}/decision → Owner records finding decision (No Action / Correct Without Review / Correct With Review)
```

**Events produced:** `artifact.created`, `artifact.submitted`, `artifact.approved`, `artifact.archived`, `artifact.review.completed`, `artifact.consistency_check.started`, `artifact.consistency_check.completed`

**Events consumed:** `teammate.execution.completed` *(artifact produced → enters Draft state)*; `teammate.consistency_check.completed` *(AI analysis complete → generate consistency_report + findings)*

**Consistency:** All state transitions atomic with audit entry via Outbox Pattern. No AI self-approval enforced at DB layer — `approver_id != artifact.ai_creator_id` enforced at persistence, not application layer. Review feedback aggregation is serializable — no partial aggregations visible to concurrent readers until aggregation commits. Consistency check is a pre-approval gate: artifact transitions to `Consistency Review` state while the AI analysis runs; it transitions to `Approved` only after the check completes with no findings, or all finding decisions are recorded.

**Error semantics:**
- `409` — attempt to edit Approved or Archived artifact
- `403` — self-approval attempt (AI Teammate attempting to approve its own output)
- `422` — approval integrity check failed (artifact not in `In Review` state, or outstanding undecided findings)
- `409` — concurrent review aggregation conflict (client should retry)
- `400` — artifact creation without `release_package_id` (mandatory)

---

### [6] RAG & Knowledge Service

**Key APIs:**
```
POST /rag/index                   → Enqueue artifact for embedding + indexing (idempotent)
DELETE /rag/index/{artifact_id}   → De-index artifact
POST /rag/query                   → Semantic search + LLM synthesis
  Body:     { query, department_scope, filters, conversation_context }
  Response: { answer, source_chunks[], citations[], latency_ms }
GET  /rag/index/{artifact_id}/status → Indexing status
```

**Events produced:** `rag.indexed`, `rag.deindexed`

**Events consumed:** `artifact.approved` *(enqueue for indexing)*, `artifact.archived` *(de-index)*

**Consistency:** Indexing eventual — P95 ≤30s for ≤50-page artifacts. Privacy classification is re-evaluated at query time via live Identity call (never cached) — unauthorized chunks excluded before ranking. The index is never read during a write; no dirty reads possible.

**Error semantics:**
- `404` — artifact not found for indexing
- `403` — privacy classification check failed (chunk excluded from results, not surfaced as error to client)
- `503` — LLM synthesis timeout → return retrieval results without synthesis (graceful degradation)

---

### [7] Marketplace Service

**Key APIs:**
```
GET  /marketplace/items           → Browse catalog (paginated, filterable by type/category)
GET  /marketplace/items/{id}      → Item detail with ratings
POST /marketplace/purchases       → Purchase item (triggers Billing + Provisioning)
GET  /marketplace/purchases/{id}  → Purchase and provisioning status
POST /marketplace/items           → Publish new item (admin/vendor)
POST /marketplace/items/{id}/ratings → Submit rating
```

**Events produced:** `marketplace.purchased` *(payload: `tenant_id`, `item_id`, `item_type`, `purchase_order_id`)*, `marketplace.item.published`

**Consistency:** Purchase is a synchronous chain: Marketplace → Billing (record transaction) → Release Package Orchestration (provision RP Process Blueprint) or AI Teammate (provision Role). Stripe idempotency key on every charge prevents double billing. Catalog updates eventually consistent (CDN TTL).

**Error semantics:**
- `402` — Stripe payment failure → purchase rolled back; `billing.payment.failed` emitted
- `409` — item already purchased by tenant
- `503` — provisioning failed → purchase refunded

---

### [8] Billing & Usage Service

**Key APIs:**
```
POST /billing/accounts             → Create billing account (during tenant onboarding)
GET  /billing/accounts/{id}/summary → Current period costs + credit balance + projection
GET  /billing/accounts/{id}/records → Itemized usage records (paginated)
POST /billing/records              → Record usage event (internal; driven by metering events)
POST /billing/alerts               → Configure budget alert
POST /billing/payment-methods      → Add payment method
POST /billing/invoices/{id}/pay    → Trigger payment
GET  /billing/reports              → Export report (PDF/CSV — async job)
```

**Events produced:** `billing.invoice.generated`, `billing.alert.triggered`, `billing.payment.failed`

**Events consumed:** `teammate.execution.completed`, `rp.workflow.execution.completed`, `marketplace.purchased`

**Consistency:** Billing ledger writes are ACID (strong). Execution cost recording SLA ≤5s from event receipt. Period aggregations eventual (dashboard); invoice calculation at month-end is transactionally consistent. Stripe webhook consumers are idempotent.

**Error semantics:**
- `402` — payment method declined → `billing.payment.failed`
- `409` — duplicate execution cost record (idempotency key)
- `422` — credit calculation mismatch → ops alert

---

### [9] Audit & Compliance Service

**Key APIs:**
```
POST /audit/entries          → Append audit entry (ack returned; co-committed via Outbox in caller)
GET  /audit/entries          → Query (tenant-scoped, date-range, event-type filters)
POST /audit/reports          → Generate compliance report (async job)
GET  /audit/chain/validate   → Hash chain integrity check (admin/compliance only)
```

**Events consumed:** All domain events (fan-in). **Produces: nothing.** Pure sink.

**Consistency:** The audit service is the strictest consistency boundary in the system. Services write audit entries before confirming their operation to the caller — implemented via the **Outbox Pattern**: the producing service writes its audit entry to a local outbox table in the same transaction as its domain state change. A CDC relay (Debezium or equivalent) forwards it to the Audit service. Hash chain: `SHA-256(prev_hash ‖ event_type ‖ timestamp ‖ payload)`. 7-year append-only retention with write-once semantics at the infrastructure level.

**Error semantics:**
- Audit service unavailability back-pressures via Outbox relay. No data loss — entries flush on recovery.
- `500` if hash chain validation detects integrity failure.
- No operation in any other service should succeed without its audit record.

---

## 5. External Integrations

External integrations are owned by specific services and abstracted behind internal APIs. No business service has a direct dependency on an external provider — all integrations are mediated through their owning service.

| Integration | Owning Service(s) | Category | Purpose | Architecture Notes |
|---|---|---|---|---|
| **Keycloak** | Identity & Auth (1) | Auth / IdP | JWT issuance, session management, TOTP MFA, user federation | Deployed as managed dependency. Services validate JWTs locally via JWKS. Short TTL (15 min) minimizes revocation lag. |
| **Google OAuth 2.0** | Identity & Auth (1) | SSO Provider | OAuth2 authorization code flow for Google Sign-In | OIDC-compliant; federated through Keycloak. No direct dependency from business services. |
| **Apple Sign-In** | Identity & Auth (1) | SSO Provider | Sign in with Apple (OIDC) for iOS/macOS users | OIDC-compliant; federated through Keycloak. |
| **Anthropic Claude API** | AI Teammate (3), RAG & Knowledge (6) | LLM / Embeddings | AI Teammate execution (all levels), RAG synthesis, AI-Prompt Wizard generation, embedding generation for RAG indexing | Primary LLM. Circuit breaker with Abacus AI fallback. Token budget enforced pre-call. Execution costs relayed to Billing. |
| **Abacus AI** | AI Teammate (3), RAG & Knowledge (6) | LLM / Fine-tuned | Custom-level AI Teammate execution (fine-tuned models), RAG synthesis fallback | Secondary LLM. Used for Custom experience level teammates and as fallback when Anthropic API is degraded or rate-limited. |
| **MCP Servers** | AI Teammate (3) | Tool Access Protocol | All external tool integrations for AI Teammates: APIs, databases, SaaS tools, custom enterprise systems | `integration_config` stores MCP server URLs + credentials per teammate. New integrations added without code change — deploy MCP server, register URL. |
| **Stripe** | Marketplace (7), Billing & Usage (8) | Payment Processing | Purchase transactions (Marketplace), subscription billing, invoice generation, payment method management | Idempotency keys on all charge requests. Webhook events drive `billing.payment.failed`, `invoice.generated`. Refund triggered on provisioning failure. |

### 5.1 MCP Architecture Note

MCP (Model Context Protocol) is the universal tool adapter for AI Teammate external integrations. Instead of building service-specific adapters for each external tool, each integration is deployed as an MCP server. The AI Teammate service connects to MCP servers via the protocol's standard transport; credentials and server URLs are stored per-teammate in `integration_config`.

Key implications:

- **Zero-code integration additions** — new tool integrations are a deployment, not a code change. Deploy a new MCP server, register the URL in `integration_config`.
- **Protocol-uniform tool access** — the AI Teammate service has no knowledge of specific tool APIs; it speaks MCP universally.
- **Per-endpoint circuit breakers** — each MCP server should have an independent circuit breaker. A failing tool call degrades gracefully (tool unavailable) rather than aborting the entire execution.
- **Private enterprise integrations** — Enterprise customers can deploy private MCP servers for proprietary internal systems without any platform changes.

### 5.2 LLM Provider Failover

Anthropic Claude API is the primary LLM for AI Teammate execution (Junior, Intermediate, Senior), AI-Prompt Wizard instruction generation, and RAG synthesis. Abacus AI serves two roles: (1) the execution engine for Custom-level teammates using fine-tuned models, and (2) the failover provider when Anthropic is degraded or rate-limited.

Circuit breaker state transitions in the AI Teammate service:

| State | Condition | Behavior |
|---|---|---|
| **Closed** (normal) | Anthropic healthy | All execution routed to Anthropic Claude API |
| **Half-open** (degradation) | Error rate threshold crossed | Percentage of traffic shifted to Abacus AI synthesis |
| **Open** (unavailable) | Anthropic unreachable | All execution via Abacus AI; `execution.degraded` event emitted |
| **Recovery** | Anthropic health probe succeeds | Traffic migrates back automatically; circuit resets |

---

## 6. Architecture Rationale

### 6.1 Decomposition Decisions

**Release Package Orchestration (4) vs. AI Teammate (3) — Separation**

The AI Teammate service owns the execution unit: configuration lifecycle, LLM invocation, MCP tool calls, token budget enforcement, and concurrency management. The Release Package Orchestration service owns the Release Package Process Blueprint structure (DAG of artifact workflows) and execution orchestration — the sequencing and dependency graph of how AI Teammate units collaborate to produce a Release Package. These are orthogonal concerns that evolve at different rates. Adding a new orchestration pattern (conditional branching, saga rollback) does not require touching the LLM execution engine, and vice versa. The separation also allows independent scaling — the orchestrator is CPU-light (DAG traversal, event coordination, template management) while the AI Teammate service is token-heavy (LLM calls, high latency, high variability).

**Artifact & Review (5) — Merged**

Review lifecycle is inextricably bound to the Artifact FSM. A Review has no existence outside an Artifact; every Artifact state transition (`Draft → In Review`, `In Review → Approved`) is directly triggered by review workflow outcomes. Separating them would require a synchronous write-back API from Review to Artifact — effectively creating a tightly coupled pair with distributed transaction risk around state transitions. A single service owning the full artifact FSM eliminates that risk and keeps the approval integrity rules (no AI self-approval, no unauthorized auto-approve) co-located with the state machine that enforces them.

**RAG & Knowledge (6) — Separated from Artifact**

RAG has distinct scalability and technology characteristics: vector embeddings, similarity search, LLM synthesis — completely different from relational CRUD on artifacts. The coupling is **unidirectional and event-driven**: `artifact.approved` → RAG indexes; RAG never writes back to Artifact. This preserves independence to swap vector stores, change embedding models, or scale the indexing pipeline independently without any impact on artifact management.

**Audit (9) — Dedicated Sink Service**

A shared library approach would scatter hash-chain logic across every service, making tamper detection architecturally impossible (any service could manipulate its own audit writes). A dedicated service enforces write-once semantics at the infrastructure level, centralizes the hash chain, and provides a single compliance query surface. The Outbox Pattern ensures audit entries are co-committed with domain writes — even if the Audit service is temporarily unavailable, entries flush on recovery with no data loss.

**Marketplace (7) vs. Billing (8) — Separation**

Marketplace owns the catalog, discovery, and purchase flow — a consumer-facing domain that will evolve with recommendation engines, ratings, and vendor publishing. Billing owns metering, credit calculation, invoice generation, and payment processing — a financial domain governed by different compliance requirements and pricing model evolution. Coupling them would force billing code changes for every catalog feature addition.

### 6.2 Consistency Boundaries

The following operations require strong consistency and are enforced accordingly:

| Operation | Enforcement Mechanism |
|---|---|
| Billing ledger writes | ACID transactions — cost record committed before confirming execution completion to caller |
| Audit log entries | Outbox Pattern — audit entry co-committed with domain state change in the same local transaction; CDC relay delivers to Audit service |
| Artifact state transitions | Atomic state machine at persistence layer — no partial transition visible to concurrent readers |
| Approval decisions | Approver identity, timestamp, and artifact version locked atomically; AI self-approval check at DB layer |
| Authentication sessions | Keycloak-managed strong consistency; 15-min JWT TTL bounds revocation window for locally-cached validation |

All other operations tolerate eventual consistency: RAG indexing, dashboard aggregations, notification delivery, marketplace catalog sync, usage summary views.

---

## 7. Failure Modes & Blast Radius

| Failure Scenario | Affected Service | Impact | Mitigation / Response | Consistency Outcome |
|---|---|---|---|---|
| **Anthropic API degraded** | AI Teammate (3) | In-flight executions time out | Circuit breaker switches to Abacus AI fallback; `execution.failed` emitted if fallback also fails; tenant notified | Acceptable — eventual; no data loss |
| **RAG indexing lag** | RAG & Knowledge (6) | Approved artifacts not immediately searchable | Queue-based retry; artifact is still Approved; indexing catches up on recovery | Acceptable — eventual; artifact lifecycle unaffected |
| **Audit Service unavailable** | Audit (9) — all services | Outbox relay backs up; no audit entries delivered | Domain writes still commit locally (Outbox). Entries flush when Audit recovers. No domain operation blocked beyond outbox write latency. | No data loss by design; brief inconsistency window only |
| **Stripe payment failure** | Marketplace (7) | Purchase not completed | `billing.payment.failed` emitted; provisioning aborted; tenant shown failure; `purchase_order` marked failed | Idempotency key prevents double charge on retry |
| **Release Package execution fails** | Release Package Orch. (4) | Release Package execution suspends; dependent steps blocked | `rp.execution.failed` emitted; prior step outputs retained; no auto-rollback (v1); RP Owner must intervene or re-trigger | Manual compensation; saga rollback planned for v2 |
| **Concurrent review aggregation** | Artifact & Review (5) | Race on feedback aggregation | Serializable isolation on aggregation write; second concurrent attempt returns `409`; client retries | No partial aggregation ever exposed externally |
| **Keycloak unavailable** | Identity & Auth (1) | No new auth; existing JWTs valid until TTL | Short JWT TTL (15 min) limits blast radius; JWKS cached locally; new logins fail gracefully with `503` | Partial degradation; existing sessions continue |
| **LLM self-approval attempt** | Artifact & Review (5) | AI Teammate attempts to approve its own artifact | DB-layer check: `approver_id != artifact.ai_creator_id`; attempt rejected with `403`; audit event logged | Zero tolerance; enforced at persistence layer |

### 7.1 AI Teammate Execution — Critical Path Design

The AI Teammate execution path is the highest-complexity failure surface, chaining Anthropic API → MCP tool calls → artifact writes → billing metering in a single logical flow. Key design decisions to contain blast radius:

- **Token budget pre-enforcement** — token budget checked before LLM call submission; overspend is impossible, not corrected after the fact.
- **Per-endpoint MCP circuit breakers** — a failing MCP tool call degrades gracefully (tool unavailable) rather than aborting the entire execution.
- **Idempotent execution records** — execution result (artifacts produced, tokens consumed, cost) is persisted before emitting `execution.completed`; downstream consumers receive a guaranteed-complete payload.
- **Level-based retry policies** — Junior: 2 retries, Intermediate: 3, Senior: 5, Custom: configurable. After exhausting retries, `execution.failed` is emitted and the tenant is notified.
- **Concurrency enforcement** — distributed counter with TTL per teammate (not a DB row lock) avoids deadlock under high load.

---

## 8. Future Evolution Paths

The architecture is designed to evolve without service boundary changes for the most likely growth scenarios.

| Evolution Path | Primary Service | Architectural Impact |
|---|---|---|
| **Multi-region / Data Residency** | Tenant & Department (2) | `tenant.data_residency_region` already in data model. Stateless services route tenant traffic to regional cluster. Audit Service needs regional replicas with cross-region hash chain merge. No application code changes — only infra routing. |
| **Single-Tenant Enterprise Deployment** | Tenant & Department (2) | Tenant isolation already enforced at row level. Enterprise = provisioning into a dedicated cluster per tenant. All other services unchanged. |
| **Custom LLM Fine-Tuning (Custom Level)** | AI Teammate (3) | LLM provider already behind an adapter (`integration_config`). Fine-tuned model endpoint = new `integration_config` entry. Abacus AI already wired as the Custom-level execution engine. No service boundary change. |
| **Third-Party Marketplace Vendors** | Marketplace (7), Billing (8) | Add vendor identity, item publishing approval workflow, and revenue-share billing hooks. Self-contained within Marketplace and Billing. No impact to AI Teammate, Workflow, or Artifact services. |
| **Saga-Based RP Execution Rollback (v2)** | Release Package Orchestration (4) | v1 suspends on failure (manual compensation). v2 adds saga compensating transactions per artifact workflow within a failed Release Package execution. Orchestration service absorbs this — no other service boundary changes. |
| **Real-Time Collaborative Artifact Editing** | Artifact & Review (5) | Collaboration (CRDTs/OT) applies entirely within Draft state. FSM boundaries intact. Add a collaboration session sub-component co-located with Artifact service. Approved/Archived states unaffected. |
| **Additional MCP Tool Integrations** | AI Teammate (3) | MCP is the universal adapter. New integrations = deploy new MCP server, register URL in `integration_config`. Zero code change in AI Teammate service — no deployment cycle required. |
| **Recommendation Engine for Marketplace** | Marketplace (7) | Consumes `marketplace.purchased` and `marketplace.item.published` events. Recommendation engine is a new consumer on the event bus — purely additive, no modification to existing services. |

---

## 9. Feasibility Assessment

9 services — within the 3–10 constraint. No consolidation required.

| Area | Assessment | Notes |
|---|---|---|
| **Service Count** | ✅ 9 of 10 max | Within constraint. If team capacity is constrained at MVP, AI Teammate (3) and Release Package Orchestration (4) may be temporarily merged as a single deployment unit with internal module boundaries. Re-splitting is trivial — no data migration, no API changes. |
| **AI Teammate + Workflow Complexity** | ⚠️ HIGH — monitor | The execution chain (Anthropic API + MCP tool calls + artifact writes + billing metering + post-approval consistency check) is the highest-complexity path. Token budget enforcement, concurrency limits, and circuit breaker to Abacus AI must be implemented from day one — not retrofitted. The consistency check adds a second AI invocation per artifact approval — this must be async to avoid blocking the approval response. |
| **Audit Outbox Overhead** | ✅ LOW — acceptable | Outbox adds ~50–100ms per write (local DB write). All P95 targets across features accommodate this. At high scale, parallelize the CDC relay per tenant partition to prevent bottleneck. |
| **RAG at Scale (Year 3)** | ⚠️ MEDIUM — plan ahead | ≥1M document chunks per tenant, ≥100 concurrent RAG queries per tenant. Embedding generation (CPU/GPU-bound) and LLM synthesis (token-latency-bound) will need separate worker pools behind the RAG service API. Internal scaling concern — no service boundary change required. |
| **Stripe Integration Idempotency** | ✅ LOW — standard | Stripe's native idempotency key support handles all duplicate charge scenarios. Webhook event consumers must be idempotent — standard Stripe integration pattern. |
| **MCP as Universal Tool Adapter** | ✅ LOW risk, HIGH value | MCP decouples AI Teammate service from tool-specific integrations entirely. Risk: MCP server availability becomes a per-execution dependency; circuit breaker per MCP endpoint is required from day one. |

### 9.1 MVP Consolidation Option

If team capacity is constrained at MVP, **AI Teammate (3) and Release Package Orchestration (4)** may be temporarily deployed as a single service unit with clear internal module boundaries (`/teammate/*` and `/rp-templates/*` / `/rp-executions/*` modules with no cross-module direct function calls — only internal event passing). The logical boundary is preserved; re-splitting into two deployable units requires only adding a service wrapper around each module — no data migration, no API changes.

All other services must remain independent from day one: the Audit service's hash chain integrity and the Billing service's ACID ledger cannot be safely merged with business logic services.

---

---

## 10. Document Change History

### v2.0.4 — 2026-04-12

Renamed 'Prompt Wizard' to 'AI-Prompt Wizard' for clarity.

### v2.0.3 — 2026-04-12

**Terminology: Blueprint Step (prose) → Artifact Workflow**

- Dependency graph §3.1: "blueprint step by blueprint step" → "artifact workflow by artifact workflow".
- Key APIs for [4]: API comment text updated — "Add blueprint step to blueprint" → "Add artifact workflow to blueprint"; "Add blueprint step dependency" → "Add artifact workflow dependency"; "Validate blueprint step DAG" → "Validate artifact workflow DAG".
- Orchestration semantics: "runs blueprint steps according to their `blueprint_step_dependency` records" → "runs artifact workflows according to their `blueprint_step_dependency` records".
- Error semantics: "publish with zero blueprint steps" → "publish with zero artifact workflows"; "Blueprint step execution failure" → "Artifact workflow execution failure".
- Evolution table: Saga rollback entry updated — "saga compensating transactions per blueprint step" → "saga compensating transactions per artifact workflow".
- Technical entity names (`blueprint_step`, `blueprint_step_dependency`, `blueprint_step_execution`, `rp_process_blueprint`) preserved unchanged in all code/schema contexts.
- Historical changelog entries (v2.0.2 and earlier) preserved as written.

### v2.0.2 — 2026-04-10

**Terminology: RP Artifact Workflow → Blueprint Step**

- Service [4] table row: data ownership updated — `rp_artifact_workflow`, `rp_workflow_step`, `rp_workflow_step_edge`, `rp_workflow_execution` replaced with `blueprint_step`, `blueprint_step_dependency`, `release_package_execution`, `blueprint_step_execution`. Events renamed to `rp.execution.*` / `rp.step.*` prefix.
- Key APIs for [4]: removed workflow-scoped endpoints; replaced with `POST /rp-templates/{id}/steps`, `POST /rp-templates/{id}/steps/{sid}/dependencies`, `POST /release-packages/{id}/execute`, `GET /release-packages/{id}/executions/{eid}`.
- Orchestration semantics updated: references to `dependency_workflow_ids` replaced with `blueprint_step_dependency`.
- Failure scenario table: updated `RP Artifact Workflow execution fails` → `Release Package execution fails`.
- Evolution table: updated Saga rollback entry to reference blueprint steps.
- PlantUML package diagram node: updated to match ALS-RP1-10007-SDD v1.1.0.
- Historical changelog entries (v2.0.0 and earlier) preserved as written.

### v2.0.0 — 2026-04-08

**Major Architectural Pivot: Release Package Process Blueprint Architecture**

- **Service [4] Release Package Orchestration:** Data ownership replaced — removed `department_workflow`, `department_workflow_step`, `department_workflow_step_edge`, `project_workflow`, `project_workflow_composition`, `department_workflow_execution`, `project_workflow_execution`, `project_workflow_execution_constituent`; added `rp_process_blueprint`, `rp_artifact_workflow`, `rp_workflow_step`, `rp_workflow_step_edge`, `rp_blueprint_access`, `rp_workflow_execution`. APIs updated to RP Process Blueprint endpoints. Events renamed to `rp.workflow.*` prefix.
- **Service [5] Artifact & Review:** Lifecycle FSM updated to 5-state: `Draft → In Review → Consistency Review → Approved → Archived`. Added consistency check orchestration (async AI invocation post-approval within RP). Added `consistency_report`, `consistency_report_finding` to data ownership. New events: `artifact.consistency_check.started`, `artifact.consistency_check.completed`. New APIs: consistency report decision endpoint; release-package status transition endpoint. `artifact.release_package_id` is now mandatory — `400` returned on artifact creation without it.
- **Service [7] Marketplace:** Catalog updated — sells Release Package Process Blueprints and AI Roles (DWs and PWs removed). Provisioning chain updated: RP Process Blueprint → Release Package Orchestration; Role → AI Teammate.
- **Service [8] Billing:** Event consumption updated from `workflow.execution.completed` to `rp.workflow.execution.completed`.
- **Document metadata:** Fixed Document ID (`ALS-RP1-00001-SAD` → `ALS-RP1-00004-SWAD`). Version bumped to 2.0.0. Source document reference updated to DATA v2.0.0.

### v1.0.0 — 2026-02-22

Initial release. 9-service decomposition with Dual-Entity Workflow Architecture (Department-Workflows + Project-Workflows).

---

*© 2026 Alongside. Confidential & Proprietary.*
*Document ID: ALS-RP1-00004-SWAD v2.0.3*
