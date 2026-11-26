# Artifact Creation and Update — Requirements Traceability Matrix

**Document ID:** ALS-RP1-11001-REQ  
**Version:** 2.7.0  
**Status:** Draft  
**Date:** 2026-04-21  
**Audience:** Engineering, Architecture  

**Related Documents:**
- ALS-RP1-00015-REQ — Alongside Artifact Requirements *(source)*
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements *(source)*
- ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements *(source)*
- ALS-RP1-00019-REQ — Alongside Artifact Access Control Requirements *(source)*
- ALS-RP1-11002-SDD — Artifact Creation Update Activity Diagrams
- ALS-RP1-11003-SDD — Artifact Creation Update State Machine Specification
- ALS-RP1-11004-SDD — Artifact Creation Update Decision Tables
- ALS-RP1-11005-SDD — Artifact Creation Update Operation Contracts
- ALS-RP1-11006-APIDOC — Artifact Creation Update API

> **Component Scope**
> This matrix traces requirements from all source REQ documents to the design artifacts of the
> **Artifact Creation and Update** component, which governs Phases 1, 2, and 2b of the Artifact workflow:
> - **Phase 1:** Workflow Triggering (Initiator selects Release Package and triggers execution)
> - **Phase 2:** Artifact Creation (AI Teammate generates content; Artifact enters `Draft` state)
> - **Phase 2b:** AI Polish Cycle and Review Setup (Draft polished via AI iterations; Reviewer
>   assignment; approval policy configuration; submission for human review via T-02)
>
> Requirements governing the human review cycle (Phase 3+), Consistency Review (Phase 5),
> and Release Package lifecycle (Phase 6) are **Out of Scope** for this component and are
> marked accordingly.

---

## Design Document Key

| Column | Document | Responsibility |
|---|---|---|
| **AD** | ALS-RP1-11002-SDD — Activity Diagrams | Workflow flows and process sequences |
| **SM** | ALS-RP1-11003-SDD — State Machine Specification | FSM states and transition logic |
| **DT** | ALS-RP1-11004-SDD — Decision Tables | Decision logic, validation rules, access control |
| **OC** | ALS-RP1-11005-SDD — Operation Contracts | Input / Output / DB operations / Events / Audit |
| **API** | ALS-RP1-11006-APIDOC — API | REST endpoints and request/response schemas |

---

## 1. ALS-RP1-00015-REQ — Alongside Artifact Requirements

### 1.1 Core Identity Metadata

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-ART-001 | Artifact uniquely identified by system-generated UUID | Yes | | | | ✓ | ✓ |
| REQ-ART-002 | Artifact associated with exactly one Tenant | Yes | | | ✓ | ✓ | ✓ |
| REQ-ART-003 | Artifact associated with exactly one Department | Yes | | | ✓ | ✓ | ✓ |
| REQ-ART-004 | Artifact records Initiator identity and actor category | Yes | | | | ✓ | ✓ |
| REQ-ART-005 | Artifact records one or more Owner identities | Yes | | | ✓ | ✓ | ✓ |
| REQ-ART-006 | Artifact maintains designated Reviewer identities list | Yes | | | ✓ | ✓ | ✓ |
| REQ-ART-007 | Artifact associated with exactly one Release Package; release_package_id set at creation and immutable thereafter regardless of lifecycle state; creation without valid release_package_id rejected | Yes | | | ✓ | ✓ | ✓ |
| REQ-ART-008 | Artifact records content author identity: ai_teammate_id non-null for AI-produced Artifacts; null for human-produced Artifacts (human authorship captured by initiator_id). Exactly one authorship mode applies per Artifact; inconsistent values rejected | Yes | | | ✓ | ✓ | ✓ |
| REQ-ART-009 | Artifact associated with exactly one Artifact Template | Yes | | | ✓ | ✓ | ✓ |
| REQ-ART-010a | Artifact records review metadata and references | No — Phase 3+ | | | | | |

### 1.2 Content

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-ART-011 | Artifact title conforms to defined naming format | Yes | | | ✓ | ✓ | ✓ |
| REQ-ART-012 | Artifact titles unique within Department per version | Yes | | | ✓ | ✓ | |
| REQ-ART-013 | Artifact content stored in MinIO; PostgreSQL holds only object key | Yes | | | | ✓ | |
| REQ-ART-014 | Artifact maintains content preview up to 500 characters in PostgreSQL | Yes | | | | ✓ | ✓ |

### 1.3 Sensitivity Classification

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-ART-015 | Artifact carries sensitivity classification: Public, Internal, Confidential, Restricted | Yes | | | ✓ | ✓ | ✓ |
| REQ-ART-016 | Sensitivity resolved at creation via priority cascade: Explicit → Blueprint Step (blueprint_step) → Artifact Template → Platform default (Internal) | Yes | | | ✓ | ✓ | |
| REQ-ART-017 | Sensitivity scoped to originating Department; preserved for Artifact lifetime | Yes | | | ✓ | ✓ | |
| REQ-ART-018 | Internal Artifacts accessible across Department hierarchy | No — Access Control component | | | | | |
| REQ-ART-019 | Confidential Artifacts accessible via ancestor departments | No — Access Control component | | | | | |
| REQ-ART-020 | Restricted Artifacts accessible to explicitly named individuals | No — Access Control component | | | | | |
| REQ-ART-021 | Sensitivity classification modification reserved for Department Lead; audit logged | Yes | | | ✓ | ✓ | ✓ |
| REQ-ART-022 | Sensitivity downgrade requires Department Lead and mandatory justification | Yes | | | ✓ | ✓ | ✓ |

### 1.4 Timestamps

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-ART-023 | Artifact records creation and last modification timestamps | Yes | | | | ✓ | |
| REQ-ART-024 | Artifact records review submission timestamp; null while in Draft | Yes | | | | ✓ | |
| REQ-ART-025 | Artifact records approval timestamp | No — Phase 3+ | | | | | |
| REQ-ART-026 | Artifact records archival timestamp | No — Phase 3+ | | | | | |
| REQ-ART-027 | Lifecycle timestamp consistency enforced at database constraint level | Yes | | | | ✓ | |

### 1.5 Artifact Dependencies

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-ART-028 | System supports declaration of Artifact dependencies (Input, Output, Reference, Derived) | Yes | | | | ✓ | ✓ |
| REQ-ART-029 | Dependencies resolved and validated at Workflow execution time | Yes | ✓ | | ✓ | ✓ | |
| REQ-ART-030 | Circular Artifact dependencies detected and rejected | Yes | | | ✓ | ✓ | |

### 1.6 State Transitions

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-TRN-001 | System supports permitted FSM state transitions (T-01: Draft → AI Polishing on first cycle initiation; T-02: AI Polishing → Draft for direct edits; T-03: AI Polishing → In Review after ≥1 cycle completed; in scope) | Yes | ✓ | ✓ | | ✓ | ✓ |
| REQ-TRN-002 | Review cycle FSM paths defined | No — Phase 3+ | | | | | |
| REQ-TRN-003 | State transitions gated by actor category, persona, and Department scope verification | Yes | | | ✓ | ✓ | |
| REQ-TRN-004 | Every state transition recorded as immutable lifecycle event | Yes | | | | ✓ | |
| REQ-TRN-005 | State transitions idempotent | Yes | | | ✓ | ✓ | |
| REQ-TRN-006 | Department Lead may override review outcome | No — Phase 3+ | | | | | |
| REQ-TRN-007 | Department Lead overrides require justification | No — Phase 3+ | | | | | |
| REQ-TRN-008 | Department Lead overrides scoped to designated Departments | No — Phase 3+ | | | | | |
| REQ-TRN-009 | Department Lead may reassign or add Owner | No — Phase 3+ | | | | | |
| REQ-TRN-010 | Only Approved Artifacts eligible for RAG indexing | Yes | | ✓ | ✓ | | |
| REQ-TRN-011 | Draft, AI Polishing, and In Review Artifacts never RAG-indexed | Yes | | ✓ | ✓ | | |
| REQ-TRN-012 | Archived Artifacts removed from RAG index | No — Phase 3+ | | | | | |
| REQ-TRN-013 | RAG index updates complete within performance targets | No — Phase 3+ | | | | | |
| REQ-TRN-014 | Sensitivity classification re-evaluated at RAG query time | No — Phase 3+ | | | | | |
| REQ-TRN-015 | No Artifact approved without explicit human actor decision; system-automated Consistency Review → Approved transitions permitted | Yes | | ✓ | ✓ | ✓ | |
| REQ-TRN-016 | Non-human approval blocked at database layer by actor category check (User or Department Lead); violation rolls back transaction and raises elevated audit event | Yes | | | ✓ | ✓ | |
| REQ-TRN-017 | Workflow engine verifies human actor category before executing any approval transition; step fails and is audited if check fails; no approval mechanism exists without an identified human actor | Yes | | | ✓ | ✓ | |
| REQ-TRN-018 | Owner may modify Reviewer list during review | No — Phase 3+ | | | | | |
| REQ-TRN-019 | Removed Reviewer feedback retained in audit | No — Phase 3+ | | | | | |
| REQ-TRN-020 | New Reviewer added resets approval threshold evaluation | No — Phase 3+ | | | | | |
| REQ-TRN-021 | Reviewer reassignment recorded in audit | No — Phase 3+ | | | | | |
| REQ-TRN-022 | Department Lead may reassign Owner during review | No — Phase 3+ | | | | | |
| REQ-TRN-023 | Incoming Owner inherits pending review responsibilities | No — Phase 3+ | | | | | |
| REQ-TRN-024 | Owner reassignment does not alter lifecycle | No — Phase 3+ | | | | | |
| REQ-TRN-025 | Owner reassignment recorded in audit | No — Phase 3+ | | | | | |

### 1.7 Storage

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-STR-001 | Artifact metadata stored in PostgreSQL as system of record | Yes | | | | ✓ | |
| REQ-STR-002 | Artifact metadata partitioned by tenant_id | Yes | | | | ✓ | |
| REQ-STR-003 | All Artifact queries include tenant_id predicate via RLS | Yes | | | ✓ | ✓ | |
| REQ-STR-004 | Approved Artifact content embedded in pgvector | No — Phase 3+ | | | | | |
| REQ-STR-005 | Vector embeddings partitioned by tenant_id | No — Phase 3+ | | | | | |
| REQ-STR-006 | Embedding dimension configurable per LLM output | No — Phase 3+ | | | | | |
| REQ-STR-007 | Artifact content stored in MinIO; all versions retained | Yes | | | | ✓ | |
| REQ-STR-008 | Object storage keys follow /{tenant_id}/{artifact_id}/{version}/{filename} | Yes | | | | ✓ | |
| REQ-STR-009 | Object storage accessible only via pre-signed time-limited URLs | Yes | | | ✓ | ✓ | ✓ |
| REQ-STR-010 | Application validates actor access rights before issuing pre-signed URL | Yes | | | ✓ | ✓ | |
| REQ-STR-011 | Required database indexes maintained on Artifact metadata table | Yes | | | | ✓ | |
| REQ-STR-012 | Storage architecture supports Year 1 data volumes without schema changes | Yes | | | | ✓ | |
| REQ-STR-013 | Archival strategy implemented for cold storage | No — Phase 3+ | | | | | |

### 1.8 Version History

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-VER-001 | System maintains complete immutable version history for every Artifact | Yes | | | | ✓ | |
| REQ-VER-002 | New Artifact Version created only for Owner-initiated content modifications in Draft state; review comment application (approval-with-changes, re-review) updates content in-place without creating a new version record | Yes | ✓ | | | ✓ | |
| REQ-VER-003 | Each Artifact Version stores complete content snapshot | Yes | | | | ✓ | |
| REQ-VER-004 | Version records: number, content ref, timestamp, actor identity/category/persona, change summary | Yes | | | | ✓ | ✓ |
| REQ-VER-005 | Version numbers monotonically increasing integers starting at 1; gaps not permitted | Yes | | | ✓ | ✓ | |
| REQ-VER-006 | Artifact Versions immutable once created | Yes | | | | ✓ | |
| REQ-VER-007 | Textual Artifacts include embedded version history table within content | Yes | | | | ✓ | |
| REQ-VER-008 | Embedded version history auto-updated by system; AI generates summary if none provided | Yes | ✓ | | ✓ | ✓ | |
| REQ-VER-009 | Embedded version history table position enforced at version creation time per Template | Yes | | | ✓ | ✓ | |
| REQ-VER-010 | System maintains explicit current version indicator (is_current) | Yes | | | | ✓ | |
| REQ-VER-011 | Exactly one version marked current; enforced by partial unique index | Yes | | | | ✓ | |
| REQ-VER-012 | System supports retrieval of specific historical version by version number | Yes | | | | ✓ | ✓ |
| REQ-VER-013 | Side-by-side comparison of two versions supported | No — out of component scope | | | | | |
| REQ-VER-014 | Version history accessible to Initiator, Owner, and Department Leads; Consumers excluded | Yes | | | ✓ | ✓ | ✓ |
| REQ-VER-015 | System supports retrieval of Artifacts by Release Package | No — Release Package component | | | | | |
| REQ-VER-016 | Release Package retrieval indicates lifecycle state per Artifact | No — Release Package component | | | | | |
| REQ-VER-017 | System supports retrieval of Approved Release Package contents | No — Release Package component | | | | | |
| REQ-VER-018 | Release Package retrieval scoped to actor access rights | No — Release Package component | | | | | |

### 1.9 AI Polish Cycle

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-POL-001 | Gate blocks AI Polishing → In Review until ≥1 complete cycle; complete = AI Review Sheet submitted + all Comments Accept/Rejected + artifact revised if any Accepted; zero-comment cycles valid | Yes | ✓ | ✓ | ✓ | ✓ | |
| REQ-POL-002 | AI Teammate evaluates Draft content; records zero or more quality improvement Comments on AI Review Sheet | Yes | ✓ | | | ✓ | ✓ |
| REQ-POL-003 | Owner records binary Accept/Reject response to each AI Review Sheet Comment; decision final | Yes | ✓ | | ✓ | ✓ | ✓ |
| REQ-POL-004 | AI Teammate produces revised Draft incorporating all Accepted Comments | Yes | ✓ | | ✓ | ✓ | |
| REQ-POL-005 | After each cycle: Owner chooses Initiate Another Cycle (stays in AI Polishing), Return to Draft (AI Polishing → Draft), or Submit for Human Review (AI Polishing → In Review; requires ≥1 cycle) | Yes | ✓ | ✓ | ✓ | ✓ | ✓ |
| REQ-POL-006 | AI Review Sheets carry no disposition vote | Yes | | | ✓ | ✓ | |
| REQ-POL-007 | AI Review Sheets not included in Review Package | Yes | | | ✓ | ✓ | |
| REQ-POL-008 | AI Teammate shall not accept or reject its own AI Review Sheet Comments | Yes | | | ✓ | ✓ | |
| REQ-POL-009 | All AI Polish Cycle activity recorded in audit log | Yes | | | | ✓ | |

### 1.10 Review Setup

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-REV-001 | Review instance created with unique review_id | No — Phase 3+ | | | | | |
| REQ-REV-002 | Review initiated by Owner assigning Reviewers and configuring approval policy | Yes | ✓ | | | ✓ | ✓ |
| REQ-REV-003 | Review records Initiator, Owner, Reviewer identities | No — Phase 3+ | | | | | |
| REQ-REV-004 | Designated Reviewers specified at time of review initiation | Yes | | | ✓ | ✓ | ✓ |
| REQ-REV-005 | At least one designated Reviewer required; zero-Reviewer review rejected | Yes | | | ✓ | ✓ | |
| REQ-REV-006 | AI Teammates shall not be designated as Reviewers | Yes | | | ✓ | ✓ | |
| REQ-REV-007 | Review Sheets collected from Reviewers concurrently | No — Phase 3+ | | | | | |
| REQ-REV-008 | Reviewer submits Review Sheet with Comments and vote | No — Phase 3+ | | | | | |
| REQ-REV-009 | Artifact in review is immutable | No — Phase 3+ | | | | | |
| REQ-REV-010 | Review Sheet content structured in JSONB format | No — Phase 3+ | | | | | |
| REQ-REV-012 | Artifact approved when all Reviewers approve | No — Phase 3+ | | | | | |
| REQ-REV-013 | Artifact submitted for re-review if threshold met | No — Phase 3+ | | | | | |
| REQ-REV-014 | Review sequence incremented and fresh review cycle initiated on same Artifact version (no new version record created) when re-review threshold met | No — Phase 3+ | | | | | |
| REQ-REV-015 | Artifact archived if rejection threshold met | No — Phase 3+ | | | | | |
| REQ-REV-016 | Department Lead may override review outcome | No — Phase 3+ | | | | | |
| REQ-REV-017 | Department Lead override authority for review outcome | No — Phase 3+ | | | | | |
| REQ-REV-018 | Department Lead overrides require justification | No — Phase 3+ | | | | | |
| REQ-REV-019 | Override authority restricted to scoped Department Leads | No — Phase 3+ | | | | | |
| REQ-REV-020 | System supports Unanimous and Majority approval aggregation policies | Yes | | | ✓ | ✓ | ✓ |
| REQ-REV-021 | Default approval policy is Unanimous | Yes | | | ✓ | ✓ | |
| REQ-REV-022 | Owner notified when all Reviewers approve | No — Phase 3+ | | | | | |
| REQ-REV-023 | Owner notified when re-review threshold reached | No — Phase 3+ | | | | | |
| REQ-REV-024 | Owner notified when rejection threshold reached | No — Phase 3+ | | | | | |
| REQ-REV-025 | ~~Removed — conflict detection is Owner responsibility, not system-enforced~~ | — | | | | | |
| REQ-REV-026 | Public/Internal Artifacts require User or Department Lead Owner | Yes | | | ✓ | ✓ | |
| REQ-REV-027 | Confidential Artifacts require Department Lead Owner | Yes | | | ✓ | ✓ | |
| REQ-REV-028 | Restricted Artifacts require Department Lead Owner (same cascade-authority scope as Confidential); no second approver | Yes | | | ✓ | ✓ | |
| REQ-REV-029 | System validates Owner and Reviewer permissions at review initiation | Yes | | | ✓ | ✓ | |
| REQ-REV-030 | Every approval, rejection, override recorded as event | No — Phase 3+ | | | | | |
| REQ-REV-031 | Rejection and override approvals require justification | No — Phase 3+ | | | | | |
| REQ-REV-032 | Artifacts with Comments-only Review Sheets optimized | No — Phase 3+ | | | | | |

### 1.11 Access Control

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-ACC-001 | Artifact access governed by actor category, persona, and Department scope | Yes | | | ✓ | ✓ | |
| REQ-ACC-002 | Restricted operations reserved for Department Leads | No — Access Control component | | | | | |
| REQ-ACC-003 | RBAC privilege assignment restricted to Administrators | Yes | | | ✓ | ✓ | |
| REQ-ACC-004 | Permissions defined per actor category and operation | Yes | | | ✓ | ✓ | |
| REQ-ACC-005 | Every Artifact access event recorded capturing: actor, category, persona, action, timestamp, IP, result | Yes | | | | ✓ | |
| REQ-ACC-006 | Denied access attempts logged; alert triggered after configurable consecutive failure threshold | Yes | | | ✓ | ✓ | |

### 1.12 Audit

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-AUD-001 | Artifact lifecycle state transitions immutably recorded via Outbox Pattern, co-committed | Yes | | | | ✓ | |
| REQ-AUD-002 | Audit records capture actor category and persona role | Yes | | | | ✓ | |
| REQ-AUD-003 | Department Lead overrides recorded with elevated severity | No — Phase 3+ | | | | | |
| REQ-AUD-004 | Audit records append-only | Yes | | | | ✓ | |
| REQ-AUD-005 | Audit records retained minimum 7 years | Yes | | | | ✓ | |
| REQ-AUD-006 | Audit trail provides complete state reconstruction | No — cross-component | | | | | |
| REQ-AUD-007 | Audit records include tamper detection via hash chain | No — Audit service | | | | | |
| REQ-AUD-008 | Audit records exportable in machine-readable format | No — Audit service | | | | | |
| REQ-AUD-009 | Audit record produced for all defined event types within component scope | Yes | | | | ✓ | |

### 1.13 Performance

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-PERF-001 | Artifact creation response time P95 ≤ 500 ms | Yes | | | | ✓ | |
| REQ-PERF-002 | Artifact state transition response time P95 ≤ 500 ms | Yes | | | | ✓ | |
| REQ-PERF-003 | Artifact list query (100 results) P95 ≤ 1,000 ms | Yes | | | | ✓ | |
| REQ-PERF-004 | Version history retrieval (10 versions) P95 ≤ 500 ms | Yes | | | | ✓ | |
| REQ-PERF-005 | Review queue load P95 ≤ 1,000 ms, P99 ≤ 2,000 ms | No — Phase 3+ | | | | | |
| REQ-PERF-006 | Reviewer feedback aggregation P95 ≤ 5,000 ms | No — Phase 3+ | | | | | |
| REQ-PERF-007 | Concurrent review sessions ≥ 10 simultaneous | No — Phase 3+ | | | | | |
| REQ-PERF-008 | RAG indexing after approval P95 ≤ 30 seconds | No — Phase 3+ | | | | | |
| REQ-PERF-009 | ~~Removed — conflict detection performance metric no longer applicable~~ | — | | | | | |

### 1.14 Release Package Consistency Check

| Req ID | Description | In Scope |
|---|---|:---:|
| REQ-RPCK-001 | Consistency Check triggered at approval | No — Phase 5 |
| REQ-RPCK-002 | Consistency check retrieves prior Approved Artifacts | No — Phase 5 |
| REQ-RPCK-003 | AI Teammate analyzes contradictions and extensions | No — Phase 5 |
| REQ-RPCK-004 | AI Teammate generates Consistency Report | No — Phase 5 |
| REQ-RPCK-005 | Consistency Check completes without findings if none | No — Phase 5 |
| REQ-RPCK-006 | Owner decides whether to apply consistency corrections | No — Phase 5 |
| REQ-RPCK-007 | Owner decides direct approval without re-review | No — Phase 5 |
| REQ-RPCK-008 | Owner decides corrections with re-review option | No — Phase 5 |
| REQ-RPCK-009 | Owner decides no action needed on findings | No — Phase 5 |

---

## 2. ALS-RP1-00016-REQ — Alongside Product Actor Requirements

### 2.1 AI Teammate Actor Constraints

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-ACT-001 | AI Teammate shall not serve as Initiator or Owner | Yes | | | ✓ | ✓ | |
| REQ-ACT-002 | AI Teammate shall not approve or reject decisions | Yes | | | ✓ | ✓ | |
| REQ-ACT-003 | AI Teammate content generation traceable to delegating human | Yes | | | | ✓ | |
| REQ-ACT-003a | All AI Polish Cycle activity by AI Teammate recorded in audit log via Outbox Pattern | Yes | | | | ✓ | |
| REQ-ACT-004 | User shall not perform restricted Artifact operations | Yes | | | ✓ | ✓ | |
| REQ-ACT-005 | User shall not be Owner of Confidential Artifacts | Yes | | | ✓ | ✓ | |
| REQ-ACT-006 | User shall not assign or revoke RBAC privileges | Yes | | | ✓ | | |
| REQ-ACT-007 | Department Lead authority strictly scoped to own Department | Yes | | | ✓ | ✓ | |
| REQ-ACT-008 | Department Lead shall not assign or revoke RBAC | Yes | | | ✓ | | |
| REQ-ACT-009 | Department Lead has read access to all Artifact states within Department | Yes | | | ✓ | ✓ | |
| REQ-ACT-010 | Administrator role does not grant restricted operations on Artifacts | Yes | | | ✓ | | |
| REQ-ACT-011 | Administrator cannot create, edit, or approve Artifacts | Yes | | | ✓ | | |
| REQ-ACT-012 | Department Lead cannot instantiate without rp_blueprint_access record | No — Release Package component | | | | | |

### 2.2 Persona Requirements

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-PERS-002 | Initiator shall be a human actor | Yes | | | ✓ | ✓ | |
| REQ-PERS-003 | Initiator may designate themselves as Owner | Yes | | | ✓ | ✓ | ✓ |
| REQ-PERS-004 | Reviewer shall not modify Artifact content directly while In Review | No — Phase 3+ | | | | | |
| REQ-PERS-005 | Reviewer assignments modifiable by Owner or Department Lead | No — Phase 3+ | | | | | |
| REQ-PERS-009a | Restricted Artifact Owner defines Allowed Users list before submission (in AI Polishing state, before assigning Reviewers) | Yes | | | ✓ | ✓ | ✓ |
| REQ-PERS-006 | AI Teammate shall not be assigned as Reviewer | Yes | | | ✓ | ✓ | |
| REQ-PERS-007 | Owner shall be a human actor | Yes | | | ✓ | ✓ | |
| REQ-PERS-008 | Confidential Artifact Owner must be Department Lead | Yes | | | ✓ | ✓ | |
| REQ-PERS-009 | Restricted Artifact Owner must be a Department Lead (same cascade-authority scope as Confidential); no second approver | Yes | | | ✓ | ✓ | |
| REQ-PERS-010 | Owner engages Reviewer on Modified/Refused Comment | No — Phase 3+ | | | | | |
| REQ-PERS-011 | Owner seeks clarification on unclear Comments | No — Phase 3+ | | | | | |
| REQ-PERS-012 | Consumer accesses only Approved Artifacts | No — Phase 3+ | | | | | |
| REQ-PERS-013 | Consumer cannot access Draft or In Review Artifacts | No — Phase 3+ | | | | | |
| REQ-PERS-014 | Confidential Artifact access scoped to ancestor Departments | No — Access Control component | | | | | |
| REQ-PERS-015 | Restricted Artifact access requires explicit scope grant | No — Access Control component | | | | | |
| REQ-PERS-016 | Release Package Owner maintains Department Lead designation | No — Release Package component | | | | | |
| REQ-PERS-017 | AI Teammate shall not be Release Package Owner | No — Release Package component | | | | | |
| REQ-PERS-018 | Department Lead cannot instantiate without access record | No — Release Package component | | | | | |
| REQ-PERS-019 | Release Package Owner recipient of Consistency Reports | No — Phase 5 | | | | | |
| REQ-PERS-020 | Release Package cannot transition Complete with open items | No — Phase 6 | | | | | |

---

## 3. ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements

> All requirements in this document govern the **human Reviewer Review Sheet** lifecycle, which belongs to the human review cycle (Phase 3+). None are in scope for the Artifact Creation and Update component.
> The AI Polish Cycle uses AI Review Sheets, which are governed by REQ-POL-001 to REQ-POL-009 (ALS-RP1-00015-REQ).

| Req ID | Description | In Scope |
|---|---|:---:|
| REQ-RS-001 | System creates one Review Sheet per designated Reviewer | No — Phase 3+ |
| REQ-RS-002 | Review Sheet contains zero or more individual Comments | No — Phase 3+ |
| REQ-RS-003 | Review Sheet records Reviewer overall disposition vote | No — Phase 3+ |
| REQ-RS-004 | Request Re-Review and Rejected require at least one Comment | No — Phase 3+ |
| REQ-RS-005 | Submitting Review Sheet immutabilizes Comments and vote | No — Phase 3+ |
| REQ-RS-006 | Review Sheet access governed by actor role | No — Phase 3+ |
| REQ-RS-007 | Reviewer is sole author of their Review Sheet | No — Phase 3+ |
| REQ-RS-008 | Owner is sole actor permitted to record Comment Dispositions | No — Phase 3+ |
| REQ-RS-009 | Review Sheets automatically closed at review cycle end | No — Phase 3+ |
| REQ-RS-010 | Owner records final Comment Disposition for every Comment | No — Phase 3+ |
| REQ-RS-011 | System prevents final approval until all Comments dispositioned | No — Phase 3+ |
| REQ-RS-012 | Review Sheet with no Comments disposition is Approved | No — Phase 3+ |
| REQ-RS-013 | Only Owner permitted to record Comment Dispositions | No — Phase 3+ |
| REQ-RS-015 | Modified or Refused Comment requires Comment Discussion | No — Phase 3+ |
| REQ-RS-016 | Comment Discussion recorded as append-only chat thread | No — Phase 3+ |
| REQ-RS-017 | Owner drives Comment Discussion to consensus and resolution | No — Phase 3+ |
| REQ-RS-018 | Comment Discussions do not trigger Artifact state transition | No — Phase 3+ |
| REQ-RS-019 | Final Comment Dispositions immutable once recorded | No — Phase 3+ |

---

## 4. ALS-RP1-00019-REQ — Alongside Artifact Access Control Requirements

### 4.1 Artifact Scope

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-SCOPE-001 | Artifact belongs to producing Department for access control purposes | Yes | | | ✓ | ✓ | |

### 4.2 Sensitivity Classification

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-SENS-001 | Every Artifact carries exactly one sensitivity classification | Yes | | | ✓ | ✓ | ✓ |
| REQ-SENS-002 | Sensitivity classification assigned at creation time | Yes | | | ✓ | ✓ | ✓ |
| REQ-SENS-003 | Sensitivity immutable during In Review and Approved states | Yes | | ✓ | ✓ | ✓ | |
| REQ-SENS-004 | Default classification resolved by priority cascade | Yes | | | ✓ | ✓ | |
| REQ-SENS-005 | Artifact Workflow defines default_sensitivity_classification | Yes | | | ✓ | ✓ | |
| REQ-SENS-006 | Template changes do not affect already-created Artifact classifications | Yes | | | ✓ | ✓ | |
| REQ-SENS-007 | Sensitivity classification change reserved for Department Lead | Yes | | | ✓ | ✓ | ✓ |
| REQ-SENS-008 | Sensitivity downgrade requires additional written justification | Yes | | | ✓ | ✓ | ✓ |
| REQ-SENS-009 | Classification change triggers access re-evaluation | Yes | | | ✓ | ✓ | |

### 4.3 Ownership

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-OWN-001 | Owner must be human member of Artifact Department | Yes | | | ✓ | ✓ | |
| REQ-OWN-002 | Public/Internal Artifacts Owner can be User or Department Lead | Yes | | | ✓ | ✓ | |
| REQ-OWN-003 | Confidential Artifact Owner must be Department Lead | Yes | | | ✓ | ✓ | |
| REQ-OWN-004 | Restricted Artifact Owner must be a Department Lead with cascade-authority scope encompassing the Artifact's Department; same rules as Confidential; no second approver | Yes | | | ✓ | ✓ | |
| REQ-OWN-005 | Owner revocation flagged for Confidential/Restricted Artifacts | Yes | | | ✓ | ✓ | |

### 4.4 Persona

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-PERS-002 | Initiator shall be a human actor and member of the Artifact's Department | Yes | | | ✓ | ✓ | |
| REQ-PERS-003 | Initiator may designate themselves as Artifact Owner | Yes | | | ✓ | ✓ | ✓ |
| REQ-PERS-006 | AI Teammate shall not be assigned as Reviewer | Yes | | | ✓ | ✓ | |
| REQ-PERS-006a | Reviewer must be Department member or cross-department designee explicitly selected by Owner | Yes | | | ✓ | ✓ | ✓ |
| REQ-PERS-007 | Owner shall be a human actor | Yes | | | ✓ | ✓ | |
| REQ-PERS-009 | Restricted Artifact Owner must be a Department Lead with cascade-authority scope; no second approver | Yes | | | ✓ | ✓ | |
| REQ-PERS-009a | Restricted Artifact Owner defines Allowed Users list before review submission | Yes | | | ✓ | ✓ | ✓ |
| REQ-PERS-009b | Actor may hold Owner persona on multiple Artifacts simultaneously | Yes | | | ✓ | ✓ | |
| REQ-PERS-012 | Consumer accesses only Approved Artifacts | No — Phase 3+ | | | | | |
| REQ-PERS-013 | Consumer cannot access Draft, AI Polishing, or In Review Artifacts | No — Phase 3+ | | | | | |

### 4.5 Access Rules

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-ACC-001 | Public/Internal Artifact access scoped to appropriate Tenant members | Yes | | | ✓ | ✓ | |
| REQ-ACC-002 | Confidential Artifact access scoped to Department and ancestors | Yes | | | ✓ | ✓ | |
| REQ-ACC-003 | Restricted Artifact access requires explicit grant | Yes | | | ✓ | ✓ | |
| REQ-ACC-004 | Consumer access rules enforced via row-level security | No — Phase 3+ | | | | | |
| REQ-ACC-005 | Review Sheets never accessible to Consumers | No — Phase 3+ | | | | | |

### 4.6 Access Grants (Restricted Artifacts)

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-GRANT-001 | Restricted Artifact access requires explicit grant by Department Lead | Yes | | | ✓ | ✓ | ✓ |
| REQ-GRANT-002 | Access grant records authorization details and metadata | Yes | | | | ✓ | |
| REQ-GRANT-003 | Default access grant reauthorization interval 90 days | Yes | | | ✓ | ✓ | |
| REQ-GRANT-004 | Access revoked automatically upon grant expiry | Yes | | | ✓ | ✓ | |
| REQ-GRANT-005 | Department Lead may revoke active access grant at any time | Yes | | | ✓ | ✓ | ✓ |
| REQ-GRANT-006 | Expired or revoked grant does not automatically renew | Yes | | | ✓ | ✓ | |
| REQ-GRANT-007 | Single actor holds one active grant per Restricted Artifact | Yes | | | ✓ | ✓ | |

### 4.7 Department Lead Privileges

| Req ID | Description | In Scope | AD | SM | DT | OC | API |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| REQ-DL-001 | Department Lead is the sole actor permitted to change Artifact sensitivity classification, in any lifecycle state | Yes | ✓ | | ✓ | ✓ | ✓ |
| REQ-DL-002 | Department Lead may archive Approved or exceptional In Review Artifact | No — Phase 3+ | | | | | |
| REQ-DL-003 | Department Lead may restore Archived Artifact to Draft | No — Phase 3+ | | | | | |
| REQ-DL-004 | Department Lead may override review outcome | No — Phase 3+ | | | | | |
| REQ-DL-005 | Department Lead may reassign Artifact Owner during review | No — Phase 3+ | | | | | |
| REQ-DL-006 | Department Lead may add, remove, or replace Reviewers | Yes — review setup | | | ✓ | ✓ | ✓ |
| REQ-DL-007 | Department Lead authorizes access to Restricted Artifacts | Yes | | | ✓ | ✓ | ✓ |
| REQ-DL-008 | Department Lead may override Consistency Review gate | No — Phase 5 | | | | | |

### 4.8 Release Package Blueprint Access

| Req ID | Description | In Scope |
|---|---|:---:|
| REQ-RPTA-001 | Administrator exclusively grants Release Package Blueprint access | No — Release Package component |
| REQ-RPTA-002 | RP Blueprint access binds one blueprint to one Department Lead | No — Release Package component |
| REQ-RPTA-003 | Department Lead instantiates only with active rp_blueprint_access | No — Release Package component |
| REQ-RPTA-004 | RP Blueprint access only granted to Department Lead designees | No — Release Package component |
| REQ-RPTA-005 | Administrator may revoke rp_blueprint_access at any time | No — Release Package component |
| REQ-RPTA-006 | Department Lead designation revocation cascades access revocation | No — Release Package component |
| REQ-RPTA-007 | RP Blueprint access maintains full historical grant record | No — Release Package component |

---

## 5. Coverage Summary

| Design Document | In-Scope Requirements Covered |
|---|---|
| ALS-RP1-11002-SDD — Activity Diagrams | REQ-ART-029, REQ-TRN-001, REQ-VER-002, REQ-VER-008, REQ-POL-001–005, REQ-REV-002, REQ-DL-001 |
| ALS-RP1-11003-SDD — State Machine Specification | REQ-TRN-001, REQ-TRN-010, REQ-TRN-011, REQ-TRN-015, REQ-POL-001, REQ-SENS-003 |
| ALS-RP1-11004-SDD — Decision Tables | REQ-ART-002–009, REQ-ART-011–012, REQ-ART-015–016, REQ-ART-021–022, REQ-ART-030, REQ-TRN-003, REQ-TRN-005, REQ-TRN-010–011, REQ-TRN-015–017, REQ-STR-003, REQ-STR-009–010, REQ-VER-005, REQ-VER-008–009, REQ-VER-014, REQ-POL-003–008, REQ-REV-004–006, REQ-REV-020–021, REQ-REV-026–029, REQ-ACC-001, REQ-ACC-003–004, REQ-ACC-006, REQ-ACT-001–011, REQ-PERS-001–004, REQ-PERS-006–008, REQ-SENS-001–009, REQ-OWN-001–005, REQ-GRANT-003–004, REQ-GRANT-006–007, REQ-DL-001, REQ-DL-006–007 |
| ALS-RP1-11005-SDD — Operation Contracts | All in-scope requirements (primary coverage document) |
| ALS-RP1-11006-APIDOC — API | REQ-ART-001, REQ-ART-002–009, REQ-ART-011, REQ-ART-014–015, REQ-ART-021–022, REQ-ART-028, REQ-STR-009, REQ-TRN-001, REQ-VER-004, REQ-VER-012, REQ-VER-014, REQ-POL-002–003, REQ-POL-005, REQ-REV-002, REQ-REV-004, REQ-REV-020, REQ-PERS-002–003, REQ-PERS-004a, REQ-PERS-006, REQ-PERS-008, REQ-SENS-001–002, REQ-SENS-007–008, REQ-GRANT-001, REQ-GRANT-005, REQ-DL-001, REQ-DL-006–007 |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
