# Artifact Review — Requirement Traceability Matrix

**Document ID:** ALS-RP1-12001-RTM
**Version:** 1.0.0
**Status:** Draft
**Date:** 2026-04-15
**Audience:** Engineering, Architecture, QA

**Related Documents:**
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements
- ALS-RP1-12002-SDD — Artifact Review Behavioral Design
- ALS-RP1-12003-SDD — Artifact Review State Machine Specification (TBD)
- ALS-RP1-12004-SDD — Artifact Review Decision Tables (TBD)
- ALS-RP1-12005-SDD — Artifact Review Operation Contracts (TBD)
- ALS-RP1-12006-SDD — Artifact Review API and Schema Design (TBD)
- ALS-RP1-10003-SM — Artifact State Machine Specification (parent workflow reference)
- ALS-RP1-10004-DT — Artifact Workflow Decision Tables (parent workflow reference)

> **Purpose**
> This matrix traces every in-scope requirement to the design artifacts, operations, FSM transitions,
> and tests that fulfil it. In-scope requirements are those from ALS-RP1-00015-REQ §8 and
> ALS-RP1-00017-REQ §2–3 that fall within the Artifact Review component boundary:
> **Phase 3 — Review & Comment Disposition** and **Phase 4 — Evaluate Votes & Decide**.
> Out-of-scope requirements (review initiation, access control, audit, AI Polish Cycle) are listed in §3.
> A requirement with no Design entry is a gap and constitutes a defect.
> A design element with no requirement reference is gold-plating and must be reviewed for removal.

---

## Table of Contents

1. [Traceability Matrix](#1-traceability-matrix)
2. [Coverage Summary](#2-coverage-summary)
3. [Untraced Requirements](#3-untraced-requirements)
4. [Untraced Design Elements](#4-untraced-design-elements)

---

## 1. Traceability Matrix

### 1.1 Phase 3 — Review & Comment Disposition

| Requirement ID | Requirement Summary | Design Artifact(s) | Operation(s) | FSM Transition(s) | Decision Table(s) | Test Case(s) |
|---|---|---|---|---|---|---|
| REQ-REV-007 | Concurrent (parallel) Review Sheet collection from all designated Reviewers | ALS-RP1-12002-SDD [A2] — Fork per Reviewer | TBD | — | — | TBD |
| REQ-REV-008 | Disposition vote types and semantics: Approved / Request Re-Review / Rejected | ALS-RP1-12002-SDD [A2] — Record Disposition Vote | TBD | — | — | TBD |
| REQ-REV-009 | Artifact content immutable while in `In Review` state | ALS-RP1-12002-SDD [A2] — Phase pre-condition note | TBD | — | — | TBD |
| REQ-REV-010 | Review Sheet Comments structured as JSONB to support AI-assisted incorporation | ALS-RP1-12002-SDD [A2] — Record Comments | TBD | — | — | TBD |
| REQ-REV-013 | Owner notified on each sheet submission; Comment Disposition may begin immediately without waiting for all Reviewers | ALS-RP1-12002-SDD [A2] — Owner notification note | TBD | — | — | TBD |
| REQ-RS-001 | System creates exactly one Review Sheet per designated Reviewer when Artifact enters `In Review` | ALS-RP1-12002-SDD [A2] — Create Review Sheet | TBD | — | — | TBD |
| REQ-RS-002 | Review Sheet contains zero or more Comments; each Comment has optional location reference and descriptive text | ALS-RP1-12002-SDD [A2] — Record Comments | TBD | — | — | TBD |
| REQ-RS-003 | Disposition vote (Approved / Request Re-Review / Rejected) is mandatory before sheet is submittable | ALS-RP1-12002-SDD [A2] — Record Disposition Vote | TBD | — | — | TBD |
| REQ-RS-004 | Non-Approved disposition vote requires at least one Comment; system prevents submission without it | ALS-RP1-12002-SDD [A2] — Record Disposition Vote | TBD | — | — | TBD |
| REQ-RS-005-a | Comments and disposition vote become immutable on submission; no correction path exists | ALS-RP1-12002-SDD [A2] — Submit Review Sheet | TBD | — | — | TBD |
| REQ-RS-005-b | Comment Discussions may be appended to submitted Comments while Artifact remains `In Review` | ALS-RP1-12002-SDD [A2] — Comment Discussion | TBD | — | — | TBD |
| REQ-RS-005-c | Review Sheet closed when Artifact exits `In Review` state (any outcome) | ALS-RP1-12002-SDD [A3] — Close all Review Sheets | TBD | T-03 · T-04 · T-05 · T-06 · T-07 | — | TBD |
| REQ-RS-007 | Reviewer is sole author of their Review Sheet; no other actor may author or submit on their behalf | ALS-RP1-12002-SDD [A2] — Reviewer lane constraint | TBD | — | — | TBD |
| REQ-RS-008 | Owner is the sole actor permitted to record Comment Dispositions; no authoring rights on Comments | ALS-RP1-12002-SDD [A2] — Owner lane — Process Comment | TBD | — | — | TBD |
| REQ-RS-009 | System auto-closes all Review Sheets and consolidates them into the Review Package at cycle completion | ALS-RP1-12002-SDD [A3] — Close all Review Sheets | TBD | — | — | TBD |
| REQ-RS-010 | Owner disposes each Comment via one of two paths: Direct Acceptance or Comment Discussion | ALS-RP1-12002-SDD [A2] — Process Comment (branch) | TBD | — | — | TBD |
| REQ-RS-010-a | Direct Acceptance: Owner records `Accepted` immediately without initiating a Discussion | ALS-RP1-12002-SDD [A2] — Accept Comment | TBD | — | — | TBD |
| REQ-RS-010-b | Comment Discussion: Owner initiates Discussion before recording `Modified` or `Refused` | ALS-RP1-12002-SDD [A2] — Initiate Comment Discussion | TBD | — | — | TBD |
| REQ-RS-011 | AND-gate: no final approval decision until (a) all Review Sheets submitted AND (b) all Comments disposed | ALS-RP1-12002-SDD [A2] — AND-gate end-fork note | TBD | — | — | TBD |
| REQ-RS-012 | Empty Review Sheet (no Comments) always has `Approved` disposition; no Comment Disposition processing required | ALS-RP1-12002-SDD [A2] — AND-gate note | TBD | — | — | TBD |
| REQ-RS-013 | Only the Owner records Comment Dispositions; no other actor may set or override a disposition | ALS-RP1-12002-SDD [A2] — Owner lane constraint | TBD | — | — | TBD |
| REQ-RS-015 | Discussion required before `Modified` or `Refused` disposition; no silent disregard of Comments | ALS-RP1-12002-SDD [A2] — Initiate Comment Discussion | TBD | — | — | TBD |
| REQ-RS-016 | Comment Discussion is an append-only chat thread; entries are immutable once posted | ALS-RP1-12002-SDD [A2] — Comment Discussion note | TBD | — | — | TBD |
| REQ-RS-017 | Reviewer notified of Discussion entries and participates in reaching resolution | ALS-RP1-12002-SDD [A2] — Reviewer Participate lane | TBD | — | — | TBD |
| REQ-RS-018 | Comment Discussion does not trigger a state transition on the Artifact under review | ALS-RP1-12002-SDD [A2] — Comment Discussion note | TBD | — | — | TBD |
| REQ-RS-019 | Final Comment Dispositions are immutable once recorded | ALS-RP1-12002-SDD [A2] — AND-gate note | TBD | — | — | TBD |
| REQ-REV-025 | Conflicting Comments across Review Sheets flagged with `Conflict` status; Owner must resolve before final approval decision | ALS-RP1-12002-SDD [A2] — Process Comment (conflict note) | TBD | — | TBD | TBD |

### 1.2 Phase 4 — Evaluate Votes & Decide

| Requirement ID | Requirement Summary | Design Artifact(s) | Operation(s) | FSM Transition(s) | Decision Table(s) | Test Case(s) |
|---|---|---|---|---|---|---|
| REQ-REV-020 | Two approval aggregation policies: Unanimous (all must Approve) and Majority (>50%) | ALS-RP1-12002-SDD [A3] — Evaluate Votes note | TBD | — | DT-03 · DT-04 | TBD |
| REQ-REV-021 | Default approval aggregation policy is Unanimous | ALS-RP1-12002-SDD [A3] — Evaluate Votes note | TBD | — | DT-03 · DT-04 | TBD |
| REQ-REV-022 | System notifies Owner when all Reviewers have approved and Comment Disposition may begin | ALS-RP1-12002-SDD [A3] — Evaluate Votes note | TBD | — | DT-03 | TBD |
| REQ-REV-023 | System notifies Owner when re-review threshold is reached | ALS-RP1-12002-SDD [A3] — Evaluate Votes note | TBD | — | DT-04 | TBD |
| REQ-REV-024 | System notifies Owner when rejection threshold is reached | ALS-RP1-12002-SDD [A3] — Evaluate Votes note | TBD | — | DT-04 | TBD |
| REQ-REV-016 | Impasse: mixed votes satisfy no threshold; system notifies Owner and flags review cycle as blocked | ALS-RP1-12002-SDD [A3] — Impasse branch | TBD | — | DT-03 · DT-04 | TBD |
| REQ-REV-016a | Owner first attempts to resolve impasse through discussion with blocking Reviewers | ALS-RP1-12002-SDD [A3] — Impasse branch | TBD | — | — | TBD |
| REQ-REV-016b | If Owner cannot resolve impasse, escalates to Department Lead for binding decision | ALS-RP1-12002-SDD [A3] — Escalate to Department Lead | TBD | — | — | TBD |
| REQ-REV-017 | Department Lead may override review outcome at any time while Artifact is `In Review` | ALS-RP1-12002-SDD [A3] — DL Override | TBD | T-06 · T-07 | — | TBD |
| REQ-REV-018 | DL override requires mandatory written justification; flagged in audit log with elevated priority | ALS-RP1-12002-SDD [A3] — DL Override note | TBD | — | — | TBD |
| REQ-REV-019 | Override authority restricted to DLs of Artifact's Department or direct ancestor Departments | ALS-RP1-12002-SDD [A3] — DL Override note | TBD | — | — | TBD |
| REQ-TRN-002a | Review Package created and archived BEFORE any lifecycle state transition at end of review cycle | ALS-RP1-12002-SDD [A3] — Create Review Package (pre-branch) | TBD | — | — | TBD |
| REQ-RS-STR-001 | Review Package contains: Artifact version under review, all Review Sheets, all Comment Discussions | ALS-RP1-12002-SDD [A3] — Create Review Package | TBD | — | — | TBD |
| REQ-RS-STR-002 | Review Package archived immediately upon creation; no modification permitted after archival | ALS-RP1-12002-SDD [A3] — Create Review Package | TBD | — | — | TBD |
| REQ-RS-STR-003 | Reference to Review Package recorded in metadata of Artifact produced from the completed cycle | ALS-RP1-12002-SDD [A3] — Create Review Package note | TBD | — | — | TBD |
| REQ-REV-012 | Approval condition: all designated Reviewers submitted `Approved` disposition (Unanimous) or >50% (Majority) | ALS-RP1-12002-SDD [A3] — Approval threshold branch | TBD | T-03 · T-04 | DT-03 | TBD |
| REQ-REV-012-a | No-changes path: Owner publishes Artifact as-is; Artifact enters Consistency Review | ALS-RP1-12002-SDD [A3] — No changes branch (T-03) | TBD | T-03 | DT-03 | TBD |
| REQ-REV-012-b | Apply-changes path: new revision incorporating all Accepted and Modified Comments created; enters Consistency Review | ALS-RP1-12002-SDD [A3] — Apply changes branch (T-04) | TBD | T-04 | DT-03 | TBD |
| REQ-REV-014 | Re-review: new revision incorporating all Accepted and Modified Comment Dispositions created; fresh review cycle with Re-Review Reviewers only | ALS-RP1-12002-SDD [A3] — Re-Review branch | TBD | T-05 | DT-04 | TBD |
| REQ-REV-015 | Rejection: Artifact automatically transitions to `Archived`; content preserved in Review Package | ALS-RP1-12002-SDD [A3] — Rejection branch | TBD | T-06 | DT-04 | TBD |

> **Column definitions:**
> - **Requirement ID** — Identifier from ALS-RP1-00015-REQ or ALS-RP1-00017-REQ.
> - **Design Artifact(s)** — Document ID and diagram section that specifies how the requirement is fulfilled.
> - **Operation(s)** — OP-XX references in ALS-RP1-12005-SDD (Operation Contracts) that implement the requirement. Populated when OC is authored.
> - **FSM Transition(s)** — T-XX references from ALS-RP1-10003-SM that enforce the requirement. T-03 = In Review → Consistency Review (as-is); T-04 = In Review → Consistency Review (revised); T-05 = Re-review (new version); T-06 = DL Override Approve; T-07 = DL Override Reject → Archived.
> - **Decision Table(s)** — DT-XX references in ALS-RP1-10004-DT whose logic encodes the requirement rule. DT-03 = approval threshold evaluation; DT-04 = re-review / rejection threshold evaluation.
> - **Test Case(s)** — Test case identifiers in the Test Plan. Populated when Test Plan is authored.
> - `—` means the requirement is fulfilled through a different mechanism (narrative or structural constraint rather than a specific transition, table, or operation).

---

## 2. Coverage Summary

| Category | Total | Covered | Uncovered |
|---|---|---|---|
| Requirements → Design | 47 | 47 | 0 |
| Requirements → Tests | 47 | 0 | 47 |
| Operations → Requirements | TBD | TBD | TBD |
| FSM Transitions → Requirements | TBD | TBD | TBD |

> **Notes:**
> - All 47 in-scope requirements are covered by the Behavioral Design (ALS-RP1-12002-SDD).
> - Test coverage is 0/47 because the Test Plan has not yet been authored. This must be remediated before sprint completion.
> - Operation and FSM coverage will be updated once ALS-RP1-12005-SDD (Operation Contracts) is authored and transitions are formally mapped.

---

## 3. Untraced Requirements

Requirements from ALS-RP1-00015-REQ and ALS-RP1-00017-REQ that are explicitly **out of scope** for the Artifact Review component (ALS-RP1-12000). Scope boundary: this component owns Phase 3 and Phase 4 only.

| Requirement ID | Requirement Summary | Disposition | Notes |
|---|---|---|---|
| REQ-REV-001 | Review instance created when Artifact enters `In Review` | Out of Scope | Review initiation — ALS-RP1-11000 (Artifact Creation & Update) scope |
| REQ-REV-002 | Review initiated by Owner; Owner assigns Reviewers and configures approval policy | Out of Scope | Review initiation — ALS-RP1-11000 scope |
| REQ-REV-003 | Review records Initiator, Owner, and Reviewer identities | Out of Scope | Review initiation — ALS-RP1-11000 scope |
| REQ-REV-004 | Designated Reviewers specified at initiation; auto-assigned on re-review; Owner may modify while In Review | Out of Scope | Review initiation and Reviewer management — ALS-RP1-11000 scope |
| REQ-REV-005 | At least one designated Reviewer required; zero-Reviewer review rejected | Out of Scope | Review initiation validation — ALS-RP1-11000 scope |
| REQ-REV-006 | AI Teammates shall not be designated as Reviewers | Out of Scope | Review initiation validation — ALS-RP1-11000 scope |
| REQ-REV-026 | Access control: Public/Internal Artifacts require Owner to be User or Department Lead | Out of Scope | Access control enforcement — ALS-RP1-12005-SDD (Operation Contracts) scope |
| REQ-REV-027 | Access control: Confidential Artifacts require Owner to be a Department Lead | Out of Scope | Access control enforcement — ALS-RP1-12005-SDD scope |
| REQ-REV-028 | Access control: Restricted Artifacts require dual approval (Owner + second Department Lead) | Out of Scope | Access control enforcement — ALS-RP1-12005-SDD scope |
| REQ-REV-029 | System validates Owner and Reviewer eligibility at review initiation time | Out of Scope | Initiation-time validation — ALS-RP1-11000 scope |
| REQ-REV-030 | Every approval/rejection/override action recorded as an immutable Approval Event | Out of Scope | Audit event recording — cross-cutting, enforced via Outbox Pattern in all operations |
| REQ-REV-031 | Justification mandatory for rejection and DL override decisions | Out of Scope | Enforcement point — ALS-RP1-12005-SDD scope |
| REQ-REV-032 | Review Sheets with no Comments should not trigger AI content regeneration | Out of Scope | AI optimization hint — ALS-RP1-11000 / AI Teammate scope |
| REQ-RS-006 / REQ-RS-006-a/b/c | Review Sheet access rules per actor category (Reviewer, Owner, Initiator) | Out of Scope | Access control — ALS-RP1-12005-SDD scope |
| REQ-RS-ACC-001 | Access control permission table per actor category for all Review Sheet operations | Out of Scope | Access control — ALS-RP1-12005-SDD scope |
| REQ-RS-AUD-001 | Audit record: Review Sheet created | Out of Scope | Audit — Outbox Pattern / Audit & Compliance service |
| REQ-RS-AUD-002 | Audit record: Review Sheet submitted | Out of Scope | Audit — Outbox Pattern / Audit & Compliance service |
| REQ-RS-AUD-003 | Audit record: Review Sheet closed | Out of Scope | Audit — Outbox Pattern / Audit & Compliance service |
| REQ-RS-PERF-001 | Review Sheet creation: P95 ≤ 500ms | Out of Scope | Performance — enforced at infrastructure/API layer |
| REQ-RS-PERF-002 | Review Sheet submission: P95 ≤ 500ms | Out of Scope | Performance — enforced at infrastructure/API layer |
| REQ-RS-PERF-003 | Comment Disposition recording: P95 ≤ 500ms | Out of Scope | Performance — enforced at infrastructure/API layer |
| REQ-RS-PERF-004 | Load all Review Sheets for a review instance: P95 ≤ 1,000ms | Out of Scope | Performance — enforced at infrastructure/API layer |
| REQ-RS-AI-001 through REQ-RS-AI-008 | AI Review Sheet lifecycle (creation, Comments, Owner Accept/Reject, exclusion from Review Package) | Out of Scope | AI Polish Cycle — ALS-RP1-11000 scope; precedes human review |
| REQ-POL-001 through REQ-POL-009 | AI Pre-Review Polish Cycle requirements | Out of Scope | AI Polish Cycle — ALS-RP1-11000 scope |

---

## 4. Untraced Design Elements

No design elements in ALS-RP1-12002-SDD [A1], [A2], or [A3] are currently untraced to requirements. All diagram steps, decisions, and notes are anchored to at least one in-scope requirement from §1.

> This section must be revisited once the following documents are authored:
> - ALS-RP1-12004-SDD (Decision Tables) — verify each DT row has a requirement anchor
> - ALS-RP1-12005-SDD (Operation Contracts) — verify each OP-XX maps to at least one requirement
> - ALS-RP1-12006-SDD (API Specification) — verify each endpoint is required by at least one OP-XX
>
> Any operation, decision table row, or API endpoint without a requirement traceability link must be
> justified here or flagged for removal.

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| | | |
| | | |
