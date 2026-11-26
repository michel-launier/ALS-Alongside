# Artifact State Machine Specification

**Document ID:** ALS-RP1-10003-SDD
**Version:** 1.3.3
**Status:** Draft
**Date:** 2026-04-12
**Audience:** Engineering, Architecture

**Related Documents:**
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements
- ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements
- ALS-RP1-00005-DATA — Alongside Data Model
- ALS-RP1-10001-SDD — Artifact Workflow Activity Diagram
- ALS-RP1-90011-STD — Activity Specification Standard for Code Generation

> **Layer 2 — State Machine Specification**
> This document is Layer 2 of the five-layer specification defined in ALS-RP1-90011-STD. It provides
> explicit FSM transition tables for every entity with lifecycle state in the Artifact & Review domain.
> Every `(current_state × event)` pair is enumerated. Pairs not listed are illegal transitions and
> must return HTTP 409 Conflict.

---

## Table of Contents

1. [Entity Overview](#1-entity-overview)
2. [Artifact FSM](#2-artifact-fsm)
3. [Review FSM](#3-review-fsm)
4. [Review Sheet FSM](#4-review-sheet-fsm)
5. [Review Sheet Comment FSM](#5-review-sheet-comment-fsm)
6. [AI Pre-Review Cycle FSM](#6-ai-polish-cycle-fsm)
7. [Consistency Report Finding FSM](#7-consistency-report-finding-fsm)
8. [Release Package FSM](#8-release-package-fsm)
9. [Cross-Entity Invariants](#9-cross-entity-invariants)

---

## 1. Entity Overview

| Entity | Table | State Column | States |
|---|---|---|---|
| Artifact | `artifact` | `lifecycle_state` | Draft, In Review, **AI Post-Review**, Approved, Archived |
| Review | `review` | `status` | Open, Impasse, Closed |
| Review Sheet | `review_sheet` | `is_submitted` | Open (false), Submitted (true) |
| Review Sheet Comment | `review_sheet_comment` | `disposition` | Undisposed (NULL), Accepted, Modified, Refused |
| AI Pre-Review Cycle | `ai_polish_cycle` | `status` | Active, Awaiting Owner Review, Completed |
| AI Review Sheet | `ai_review_sheet` | `is_submitted` | Open (false), Submitted (true) |
| Consistency Report | `consistency_report` | `is_submitted` | Pending (false), Submitted (true) |
| Consistency Report Finding | `consistency_report_finding` | `owner_decision` | Pending (NULL), No Action, Corrected Without Review, Corrected With Review |
| Release Package | `release_package` | `status` | Draft, In Progress, Complete, Archived |

All state transitions are atomic within a single PostgreSQL transaction. No partial transitions are permitted. If any DB write in the action set fails, the entire transaction is rolled back and the entity remains in its prior state.

---

## 2. Artifact FSM

### 2.1 State Definitions

| State | `lifecycle_state` | Meaning |
|---|---|---|
| **Draft** | `'Draft'` | Artifact created by workflow execution; AI Pre-Review Cycle in progress or complete; not yet submitted for human review. Content is mutable. |
| **In Review** | `'In Review'` | Submitted for human review. Content is immutable for the duration of the review cycle. One or more `review` records are Open. |
| **AI Post-Review** | `'AI Post-Review'` | Approval threshold met; `review` record closed. Content is immutable. An AI Teammate is analyzing all other Approved Artifacts in the same Release Package for contradictions or extensions. A `consistency_report` record exists in Pending or Submitted state. Not RAG-indexed; not visible to Consumers. Artifact proceeds to Approved once the check yields no findings, or all `consistency_report_finding` records have a non-null `owner_decision`. |
| **Approved** | `'Approved'` | AI Post-Review concluded; Artifact published; RAG-indexed; visible to Consumers. |
| **Archived** | `'Archived'` | End of active lifecycle. Triggered by rejection (automatic), Owner/DL manual archive, or DL override to archive. Content preserved via review_package. |

### 2.2 Transition Table

| # | Current State | Event | Actor | Guard | DB Actions | Kafka Event | Next State | REQ |
|---|---|---|---|---|---|---|---|---|
| T-01 | — | `blueprint_step_execution_completed` | System (AI Teammate) | Artifact workflow execution successful; `initiator_id` and `owner_user_id` resolved | `INSERT artifact` (lifecycle_state='Draft'); `INSERT artifact_version` (version_number=1, is_current=true); `INSERT artifact_owner` | `artifact.created` | **Draft** | REQ-ART-001 |
| T-02 | Draft | `submit_for_review` | Owner | Artifact in Draft; at least one `reviewer_user_id` provided; `approval_policy` valid; Owner eligible per sensitivity_classification; if Restricted: all reviewer_ids ∈ allowed_users list | `UPDATE artifact` SET lifecycle_state='In Review', submitted_for_review_date=now(); `INSERT review`; `INSERT artifact_reviewer` per reviewer; `INSERT review_sheet` per reviewer | `artifact.submitted_for_review` | **In Review** | REQ-TRN-006 |
| T-03 | In Review | `approve_as_is` | Owner | Approval threshold met (see Decision Table DT-03/DT-04); all comments across all Review Sheets disposed; no Re-Review votes | `UPDATE review` SET status='Closed', closed_date=now(); `INSERT review_package` (cycle_outcome='Approved'); `UPDATE artifact` SET review_package_id=new_id, lifecycle_state='AI Post-Review'; `INSERT consistency_report` (is_submitted=false) | `artifact.consistency_review_started` | **AI Post-Review** | REQ-RPCK-001 · REQ-REV-012-a |
| T-04 | In Review | `approve_with_revision` | Owner | Same as T-03; at least one Accepted or Modified comment exists | `INSERT artifact_version` (new version, is_current=true); previous version: is_current=false; `UPDATE artifact` SET content_object_key, lifecycle_state='AI Post-Review'; `UPDATE review` SET status='Closed'; `INSERT review_package` (cycle_outcome='Approved with Changes'); `INSERT consistency_report` (is_submitted=false) | `artifact.consistency_review_started` | **AI Post-Review** | REQ-RPCK-001 · REQ-REV-012-b |
| T-05 | In Review | `auto_archive_on_rejection` | System | Rejection threshold met (see DT-03/DT-04); all Review Sheets submitted | `UPDATE artifact` SET lifecycle_state='Archived', archived_date=now(); `UPDATE review` SET status='Closed'; `INSERT review_package` (cycle_outcome='Rejected'); `UPDATE artifact` SET review_package_id=new_id | `artifact.archived` | **Archived** | REQ-TRN-002a |
| T-06 | In Review | `initiate_re_review` | Owner | Re-review threshold met (see DT-03/DT-04); all comments disposed; at least one Reviewer with Re-Review vote | `INSERT artifact_version` (incorporating Accepted/Modified comments); is_current=true; previous version: is_current=false; `UPDATE artifact` SET content_object_key; `UPDATE review` SET status='Closed' (current cycle); `INSERT review` (new cycle); `INSERT artifact_reviewer` (curated subset); `INSERT review_sheet` per curated reviewer | `artifact.re_review_initiated` | **In Review** | REQ-REV-014 |
| T-07 | In Review | `dl_override_approve` | Department Lead | Actor holds DL designation for artifact's department; mandatory `justification` provided | `INSERT dl_override` (review_id, artifact_id, dl_user_id=actor, override_action, justification, prior_review_status, created_date=now()); `UPDATE review` SET status='Closed'; `INSERT review_package` (cycle_outcome='DL Override Approved'); `UPDATE artifact` SET lifecycle_state='AI Post-Review'; `INSERT consistency_report` (is_submitted=false) | `artifact.consistency_review_started` (priority=elevated) | **AI Post-Review** | REQ-REV-017 · REQ-RPCK-001 |
| T-08 | In Review | `dl_override_archive` | Department Lead | Same as T-07 | `INSERT dl_override` (review_id, artifact_id, dl_user_id=actor, override_action, justification, prior_review_status, created_date=now()); `UPDATE artifact` SET lifecycle_state='Archived', archived_date=now(); `UPDATE review` SET status='Closed'; `INSERT review_package` (cycle_outcome='DL Override Archived') | `artifact.archived` (priority=elevated) | **Archived** | REQ-REV-017 |
| T-09 | Approved | `archive` | Owner or Department Lead | Actor is Owner of the artifact, or DL of the artifact's department | `UPDATE artifact` SET lifecycle_state='Archived', archived_date=now() | `artifact.archived` | **Archived** | REQ-TRN-008 |
| T-10 | Archived | `restore` | Department Lead | Actor holds DL designation for artifact's department | `UPDATE artifact` SET lifecycle_state='Draft', archived_date=NULL; `INSERT artifact_version` (new Draft version) | `artifact.restored` | **Draft** | REQ-TRN-015 |
| T-11 | * | `sensitivity_reclassify` | Department Lead | Actor holds DL designation for artifact's department; artifact NOT in Approved state (Approved artifacts are immutable) | `UPDATE artifact` SET sensitivity_classification=new_value | `artifact.sensitivity_changed` | *(unchanged)* | REQ-TRN-019 |
| T-12 | * | any write mutation | any | Artifact in Approved state; mutation is not archive (T-09) | — | — | **ERROR 409** | REQ-TRN-010 |
| T-13 | * | illegal state transition | any | Any (state, event) pair not listed in T-01..T-17 | — | — | **ERROR 409** | — |
| T-14 | Draft | `consistency_direct_approve` | System (triggered by OP-25 after CF-02) | artifact.lifecycle_state = 'Draft'; current artifact_version.consistency_report_id IS NOT NULL; corresponding consistency_report_finding.owner_decision = 'Correct Without Review' | `UPDATE artifact` SET lifecycle_state='Approved', approved_date=now(), updated_date=now() | `artifact.approved` | **Approved** | REQ-RPCK-007 |
| T-15 | AI Post-Review | `consistency_check_no_findings` | System (AI Teammate) | artifact.lifecycle_state = 'AI Post-Review'; consistency_report.finding_count = 0 after submission | `UPDATE artifact` SET lifecycle_state='Approved', approved_date=now() | `artifact.approved` | **Approved** | REQ-RPCK-005 |
| T-16 | AI Post-Review | `consistency_check_all_decided` | System (evaluated after each CF-01/CF-02/CF-03) | artifact.lifecycle_state = 'AI Post-Review'; all consistency_report_finding rows for this report have owner_decision IS NOT NULL | `UPDATE artifact` SET lifecycle_state='Approved', approved_date=now() | `artifact.approved` | **Approved** | REQ-RPCK-009 |
| T-17 | AI Post-Review | `dl_override_consistency_review` | Department Lead | Actor holds DL designation for artifact's department; mandatory `justification` provided; artifact.lifecycle_state = 'AI Post-Review' | `INSERT dl_override` (artifact_id, dl_user_id=actor, override_action='bypass_consistency_review', justification, created_date=now()); `UPDATE artifact` SET lifecycle_state='Approved', approved_date=now() | `artifact.approved` (priority=elevated) | **Approved** | REQ-DL-008 · ALS-RP1-00019-REQ |

### 2.3 Guard Failure Responses

| Guard Failure | HTTP Status | Error Code |
|---|---|---|
| Artifact not in required state | 409 | `INVALID_LIFECYCLE_STATE` |
| Actor not authorized (wrong role/persona) | 403 | `INSUFFICIENT_PRIVILEGES` |
| Reviewer eligibility check failed | 422 | `REVIEWER_NOT_ELIGIBLE` |
| Restricted: reviewer not in allowed_users | 422 | `REVIEWER_NOT_IN_ALLOWED_USERS` |
| Approval threshold not met | 422 | `THRESHOLD_NOT_MET` |
| Undisposed comments remain | 422 | `UNDISPOSED_COMMENTS_REMAIN` |
| Justification missing (DL override) | 422 | `JUSTIFICATION_REQUIRED` |
| Outstanding consistency findings remain | 422 | `CONSISTENCY_FINDINGS_PENDING` |
| Artifact in AI Post-Review (no write mutations permitted) | 409 | `INVALID_LIFECYCLE_STATE` |

---

## 3. Review FSM

The `review` table records one row per review cycle. A single Artifact may have multiple Review records over its lifetime (one per cycle).

### 3.1 State Definitions

| State | `status` | Meaning |
|---|---|---|
| **Open** | `'Open'` | Review cycle active; Reviewers are submitting Review Sheets; Owner is processing Comments. |
| **Impasse** | `'Impasse'` | All Review Sheets submitted; no vote threshold met; awaiting Department Lead override. |
| **Closed** | `'Closed'` | Cycle concluded. `cycle_outcome` recorded in the associated `review_package`. |

### 3.2 Transition Table

| # | Current State | Event | Actor | Guard | DB Actions | Next State | REQ |
|---|---|---|---|---|---|---|---|
| R-01 | — | `create_review` | System (triggered by artifact T-02 or T-06) | Parent artifact in In Review | `INSERT review` (status='Open', approval_policy, owner_user_id, artifact_version_number) | **Open** | REQ-REV-001 |
| R-02 | Open | `all_sheets_submitted_threshold_met` | System (evaluated after each sheet submission) | All active reviewer sheets submitted; all comments disposed; one threshold met (see DT-03/DT-04) | `UPDATE review` SET status='Closed', closed_date=now() | **Closed** | REQ-REV-020 |
| R-03 | Open | `impasse_detected` | System | All active reviewer sheets submitted; no threshold met (see DT-05) | `UPDATE review` SET status='Impasse' | **Impasse** | REQ-REV-016 |
| R-04 | Impasse | `dl_override` | Department Lead | DL authorized; justification provided | `UPDATE review` SET status='Closed', closed_date=now() | **Closed** | REQ-REV-017 |
| R-05 | Closed | any mutation | any | — | — | **ERROR 409** | — |

---

## 4. Review Sheet FSM

One `review_sheet` record is created per designated active Reviewer per review cycle.

### 4.1 State Definitions

| State | `is_submitted` | Meaning |
|---|---|---|
| **Open** | `false` | Reviewer is authoring the sheet. Comments may be added, edited, or removed. Disposition vote may be set but not yet locked. |
| **Submitted** | `true` | Reviewer has submitted. All Comments and the Disposition Vote are immutable. |

### 4.2 Transition Table

| # | Current State | Event | Actor | Guard | DB Actions | Kafka Event | Next State | REQ |
|---|---|---|---|---|---|---|---|---|
| RS-01 | — | `create_review_sheet` | System | Parent `review.status = 'Open'`; reviewer_user_id ∈ active artifact_reviewer records | `INSERT review_sheet` (is_submitted=false) | — | **Open** | REQ-RS-001 |
| RS-02 | Open | `submit` | Reviewer | `disposition_vote` is set (non-null); if disposition_vote = 'Request Re-Review' or 'Rejected': at least one comment exists | `UPDATE review_sheet` SET is_submitted=true, submitted_at=now() | `review_sheet.submitted` | **Submitted** | REQ-RS-005 |
| RS-03 | Submitted | any write mutation | any | — | — | **ERROR 409** | REQ-RS-005 |

---

## 5. Review Sheet Comment FSM

`review_sheet_comment` rows are created by Reviewers while their sheet is Open. The `disposition` column is managed by the Owner after sheet submission.

### 5.1 State Definitions

| State | `disposition` | Meaning |
|---|---|---|
| **Undisposed** | `NULL` | Comment created; Owner has not yet processed it. |
| **Accepted** | `'Accepted'` | Owner accepts the comment as-is. No discussion required. |
| **Modified** | `'Modified'` | Owner applies a variation. `modification_description` is mandatory. Prior comment discussion required. |
| **Refused** | `'Refused'` | Owner does not apply the comment. `disposition_justification` is mandatory. Prior comment discussion required. |

### 5.2 Transition Table

| # | Current State | Event | Actor | Guard | DB Actions | Next State | REQ |
|---|---|---|---|---|---|---|---|
| C-01 | — | `create_comment` | Reviewer | Parent `review_sheet.is_submitted = false` | `INSERT review_sheet_comment` (disposition=NULL, sequence_number=next) | **Undisposed** | REQ-RS-002 |
| C-02 | Undisposed | `accept` | Owner | Parent sheet submitted; actor is Owner of artifact | `UPDATE review_sheet_comment` SET disposition='Accepted', disposition_set_by_user_id, disposition_set_at=now() | **Accepted** | REQ-RS-010 |
| C-03 | Undisposed | `modify` | Owner | Parent sheet submitted; actor is Owner; at least one `comment_discussion_entry` exists on this comment (REQ-PERS-010) | `UPDATE review_sheet_comment` SET disposition='Modified', modification_description, disposition_set_by_user_id, disposition_set_at=now() | **Modified** | REQ-RS-010 |
| C-04 | Undisposed | `refuse` | Owner | Parent sheet submitted; actor is Owner; at least one `comment_discussion_entry` exists on this comment (REQ-PERS-010) | `UPDATE review_sheet_comment` SET disposition='Refused', disposition_justification, disposition_set_by_user_id, disposition_set_at=now() | **Refused** | REQ-RS-010 |
| C-05 | Accepted / Modified / Refused | any write mutation | any | — | — | **ERROR 409** | — |

---

## 6. AI Pre-Review Cycle FSM

> Source requirement: ALS-RP1-00015-REQ §7.
> Tables: `ai_polish_cycle`, `ai_review_sheet`, `ai_review_sheet_comment` — ALS-RP1-00005-DATA v1.8.0.

### 6.1 AI Pre-Review Cycle

| State | Meaning |
|---|---|
| **Active** | Cycle initiated; AI Review Sheet not yet submitted by AI Teammate. |
| **Awaiting Owner Review** | AI Review Sheet submitted; Owner processing comments. |
| **Completed** | Owner has decided all comments and chosen to proceed or cycle again. |

| # | Current State | Event | Actor | Guard | DB Actions | Next State | REQ |
|---|---|---|---|---|---|---|---|
| APC-01 | — | `create_ai_polish_cycle` | System | Artifact in Draft; triggered by Owner receiving Draft or requesting another cycle | `INSERT ai_polish_cycle` (status='Active', cycle_number=N) | **Active** | REQ-POL-001 |
| APC-02 | Active | `ai_review_sheet_submitted` | AI Teammate | Cycle status = Active | `INSERT ai_review_sheet` (is_submitted=true); `UPDATE ai_polish_cycle` SET status='Awaiting Owner Review' | **Awaiting Owner Review** | REQ-POL-002 |
| APC-03 | Awaiting Owner Review | `all_comments_decided` | Owner | All `ai_review_sheet_comment` rows have decision = Accepted or Rejected | — | **Awaiting Owner Review** *(no state change; Owner chooses next action)* | REQ-POL-003 |
| APC-04 | Awaiting Owner Review | `proceed_to_human_review` | Owner | All AI comments decided | `UPDATE ai_polish_cycle` SET status='Completed' | **Completed** | REQ-POL-005 |
| APC-05 | Awaiting Owner Review | `request_another_cycle` | Owner | All AI comments decided | `UPDATE ai_polish_cycle` SET status='Completed'; create new APC-01 | **Completed** *(new cycle starts)* | REQ-POL-005 |

### 6.2 AI Review Sheet Comment

> Simpler than human Review Sheet Comments: binary Owner decision only; no discussion required.

| State | `decision` | Meaning |
|---|---|---|
| **Undecided** | `NULL` | Owner has not yet processed this AI comment. |
| **Accepted** | `'Accepted'` | Owner accepts; AI will incorporate in next revision. |
| **Rejected** | `'Rejected'` | Owner rejects; AI discards this comment. |

---

## 7. Consistency Report Finding FSM

> Source: Rule CR-001 through CR-009 — ALS-RP1-00005-DATA v1.9.0.
> Tables: `consistency_report`, `consistency_report_finding`.

### 7.1 Consistency Report

A `consistency_report` record is created by the system when an Artifact enters `AI Post-Review` state (transitions T-03, T-04, T-07). Because Release Package membership is mandatory for all Artifacts, a consistency report is always created. The report transitions from Pending to Submitted once the AI Teammate completes its analysis. If no inconsistencies are found, the report is submitted with `finding_count = 0` and immediately triggers T-15.

| State | `is_submitted` | Meaning |
|---|---|---|
| **Pending** | `false` | AI Teammate has not yet completed the analysis. |
| **Submitted** | `true` | AI Teammate has submitted all findings; report is immutable. |

| # | Current State | Event | Actor | Guard | DB Actions | Next State | REQ |
|---|---|---|---|---|---|---|---|
| CR-01 | — | `create_consistency_report` | System (triggered when Artifact enters AI Post-Review via T-03, T-04, T-07) | artifact.lifecycle_state = 'AI Post-Review'; artifact.release_package_id IS NOT NULL (always true) | `INSERT consistency_report` (is_submitted=false, finding_count=0, release_package_id, triggering_artifact_id) | **Pending** | REQ-RPCK-001 |
| CR-02 | Pending | `submit_consistency_report` | System (AI Teammate) | All findings inserted | `INSERT consistency_report_finding` per finding; `UPDATE consistency_report` SET is_submitted=true, submitted_at=now(), finding_count=N | **Submitted** | REQ-RPCK-003 |
| CR-03 | Submitted | any write mutation | any | — | — | **ERROR 409** | — |

### 7.2 Consistency Report Finding

One `consistency_report_finding` row per prior Artifact identified as inconsistent. The Owner of the prior Artifact records a decision; the decision is immutable once set.

| State | `owner_decision` | Meaning |
|---|---|---|
| **Pending** | `NULL` | Owner has not yet acted on this finding. |
| **No Action** | `'No Action'` | Owner decided not to apply corrections; prior Artifact remains unchanged in Approved state. |
| **Corrected Without Review** | `'Correct Without Review'` | Owner applied corrections; new Draft version created and immediately approved via T-14. |
| **Corrected With Review** | `'Correct With Review'` | Owner applied corrections; new Draft version created and submitted for full review cycle via T-02. |

| # | Current State | Event | Actor | Guard | DB Actions | Next State | REQ |
|---|---|---|---|---|---|---|---|
| CF-01 | Pending | `record_no_action` | Owner | actor is Owner of `prior_artifact_id`; `owner_decision IS NULL`; parent report is Submitted | `UPDATE consistency_report_finding` SET owner_decision='No Action', decided_by_user_id, decided_at=now() | **No Action** | REQ-RPCK-005 |
| CF-02 | Pending | `record_correct_without_review` | Owner | actor is Owner of `prior_artifact_id`; `owner_decision IS NULL`; parent report is Submitted; `new_content_object_key` provided | `UPDATE artifact_version` SET is_current=false WHERE artifact_id=prior_artifact_id AND is_current=true; `INSERT artifact_version` (version_number=N+1, is_current=true, consistency_report_id=report_id); `UPDATE artifact` SET content_object_key, lifecycle_state='Draft'; `UPDATE consistency_report_finding` SET owner_decision='Correct Without Review', decided_by_user_id, decided_at=now(), correction_artifact_version_id=new_id; then triggers T-14 | **Corrected Without Review** | REQ-RPCK-006, REQ-RPCK-007 |
| CF-03 | Pending | `record_correct_with_review` | Owner | actor is Owner of `prior_artifact_id`; `owner_decision IS NULL`; parent report is Submitted; `new_content_object_key` provided | `UPDATE artifact_version` SET is_current=false WHERE artifact_id=prior_artifact_id AND is_current=true; `INSERT artifact_version` (version_number=N+1, is_current=true, consistency_report_id=report_id); `UPDATE artifact` SET content_object_key, lifecycle_state='Draft'; `UPDATE consistency_report_finding` SET owner_decision='Correct With Review', decided_by_user_id, decided_at=now(), correction_artifact_version_id=new_id; Owner then submits for review via T-02 | **Corrected With Review** | REQ-RPCK-006, REQ-RPCK-008 |
| CF-04 | No Action / Corrected Without Review / Corrected With Review | any write mutation | any | — | — | **ERROR 409** | — |

---

## 8. Release Package FSM

> Source: ALS-RP1-00005-DATA v2.0.0 (RP-001 through RP-008); ALS-RP1-00016-REQ v1.11.0 §4.1.
> Table: `release_package`.

A Release Package is instantiated from a Release Package Process Blueprint by a Department Lead who holds an active `rp_blueprint_access` record. It serves as the coherency scope for all Artifacts produced within it. All Artifacts produced in the package are mandatory members (`release_package_id NOT NULL`).

### 8.1 State Definitions

| State | `status` | Meaning |
|---|---|---|
| **Draft** | `'Draft'` | Release Package instantiated; no executions have started. |
| **In Progress** | `'In Progress'` | At least one Release Package execution has started or an Artifact has been created. Artifacts are being produced and reviewed. |
| **Complete** | `'Complete'` | All required artifact workflows (`blueprint_step` records with `is_required = TRUE`) have produced at least one Approved Artifact; no Artifact in the package is in `In Review` or `AI Post-Review` state; no Consistency Report Finding has a null `owner_decision`. |
| **Archived** | `'Archived'` | Release Package has been retired. Immutable. Artifacts remain in their current lifecycle states. |

### 8.2 Transition Table

| # | Current State | Event | Actor | Guard | DB Actions | Kafka Event | Next State | REQ |
|---|---|---|---|---|---|---|---|---|
| RP-01 | — | `instantiate_from_template` | Department Lead (RP Owner) | Active `rp_blueprint_access` record exists for actor + template; template.status = 'Published' | `INSERT release_package` (status='Draft', blueprint_id, department_id, owner_id=actor) | `release_package.created` | **Draft** | RP-001 · RP-002 · RP-003 · REQ-RPTA-003 |
| RP-02 | Draft | `start_first_execution` | System (triggered on first `release_package_execution` status change to 'Running') | release_package.status = 'Draft'; at least one release_package_execution for this package exists | `UPDATE release_package` SET status='In Progress', activated_date=now() | `release_package.in_progress` | **In Progress** | RP-004 |
| RP-03 | In Progress | `mark_complete` | Release Package Owner | All blueprint_step records with is_required=TRUE have at least one Artifact in 'Approved' state for this package; no Artifact in package has lifecycle_state IN ('In Review', 'AI Post-Review'); no consistency_report_finding with owner_decision IS NULL exists for any artifact in this package | `UPDATE release_package` SET status='Complete', completed_date=now() | `release_package.completed` | **Complete** | RP-006 · RP-007 · REQ-PERS-020 |
| RP-04 | Complete | `archive` | Release Package Owner or Department Lead | Actor is RP Owner or DL of package's department | `UPDATE release_package` SET status='Archived', archived_date=now() | `release_package.archived` | **Archived** | RP-004 |
| RP-05 | In Progress | `force_archive` | Department Lead | Actor holds DL designation for package's department; mandatory `justification` provided | `UPDATE release_package` SET status='Archived', archived_date=now() | `release_package.archived` (priority=elevated) | **Archived** | RP-004 |
| RP-06 | Draft | `abandon` | Release Package Owner or Department Lead | No Artifacts exist in this package | `UPDATE release_package` SET status='Archived', archived_date=now() | `release_package.archived` | **Archived** | RP-004 |
| RP-07 | Archived | any mutation | any | — | — | — | **ERROR 409** | — |

### 8.3 Guard Failure Responses (Release Package)

| Guard Failure | HTTP Status | Error Code |
|---|---|---|
| No active rp_blueprint_access record | 403 | `RP_TEMPLATE_ACCESS_DENIED` |
| Template not in Published state | 409 | `TEMPLATE_NOT_PUBLISHED` |
| Required workflows incomplete (mark_complete) | 422 | `REQUIRED_WORKFLOWS_INCOMPLETE` |
| Artifacts in active review state (mark_complete) | 422 | `ACTIVE_REVIEWS_PENDING` |
| Outstanding finding decisions (mark_complete) | 422 | `CONSISTENCY_FINDINGS_PENDING` |
| Release Package is Archived | 409 | `INVALID_LIFECYCLE_STATE` |

---

## 9. Cross-Entity Invariants

These invariants must hold at all times and must be enforced at the application layer (in addition to any DB constraints).

| # | Invariant | Enforcement Point |
|---|---|---|
| INV-01 | An Artifact in `In Review` state must have exactly one `review` record with `status = 'Open'` or `status = 'Impasse'`. | After T-02, T-06; before T-03, T-04, T-05, T-06, T-07, T-08 |
| INV-02 | An Artifact in `Draft` state must have no `review` records with `status = 'Open'`. | After T-01, T-10 |
| INV-03 | An Artifact must have exactly one `artifact_version` with `is_current = TRUE` at all times. | After T-01, T-04, T-06, T-10 |
| INV-04 | A `review_sheet` in `Submitted` state must have a non-null `disposition_vote`. | Before RS-02 |
| INV-05 | A `review_sheet_comment` with `disposition = 'Modified'` must have a non-null `modification_description`. | Before C-03; enforced by DB CHECK constraint |
| INV-06 | A `review_sheet_comment` with `disposition = 'Refused'` must have a non-null `disposition_justification`. | Before C-04; enforced by DB CHECK constraint |
| INV-07 | The `Modified` and `Refused` dispositions require at least one `comment_discussion_entry` to exist on the comment before the disposition is recorded. | Before C-03, C-04; application layer only (no DB constraint) |
| INV-08 | All `reviewer_user_id` values in `artifact_reviewer` for a `Restricted` artifact must exist in the artifact's allowed users list at the time of assignment. | Before T-02 |
| INV-09 | No AI Teammate may appear as `owner_user_id`, `initiator_id`, or `reviewer_user_id` in any artifact-related table. | At INSERT; enforced by REQ-ACT-001 |
| INV-10 | Transition T-14 (`consistency_direct_approve`) is only permitted on an Artifact in `Draft` state whose current `artifact_version.consistency_report_id IS NOT NULL` and whose corresponding `consistency_report_finding.owner_decision = 'Correct Without Review'`. | Before T-14; application layer |
| INV-11 | A `consistency_report_finding.owner_decision` is immutable once set; no further updates to `owner_decision`, `decided_by_user_id`, or `decided_at` are permitted after the initial record. | After CF-01, CF-02, CF-03; application layer |
| INV-12 | An Artifact in `AI Post-Review` state must have exactly one `consistency_report` record with `is_submitted = false` (Pending) OR one with `is_submitted = true` (Submitted) and at least one `consistency_report_finding` with `owner_decision IS NULL`. Once all findings are decided, the Artifact must immediately transition to `Approved` via T-16. | After T-03, T-04, T-07; before T-15, T-16; application layer |
| INV-13 | Every Artifact must have a non-null `release_package_id` at all times after creation. Artifact creation without a valid `release_package_id` referencing a Release Package in `Draft` or `In Progress` status must be rejected. | On T-01 INSERT; DB NOT NULL constraint + application layer |
| INV-14 | A Release Package in `Complete` state must not contain any Artifact in `In Review` or `AI Post-Review` state. If an Artifact in a Complete Release Package is restored to `Draft` (T-10), the Release Package status must revert to `In Progress`. | Before RP-03; after T-10 on artifact within Complete package; application layer |
| INV-15 | T-14 (`consistency_direct_approve`) does NOT trigger a new AI Post-Review gate. The correction is treated as a system-approved change; it does not re-enter `AI Post-Review` state. This is by design to prevent infinite correction loops. | Before T-14; application layer |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
