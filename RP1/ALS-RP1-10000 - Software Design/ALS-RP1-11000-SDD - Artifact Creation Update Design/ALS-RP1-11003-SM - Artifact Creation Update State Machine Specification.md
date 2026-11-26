# Artifact Creation and Update — State Machine Specification

**Document ID:** ALS-RP1-11003-SDD  
**Version:** 1.0.0  
**Status:** Draft  
**Date:** 2026-04-14  
**Audience:** Engineering, Architecture  

**Related Documents:**
- ALS-RP1-00005-DATA — Alongside Data Model
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements
- ALS-RP1-11001-REQ — Artifact Creation Update Requirements
- ALS-RP1-11002-SDD — Artifact Creation Update Activity Diagrams
- ALS-RP1-11004-SDD — Artifact Creation Update Decision Tables
- ALS-RP1-11005-SDD — Artifact Creation Update Operation Contracts
- ALS-RP1-90011-STD — Activity Specification Standard for Code Generation
- ALS-RP1-10003-SDD — Artifact State Machine Specification *(full FSM source)*

> **Layer 2 — State Machine Specification (Component Scope)**
> This document is Layer 2 of the five-layer specification defined in ALS-RP1-90011-STD, scoped
> to the **Artifact Creation and Update** component. It provides explicit FSM transition tables for
> every entity with lifecycle state in Phases 1, 2, and 2b of the Artifact workflow. The Artifact
> FSM is reproduced here for the transitions relevant to this component (T-01 and T-02 only). The
> complete multi-phase FSM is specified in ALS-RP1-10003-SDD.
>
> Every `(current_state × event)` pair is enumerated. Pairs not listed are illegal transitions and
> must return HTTP 409 Conflict.

---

## Table of Contents

1. [Entity Overview](#1-entity-overview)
2. [Artifact FSM — Creation Phase (T-01)](#2-artifact-fsm--creation-phase-t-01)
3. [Artifact FSM — Review Setup Exit (T-02)](#3-artifact-fsm--review-setup-exit-t-02)
4. [AI Polish Cycle FSM](#4-ai-polish-cycle-fsm)
5. [AI Review Sheet FSM](#5-ai-review-sheet-fsm)
6. [AI Review Sheet Comment FSM](#6-ai-review-sheet-comment-fsm)
7. [Cross-Entity Invariants](#7-cross-entity-invariants)

---

## 1. Entity Overview

| Entity | Table | State Column | States Within This Component |
|---|---|---|---|
| Artifact | `artifact` | `lifecycle_state` | **Draft** (primary); In Review (exit state after T-02) |
| AI Polish Cycle | `ai_polish_cycle` | `status` | Active, Awaiting Owner Review, Completed |
| AI Review Sheet | `ai_review_sheet` | `is_submitted` | Open (false), Submitted (true) |
| AI Review Sheet Comment | `ai_review_sheet_comment` | `decision` | Undecided (NULL), Accepted, Rejected |

All state transitions are atomic within a single PostgreSQL transaction. No partial transitions are permitted. If any DB write in the action set fails, the entire transaction is rolled back and the entity remains in its prior state.

---

## 2. Artifact FSM — Creation Phase (T-01)

### 2.1 State Definition: Draft

| State | `lifecycle_state` | Meaning |
|---|---|---|
| **Draft** | `'Draft'` | Artifact created by workflow execution; AI Polish Cycle in progress or complete; not yet submitted for human review. Content is mutable. Not visible to Consumers. Not RAG-indexed. |

### 2.2 T-01 Transition Table

| # | Current State | Event | Actor | Guard | DB Actions | Kafka Event | Next State | REQ |
|---|---|---|---|---|---|---|---|---|
| T-01 | — | `blueprint_step_execution_completed` | System (AI Teammate) | `rp_execution.status = 'Running'`; `release_package.status IN ('Draft', 'In Progress')`; `ai_teammate` exists and is active; `content_object_key` references a valid MinIO object; `initiator_id` and `owner_user_id` resolved and eligible (DT-01) | `INSERT artifact` (lifecycle_state='Draft', release_package_id, sensitivity_classification, ai_teammate_id); `INSERT artifact_version` (version_number=1, is_current=true, creator_actor_category='AI Teammate'); `INSERT artifact_owner` per owner_user_id; `INSERT blueprint_step_execution` | `artifact.created` | **Draft** | REQ-ART-001, REQ-ART-007 |

### 2.3 Guard Failure Responses for T-01

| Guard Failure | HTTP Status | Error Code |
|---|---|---|
| `rp_execution` not in Running state | 422 | `EXECUTION_NOT_RUNNING` |
| Release Package not in Draft or In Progress | 422 | `RELEASE_PACKAGE_NOT_ACTIVE` |
| AI Teammate not found or inactive | 404 | `TEAMMATE_NOT_FOUND` |
| `content_object_key` not found in MinIO | 422 | `CONTENT_MISSING` |
| Owner fails DT-01 eligibility | 422 | `OWNER_NOT_ELIGIBLE` |
| `release_package_id` null or not provided | 422 | `RELEASE_PACKAGE_REQUIRED` |

---

## 3. Artifact FSM — Review Setup Exit (T-02)

T-02 is the exit transition of this component. It fires when the Owner submits the Draft Artifact for human review after completing at least one AI Polish Cycle.

### 3.1 T-02 Transition Table

| # | Current State | Event | Actor | Guard | DB Actions | Kafka Event | Next State | REQ |
|---|---|---|---|---|---|---|---|---|
| T-02 | Draft | `submit_for_review` | Owner | `artifact.lifecycle_state = 'Draft'`; at least one completed `ai_polish_cycle` (status = 'Completed'); at least one `reviewer_user_id` provided (staged in `artifact_staged_reviewer`); `approval_policy` valid (staged on `artifact`); Owner eligible per `sensitivity_classification` (DT-01); if Restricted: all reviewer_ids ∈ allowed_users list (`artifact_access_rule`) | `UPDATE artifact` SET `lifecycle_state='In Review'`, `submitted_for_review_date=now()`, `staged_approval_policy=NULL`; `INSERT review` (status='Open', `approval_policy` from staged value, `owner_user_id`, `artifact_version_number`); `INSERT artifact_reviewer` per staged reviewer; `INSERT review_sheet` per reviewer (is_submitted=false); `DELETE artifact_staged_reviewer` | `artifact.submitted_for_review` | **In Review** | REQ-TRN-006, REQ-REV-001 |

### 3.2 Guard Failure Responses for T-02

| Guard Failure | HTTP Status | Error Code |
|---|---|---|
| Artifact not in Draft state | 409 | `INVALID_LIFECYCLE_STATE` |
| No completed AI Polish Cycle | 422 | `AI_POLISH_CYCLE_REQUIRED` |
| No staged reviewers | 422 | `REVIEWER_REQUIRED` |
| Actor not Owner | 403 | `INSUFFICIENT_PRIVILEGES` |
| Owner not eligible for sensitivity_classification | 422 | `OWNER_NOT_ELIGIBLE` |
| Reviewer not eligible (fails DT-02) | 422 | `REVIEWER_NOT_ELIGIBLE` |
| Restricted: reviewer not in allowed_users | 422 | `REVIEWER_NOT_IN_ALLOWED_USERS` |
| `approval_policy` not staged | 422 | `APPROVAL_POLICY_REQUIRED` |

---

## 4. AI Polish Cycle FSM

> Source requirement: ALS-RP1-00015-REQ §7.
> Tables: `ai_polish_cycle` — ALS-RP1-00005-DATA.

### 4.1 State Definitions

| State | `status` | Meaning |
|---|---|---|
| **Active** | `'Active'` | Cycle initiated; AI Teammate is evaluating the Artifact. AI Review Sheet not yet submitted. |
| **Awaiting Owner Review** | `'Awaiting Owner Review'` | AI Review Sheet submitted and immutable; Owner is processing AI comments (Accept/Reject). |
| **Completed** | `'Completed'` | Owner has decided all comments and chosen to proceed to the next cycle or to submit for human review. |

### 4.2 Transition Table

| # | Current State | Event | Actor | Guard | DB Actions | Next State | REQ |
|---|---|---|---|---|---|---|---|
| APC-01 | — | `create_ai_polish_cycle` | System (triggered by Owner action) | `artifact.lifecycle_state = 'Draft'`; no other cycle with status = 'Active' or 'Awaiting Owner Review' for this artifact | `INSERT ai_polish_cycle` (status='Active', cycle_number=N, artifact_id, ai_teammate_id) | **Active** | REQ-POL-001 |
| APC-02 | Active | `ai_review_sheet_submitted` | AI Teammate | `ai_polish_cycle.status = 'Active'`; actor is AI Teammate (not human) | `INSERT ai_review_sheet` (is_submitted=true, submitted_at=now()); `INSERT ai_review_sheet_comment` per comment; `UPDATE ai_polish_cycle` SET `status='Awaiting Owner Review'` | **Awaiting Owner Review** | REQ-POL-002 |
| APC-03 | Awaiting Owner Review | `all_comments_decided` | System (evaluated after each OP-06) | `ai_polish_cycle.status = 'Awaiting Owner Review'`; all `ai_review_sheet_comment` rows for this cycle have `decision IS NOT NULL` | — *(no state change; Owner chooses next action explicitly)* | **Awaiting Owner Review** | REQ-POL-003 |
| APC-04 | Awaiting Owner Review | `proceed_to_human_review` | Owner | All `ai_review_sheet_comment` rows have `decision IS NOT NULL`; actor is Owner | `UPDATE ai_polish_cycle` SET `status='Completed'` | **Completed** | REQ-POL-005 |
| APC-05 | Awaiting Owner Review | `request_another_cycle` | Owner | All `ai_review_sheet_comment` rows have `decision IS NOT NULL`; actor is Owner | `UPDATE ai_polish_cycle` SET `status='Completed'`; create new cycle via APC-01 | **Completed** *(new cycle starts)* | REQ-POL-005 |

### 4.3 Guard Failure Responses (AI Polish Cycle)

| Guard Failure | HTTP Status | Error Code |
|---|---|---|
| Artifact not in Draft state | 409 | `INVALID_LIFECYCLE_STATE` |
| Cycle already Active or Awaiting Owner Review | 409 | `CYCLE_ALREADY_IN_PROGRESS` |
| Actor is not AI Teammate (for APC-02) | 403 | `ACTOR_TYPE_MISMATCH` |
| Cycle not in Active state (for APC-02) | 422 | `CYCLE_NOT_ACTIVE` |
| Undecided comments remain (for APC-04/APC-05) | 422 | `UNDECIDED_COMMENTS_REMAIN` |
| Actor not Owner (for APC-04/APC-05) | 403 | `INSUFFICIENT_PRIVILEGES` |

---

## 5. AI Review Sheet FSM

> Table: `ai_review_sheet` — ALS-RP1-00005-DATA.

### 5.1 State Definitions

| State | `is_submitted` | Meaning |
|---|---|---|
| **Open** | `false` | AI Teammate is authoring the Review Sheet. Comments may be added. |
| **Submitted** | `true` | AI Teammate has submitted. All Comments are immutable. |

### 5.2 Transition Table

| # | Current State | Event | Actor | Guard | DB Actions | Next State | REQ |
|---|---|---|---|---|---|---|---|
| ARS-01 | — | `create_ai_review_sheet` | System (triggered by APC-01) | Parent `ai_polish_cycle.status = 'Active'` | `INSERT ai_review_sheet` (is_submitted=false, ai_polish_cycle_id, artifact_id, ai_teammate_id) | **Open** | REQ-POL-002 |
| ARS-02 | Open | `submit` | AI Teammate | `ai_review_sheet.is_submitted = false`; parent cycle status = 'Active' | `UPDATE ai_review_sheet` SET `is_submitted=true`, `submitted_at=now()`; executed atomically with APC-02 | **Submitted** | REQ-POL-002 |
| ARS-03 | Submitted | any write mutation | any | — | — | **ERROR 409** | REQ-POL-003 |

---

## 6. AI Review Sheet Comment FSM

> Table: `ai_review_sheet_comment` — ALS-RP1-00005-DATA.
> Binary Owner decision only; no discussion required (simpler than human Review Sheet comments).

### 6.1 State Definitions

| State | `decision` | Meaning |
|---|---|---|
| **Undecided** | `NULL` | Owner has not yet processed this AI comment. |
| **Accepted** | `'Accepted'` | Owner accepts the comment; AI Teammate will incorporate it in the next revision. |
| **Rejected** | `'Rejected'` | Owner rejects the comment; AI Teammate discards it. |

### 6.2 Transition Table

| # | Current State | Event | Actor | Guard | DB Actions | Next State | REQ |
|---|---|---|---|---|---|---|---|
| AC-01 | — | `create_ai_comment` | AI Teammate | Parent `ai_review_sheet.is_submitted = false` | `INSERT ai_review_sheet_comment` (decision=NULL, sequence_number=next, ai_review_sheet_id, comment_text, location_reference?) | **Undecided** | REQ-POL-002 |
| AC-02 | Undecided | `accept` | Owner | Parent `ai_review_sheet.is_submitted = true`; actor is Owner of artifact; `decision IS NULL` | `UPDATE ai_review_sheet_comment` SET `decision='Accepted'`, `decided_by_user_id`, `decided_at=now()` | **Accepted** | REQ-POL-003 |
| AC-03 | Undecided | `reject` | Owner | Parent `ai_review_sheet.is_submitted = true`; actor is Owner of artifact; `decision IS NULL` | `UPDATE ai_review_sheet_comment` SET `decision='Rejected'`, `decided_by_user_id`, `decided_at=now()` | **Rejected** | REQ-POL-003 |
| AC-04 | Accepted / Rejected | any write mutation | any | — | — | **ERROR 409** | REQ-POL-008 |

---

## 7. Cross-Entity Invariants

These invariants must hold at all times within this component's scope and must be enforced at the application layer.

| # | Invariant | Enforcement Point |
|---|---|---|
| INV-C1 | An Artifact in `Draft` state must have no `review` records with `status = 'Open'`. | After T-01; before T-02 |
| INV-C2 | An Artifact must have exactly one `artifact_version` with `is_current = TRUE` at all times after creation. | After T-01, after OP-07 (AI revision) |
| INV-C3 | At most one `ai_polish_cycle` per Artifact may be in `Active` or `Awaiting Owner Review` status at any time. | Before APC-01 |
| INV-C4 | An `ai_review_sheet_comment` with `decision IS NOT NULL` is immutable. No further updates are permitted. | After AC-02, AC-03; application layer |
| INV-C5 | Every Artifact must have a non-null `release_package_id` at all times after creation. Artifact creation without a valid `release_package_id` referencing a Release Package in `Draft` or `In Progress` status must be rejected. | On T-01 INSERT; DB NOT NULL constraint + application layer |
| INV-C6 | The Owner may not be designated as a Reviewer for the same Artifact. | Before T-02, before OP-09; application layer |
| INV-C7 | No AI Teammate may appear as `owner_user_id`, `initiator_id`, or `reviewer_user_id` in any artifact-related table. | At INSERT; enforced by REQ-ACT-001 |
| INV-C8 | T-02 may not be executed unless at least one `ai_polish_cycle` record for this Artifact has `status = 'Completed'`. | Before T-02; application layer |
| INV-C9 | The `staged_approval_policy` on the `artifact` row must be non-null before T-02 may fire. | Before T-02; application layer |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
