# Artifact Creation and Update — Operation Contracts

**Document ID:** ALS-RP1-11005-SDD  
**Version:** 1.0.0  
**Status:** Draft  
**Date:** 2026-04-14  
**Audience:** Engineering, Architecture  

**Related Documents:**
- ALS-RP1-00005-DATA — Alongside Data Model
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements
- ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements
- ALS-RP1-00019-REQ — Alongside Artifact Access Control Requirements
- ALS-RP1-11001-REQ — Artifact Creation Update Requirements
- ALS-RP1-11003-SDD — Artifact Creation Update State Machine Specification
- ALS-RP1-11004-SDD — Artifact Creation Update Decision Tables
- ALS-RP1-11006-APIDOC — Artifact Creation Update API
- ALS-RP1-90011-STD — Activity Specification Standard for Code Generation
- ALS-RP1-10005-SDD — Artifact Workflow Operation Contracts *(full contract source)*

> **Layer 3 — Operation Contracts (Component Scope)**
> This document is Layer 3 of the five-layer specification defined in ALS-RP1-90011-STD, scoped
> to the **Artifact Creation and Update** component (Phases 1, 2, and 2b). It provides a
> structured contract for every operation in the component. Each contract specifies: actor,
> inputs, guard conditions (with failure responses), DB operations, Kafka events, audit entries,
> and error catalog. Field names match ALS-RP1-00005-DATA column names exactly.

---

## Table of Contents

1. [Phase 1 — Workflow Triggering](#phase-1--workflow-triggering)
   - OP-01: Trigger Workflow
   - OP-02: Set Sensitivity Classification
   - OP-03: Assign Owner
2. [Phase 2 — Artifact Creation](#phase-2--artifact-creation)
   - OP-04: Workflow Executes (AI Content Generation)
3. [Phase 2b — AI Polish Cycle and Review Setup](#phase-2b--ai-polish-cycle-and-review-setup)
   - OP-05: Manage AI Polish Cycle
   - OP-06: Record AI Comment Decision
   - OP-07: Revise Artifact from Accepted AI Comments
   - OP-08: Set Allowed Users
   - OP-09: Assign Reviewers
   - OP-10: Configure Approval Aggregation Policy
   - OP-11: Submit Artifact for Review

---

## Phase 1 — Workflow Triggering

---

### OP-01: Trigger Workflow

**Actor:** Initiator (User or Department Lead)  
**REQ:** REQ-ART-001, REQ-ART-007, REQ-PERS-001, REQ-PERS-002, REQ-ACT-012  
**FSM Transition:** None (pre-artifact; initiates release_package_execution)  
**API:** `POST /v1/workflows/trigger`

```
INPUT
  blueprint_step_id      : UUID       — must reference an active blueprint_step
  release_package_id     : UUID       — mandatory; must be Draft or In Progress
  tenant_id              : UUID       — from JWT
  initiator_user_id      : UUID       — from JWT
  artifact_configs[]     : object[]   — one per Artifact the workflow will produce
    .artifact_template_id  : UUID     — must exist and be active
    .sensitivity_classification : enum? — Public | Internal | Confidential | Restricted
                                          (optional; resolved by DT-Sens cascade if absent)
    .owner_user_ids[]      : UUID[]   — at least one; subject to DT-01 eligibility

SENSITIVITY RESOLUTION (per artifact_config — DT-Sens)
  1. artifact_config.sensitivity_classification (if provided)
  2. blueprint_step.default_sensitivity_classification (if set)
  3. artifact_template.default_sensitivity_classification (if set)
  4. Platform default: Internal

GUARD CONDITIONS
  blueprint_step exists and status = 'Active'                              → 404 / 422 STEP_INACTIVE
  release_package.status IN ('Draft', 'In Progress')                       → 422 RELEASE_PACKAGE_NOT_ACTIVE
  release_package.tenant_id = JWT tenant_id                                → 403 TENANT_MISMATCH
  initiator_user_id is a User or Department Lead                           → 403 INITIATOR_NOT_ELIGIBLE
  for each artifact_config:
    if sensitivity_classification provided: valid enum value                → 422 INVALID_SENSITIVITY
    each owner_user_id passes DT-01 eligibility for resolved sensitivity   → 422 OWNER_NOT_ELIGIBLE

DB READS
  SELECT blueprint_step WHERE blueprint_step_id = ? AND status = 'Active'
  SELECT release_package WHERE package_id = release_package_id
  SELECT artifact_template WHERE blueprint_id = artifact_template_id
  SELECT "user" WHERE user_id IN (owner_user_ids)

DB WRITES
  INSERT release_package_execution (
    execution_id, tenant_id, release_package_id,
    initiator_user_id, status='Running', started_at=now()
  )
  — if release_package.status = 'Draft': inline OP-29 to transition RP to 'In Progress'
  — artifact creation is deferred to OP-04 (workflow execution step)

EVENTS EMITTED
  rp.execution.started → topic: workflow-lifecycle
  payload: { execution_id, release_package_id, tenant_id, initiator_user_id }

AUDIT
  event_type: RP_EXECUTION_STARTED
  fields: actor_id=initiator_user_id, execution_id, release_package_id, tenant_id

ERROR CONDITIONS
  STEP_NOT_FOUND              : blueprint_step_id not found                 → 404
  STEP_INACTIVE               : blueprint_step status != Active             → 422
  RELEASE_PACKAGE_NOT_FOUND   : release_package_id not found               → 404
  RELEASE_PACKAGE_NOT_ACTIVE  : RP status not Draft or In Progress         → 422
  TENANT_MISMATCH             : RP tenant_id ≠ JWT tenant_id               → 403
  INITIATOR_NOT_ELIGIBLE      : actor_category not User or Department Lead  → 403
  OWNER_NOT_ELIGIBLE          : owner fails DT-01 eligibility               → 422 + offending owner_user_id
  INVALID_SENSITIVITY         : unrecognized sensitivity_classification      → 422

IDEMPOTENCY
  Idempotency key: X-Idempotency-Key header (UUID); server caches response for 24h
```

---

### OP-02: Set Sensitivity Classification

**Actor:** Initiator (User or Department Lead)  
**REQ:** REQ-ART-016, REQ-ART-021 · ALS-RP1-00015-REQ §3.3 · ALS-RP1-00019-REQ §2.2  
**Note:** Typically performed as part of OP-01 parameters. Exposed as a standalone operation to support pre-execution configuration or post-creation reclassification.  
**API:** `PATCH /v1/artifacts/{artifact_id}/sensitivity`

```
INPUT
  artifact_id                    : UUID  — must exist in Draft state
  sensitivity_classification     : enum  — Public | Internal | Confidential | Restricted
  justification                  : string? — mandatory when downgrading classification
  actor_user_id                  : UUID  — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                               → 409 INVALID_LIFECYCLE_STATE
  actor is Initiator for the artifact's workflow execution,
    OR actor is Department Lead for artifact's Department           → 403 INSUFFICIENT_PRIVILEGES
  if downgrading (e.g. Confidential → Internal): justification
    must be non-empty                                               → 422 JUSTIFICATION_REQUIRED

DB READS
  SELECT artifact WHERE artifact_id = ? AND lifecycle_state = 'Draft'

DB WRITES
  UPDATE artifact SET sensitivity_classification = ?, updated_date = now()
  — if any staged owner_user_id is no longer eligible under the new
    classification (DT-01): flag for re-assignment (application layer alert)

AUDIT
  event_type: ARTIFACT_SENSITIVITY_SET
  fields: actor_id, artifact_id, old_value, new_value, justification

ERROR CONDITIONS
  ARTIFACT_NOT_FOUND     : artifact not found                       → 404
  INVALID_LIFECYCLE_STATE: lifecycle_state != Draft                 → 409
  INVALID_SENSITIVITY    : unrecognized enum value                  → 422
  INSUFFICIENT_PRIVILEGES: actor not Initiator or DL               → 403
  JUSTIFICATION_REQUIRED : downgrade without justification          → 422
```

---

### OP-03: Assign Owner

**Actor:** Initiator (User or Department Lead)  
**REQ:** REQ-ART-005, REQ-PERS-003, REQ-PERS-007  
**Note:** Typically part of OP-01 parameters. Standalone for post-creation Owner reassignment.  
**API:** `PUT /v1/artifacts/{artifact_id}/owners`

```
INPUT
  artifact_id       : UUID    — must exist in Draft state
  owner_user_ids[]  : UUID[]  — at least one; must pass DT-01 eligibility
  actor_user_id     : UUID    — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                               → 409 INVALID_LIFECYCLE_STATE
  actor is Initiator for the artifact                              → 403 INSUFFICIENT_PRIVILEGES
  each owner_user_id passes DT-01 for artifact.sensitivity_classification → 422 OWNER_NOT_ELIGIBLE

DB READS
  SELECT artifact WHERE artifact_id = ?
  SELECT "user" WHERE user_id IN (owner_user_ids) — confirm existence + actor_category

DB WRITES
  DELETE artifact_owner WHERE artifact_id = ?  — replace existing owners
  INSERT artifact_owner (artifact_id, owner_user_id, tenant_id, assigned_by_user_id=actor)

AUDIT
  event_type: ARTIFACT_OWNER_ASSIGNED
  fields: actor_id, artifact_id, owner_user_ids[]

ERROR CONDITIONS
  ARTIFACT_NOT_FOUND     : artifact not found                       → 404
  INVALID_LIFECYCLE_STATE: not Draft                                → 409
  INSUFFICIENT_PRIVILEGES: actor not Initiator                      → 403
  OWNER_NOT_ELIGIBLE     : fails DT-01                              → 422 + offending owner_user_id
```

---

## Phase 2 — Artifact Creation

---

### OP-04: Workflow Executes (AI Content Generation)

**Actor:** System / AI Teammate (under Initiator delegation)  
**REQ:** REQ-ACT-003, REQ-ART-001, REQ-ART-007, REQ-ART-008  
**FSM Transition:** Artifact T-01 (artifact created in Draft state)  
**Note:** This operation is invoked by the platform's workflow orchestration engine, not by a human actor directly.

```
INPUT
  rp_execution_id        : UUID   — parent release_package_execution (status=Running)
  blueprint_step_id      : UUID   — the blueprint_step producing this artifact
  ai_teammate_id         : UUID   — AI Teammate performing the step
  artifact_template_id   : UUID
  content_object_key     : string — MinIO object key for generated content
  sensitivity_classification : enum — resolved by OP-01 sensitivity cascade (DT-Sens)
  owner_user_ids[]       : UUID[] — from OP-01 config
  release_package_id     : UUID   — inherited from release_package_execution.release_package_id

GUARD CONDITIONS
  rp_execution.status = 'Running'                                  → 422 EXECUTION_NOT_RUNNING
  release_package.status IN ('Draft', 'In Progress')               → 422 RELEASE_PACKAGE_NOT_ACTIVE
  ai_teammate exists and is active                                  → 404 TEAMMATE_NOT_FOUND
  content_object_key references a valid MinIO object               → 422 CONTENT_MISSING
  artifact_template_id is valid and active                         → 404 TEMPLATE_NOT_FOUND

DB WRITES  (atomic transaction — all succeed or all rollback)
  INSERT artifact (
    tenant_id, department_id,
    initiator_id=rp_execution.initiator_user_id, initiator_type='User',
    ai_teammate_id, artifact_template_id, release_package_id,
    title,                     — derived from artifact_template pattern + sequence number
    content_object_key, content_preview,
    lifecycle_state='Draft',
    sensitivity_classification,
    created_date=now(), updated_date=now()
  )
  INSERT artifact_version (
    artifact_id, tenant_id, version_number=1,
    content_object_key, change_summary='Initial AI-generated draft',
    created_by_user_id=ai_teammate_id, creator_actor_category='AI Teammate',
    creator_persona_role='System', is_current=true, created_date=now()
  )
  INSERT artifact_owner per owner_user_id (artifact_id, owner_user_id, tenant_id,
    assigned_by_user_id=rp_execution.initiator_user_id)
  INSERT blueprint_step_execution (
    rp_execution_id, blueprint_step_id, artifact_id, completed_at=now()
  )
  — Outbox entry co-committed in same transaction for ARTIFACT_CREATED audit event

EVENTS EMITTED
  artifact.created → topic: artifact-lifecycle
  payload: { artifact_id, tenant_id, rp_execution_id, release_package_id,
             lifecycle_state='Draft', ai_teammate_id, sensitivity_classification }

AUDIT
  event_type: ARTIFACT_CREATED
  fields: artifact_id, ai_teammate_id, rp_execution_id, release_package_id,
          initiator_user_id, sensitivity_classification, artifact_template_id

ERROR CONDITIONS
  EXECUTION_NOT_RUNNING       : release_package_execution not Running  → 422
  RELEASE_PACKAGE_NOT_ACTIVE  : RP not Draft or In Progress            → 422
  CONTENT_MISSING             : MinIO object not found                  → 422
  TEMPLATE_NOT_FOUND          : artifact_template_id invalid or inactive → 404
  TEAMMATE_NOT_FOUND          : ai_teammate_id invalid or inactive      → 404
  RELEASE_PACKAGE_REQUIRED    : release_package_id null                 → 422
```

---

## Phase 2b — AI Polish Cycle and Review Setup

---

### OP-05: Manage AI Polish Cycle

**Note:** OP-05 covers the lifecycle management of the `ai_polish_cycle` entity: creation (APC-01), AI Review Sheet submission (APC-02), and cycle completion (APC-04/APC-05). The operations are logically grouped here but correspond to distinct API endpoints.

---

#### OP-05a: Create AI Polish Cycle

**Actor:** System (triggered by Owner action requesting a new cycle)  
**REQ:** REQ-POL-001 · ALS-RP1-00015-REQ §7  
**FSM Transition:** APC-01  
**API:** `POST /v1/artifacts/{artifact_id}/ai-polish-cycles`

```
INPUT
  artifact_id       : UUID  — must be in Draft state
  ai_teammate_id    : UUID  — AI Teammate assigned for this cycle
  actor_user_id     : UUID  — Owner requesting the cycle; from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                               → 409 INVALID_LIFECYCLE_STATE
  actor is Owner of the artifact                                   → 403 INSUFFICIENT_PRIVILEGES
  no ai_polish_cycle exists with status IN ('Active', 'Awaiting Owner Review')
    for this artifact (INV-C3)                                     → 409 CYCLE_ALREADY_IN_PROGRESS

DB WRITES
  INSERT ai_polish_cycle (
    artifact_id, tenant_id, ai_teammate_id,
    cycle_number = (SELECT COUNT(*) FROM ai_polish_cycle WHERE artifact_id=?) + 1,
    status='Active', created_at=now()
  )

AUDIT
  event_type: AI_POLISH_CYCLE_CREATED
  fields: artifact_id, ai_polish_cycle_id, ai_teammate_id, cycle_number, actor_id

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE    : artifact not in Draft               → 409
  INSUFFICIENT_PRIVILEGES    : actor not Owner                     → 403
  CYCLE_ALREADY_IN_PROGRESS  : active or awaiting-review cycle exists → 409
```

---

#### OP-05b: Submit AI Review Sheet

**Actor:** AI Teammate  
**REQ:** REQ-POL-002 · ALS-RP1-00015-REQ §7  
**FSM Transitions:** APC-02, ARS-02  
**API:** `POST /v1/artifacts/{artifact_id}/ai-polish-cycles/{cycle_id}/ai-review-sheet`

```
INPUT
  artifact_id           : UUID   — must be in Draft state
  ai_polish_cycle_id    : UUID   — must have status = 'Active'
  ai_teammate_id        : UUID   — from JWT / system context
  comments[]            : object[] — zero or more improvement comments
    .location_reference   : string? — optional pointer to artifact location
    .comment_text         : string  — improvement suggestion

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                               → 409 INVALID_LIFECYCLE_STATE
  ai_polish_cycle.status = 'Active'                                → 422 CYCLE_NOT_ACTIVE
  actor is AI Teammate (not human)                                 → 403 ACTOR_TYPE_MISMATCH
  no ai_review_sheet already exists for this cycle                 → 409 SHEET_ALREADY_EXISTS

DB WRITES  (atomic transaction)
  INSERT ai_review_sheet (
    ai_polish_cycle_id, artifact_id, ai_teammate_id,
    is_submitted=true, submitted_at=now()
  )
  INSERT ai_review_sheet_comment per comment entry (
    ai_review_sheet_id, sequence_number, location_reference,
    comment_text, decision=NULL, created_at=now()
  )
  UPDATE ai_polish_cycle SET status='Awaiting Owner Review', updated_at=now()

EVENTS EMITTED
  ai_review_sheet.submitted → topic: artifact-lifecycle
  payload: { artifact_id, ai_polish_cycle_id, ai_review_sheet_id, comment_count }

AUDIT
  event_type: AI_REVIEW_SHEET_SUBMITTED
  fields: artifact_id, ai_polish_cycle_id, ai_review_sheet_id, ai_teammate_id, comment_count

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE : artifact not in Draft                   → 409
  CYCLE_NOT_ACTIVE        : cycle not in Active status              → 422
  ACTOR_TYPE_MISMATCH     : actor is not AI Teammate                → 403
  SHEET_ALREADY_EXISTS    : ai_review_sheet already created for this cycle → 409
```

---

#### OP-05c: Complete AI Polish Cycle

**Actor:** Owner  
**REQ:** REQ-POL-005 · ALS-RP1-00015-REQ §7  
**FSM Transitions:** APC-04 (proceed) or APC-05 (request another cycle)  
**API:** `POST /v1/artifacts/{artifact_id}/ai-polish-cycles/{cycle_id}/complete`

```
INPUT
  artifact_id        : UUID  — must be in Draft state
  ai_polish_cycle_id : UUID  — must have status = 'Awaiting Owner Review'
  actor_user_id      : UUID  — Owner; from JWT
  next_action        : enum  — proceed_to_human_review | request_another_cycle

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                               → 409 INVALID_LIFECYCLE_STATE
  ai_polish_cycle.status = 'Awaiting Owner Review'                 → 422 CYCLE_NOT_AWAITING_REVIEW
  actor is Owner of the artifact                                   → 403 INSUFFICIENT_PRIVILEGES
  all ai_review_sheet_comment rows for this cycle have decision IS NOT NULL
    (DT-POL: all_comments_decided = true)                          → 422 UNDECIDED_COMMENTS_REMAIN

DB WRITES
  UPDATE ai_polish_cycle SET status='Completed', completed_at=now()
  — if next_action = 'request_another_cycle': inline OP-05a to create new cycle

AUDIT
  event_type: AI_POLISH_CYCLE_COMPLETED
  fields: artifact_id, ai_polish_cycle_id, next_action, actor_id

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE       : artifact not in Draft             → 409
  CYCLE_NOT_AWAITING_REVIEW     : cycle not in Awaiting Owner Review → 422
  INSUFFICIENT_PRIVILEGES       : actor not Owner                   → 403
  UNDECIDED_COMMENTS_REMAIN     : unprocessed ai comments remain    → 422
```

---

### OP-06: Record AI Comment Decision

**Actor:** Owner  
**REQ:** REQ-POL-003 · ALS-RP1-00015-REQ §7  
**FSM Transitions:** AC-02 (Accepted), AC-03 (Rejected)  
**API:** `PATCH /v1/artifacts/{artifact_id}/ai-polish-cycles/{cycle_id}/comments/{comment_id}/decision`

```
INPUT
  ai_comment_id   : UUID   — must reference an ai_review_sheet_comment (decision IS NULL)
  decision        : enum   — Accepted | Rejected
  actor_user_id   : UUID   — from JWT

GUARD CONDITIONS
  actor is Owner of the artifact                                   → 403 INSUFFICIENT_PRIVILEGES
  ai_review_sheet_comment.decision IS NULL                         → 409 COMMENT_ALREADY_DECIDED
  parent ai_review_sheet.is_submitted = true                       → 422 SHEET_NOT_SUBMITTED
  parent ai_polish_cycle.status = 'Awaiting Owner Review'          → 422 CYCLE_NOT_AWAITING_REVIEW

DB WRITES
  UPDATE ai_review_sheet_comment
    SET decision=?, decided_by_user_id=actor_user_id, decided_at=now()
  — evaluate DT-POL: if all comments now decided, no auto-action; Owner must call OP-05c

AUDIT
  event_type: AI_COMMENT_DECISION_RECORDED
  fields: artifact_id, ai_polish_cycle_id, ai_comment_id, decision, actor_id

ERROR CONDITIONS
  INSUFFICIENT_PRIVILEGES   : actor not Owner                       → 403
  COMMENT_ALREADY_DECIDED   : decision not null                     → 409
  SHEET_NOT_SUBMITTED       : parent sheet not submitted            → 422
  CYCLE_NOT_AWAITING_REVIEW : cycle not in correct state            → 422
  COMMENT_NOT_FOUND         : ai_comment_id not found               → 404
```

---

### OP-07: Revise Artifact from Accepted AI Comments

**Actor:** AI Teammate (invoked by system after Owner completes all comment decisions when at least one is Accepted)  
**REQ:** REQ-POL-004 · ALS-RP1-00015-REQ §7  
**API:** `POST /v1/artifacts/{artifact_id}/ai-polish-cycles/{cycle_id}/revise`

```
INPUT
  artifact_id            : UUID   — must be in Draft state
  ai_polish_cycle_id     : UUID   — the cycle whose Accepted comments are incorporated
  new_content_object_key : string — MinIO key for revised content
  change_summary         : string? — optional; auto-generated if absent
  ai_teammate_id         : UUID

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                               → 409 INVALID_LIFECYCLE_STATE
  at least one Accepted ai_review_sheet_comment exists for this cycle → 422 NO_ACCEPTED_COMMENTS
  all ai_review_sheet_comments have been decided (decision IS NOT NULL) → 422 UNDECIDED_COMMENTS_REMAIN
  actor is AI Teammate (not human)                                 → 403 ACTOR_TYPE_MISMATCH

DB WRITES  (atomic transaction)
  UPDATE artifact_version SET is_current=false
    WHERE artifact_id=? AND is_current=true
  INSERT artifact_version (
    artifact_id, tenant_id,
    version_number = (SELECT MAX(version_number) FROM artifact_version WHERE artifact_id=?) + 1,
    content_object_key=new_content_object_key,
    change_summary = provided or auto-generated,
    created_by_user_id=ai_teammate_id,
    creator_actor_category='AI Teammate',
    creator_persona_role='System',
    is_current=true, created_date=now()
  )
  UPDATE artifact SET content_object_key=new_content_object_key, updated_date=now()

AUDIT
  event_type: ARTIFACT_REVISED_BY_AI
  fields: artifact_id, ai_polish_cycle_id, ai_teammate_id, new_version_number, accepted_comment_count

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE   : artifact not in Draft                 → 409
  NO_ACCEPTED_COMMENTS      : no Accepted comments to incorporate   → 422
  UNDECIDED_COMMENTS_REMAIN : undecided comments exist              → 422
  ACTOR_TYPE_MISMATCH       : actor is not AI Teammate              → 403
  CONTENT_MISSING           : MinIO object not found                → 422
```

---

### OP-08: Set Allowed Users

**Actor:** Owner (must also hold Department Lead designation for Restricted Artifacts)  
**REQ:** REQ-GRANT-001, REQ-PERS-004a · ALS-RP1-00019-REQ §6  
**API:** `PUT /v1/artifacts/{artifact_id}/allowed-users`

```
INPUT
  artifact_id        : UUID     — must be Restricted + Draft state
  allowed_user_ids[] : UUID[]   — explicit list; replaces any existing list
  actor_user_id      : UUID     — from JWT

GUARD CONDITIONS
  artifact.sensitivity_classification = 'Restricted'               → 422 NOT_RESTRICTED_ARTIFACT
  artifact.lifecycle_state = 'Draft'                               → 409 INVALID_LIFECYCLE_STATE
  actor is Owner of the artifact AND holds Department Lead designation
    for artifact's Department                                       → 403 INSUFFICIENT_PRIVILEGES
  all allowed_user_ids reference valid, active users               → 422 USER_NOT_FOUND

DB WRITES  (atomic replace)
  DELETE artifact_access_rule
    WHERE artifact_id = ? AND rule_type = 'AllowedUser'
  INSERT artifact_access_rule per allowed_user_id (
    artifact_id, rule_type='AllowedUser',
    granted_to_user_id, granted_by_user_id=actor,
    review_interval_days=90, granted_at=now()
  )

AUDIT
  event_type: ARTIFACT_ALLOWED_USERS_SET
  fields: actor_id, artifact_id, allowed_user_count, allowed_user_ids[]

ERROR CONDITIONS
  NOT_RESTRICTED_ARTIFACT   : sensitivity != Restricted             → 422
  INVALID_LIFECYCLE_STATE   : not Draft                             → 409
  INSUFFICIENT_PRIVILEGES   : actor not Owner+DL                    → 403
  USER_NOT_FOUND            : any allowed_user_id invalid/inactive  → 422
```

---

### OP-09: Assign Reviewers

**Actor:** Owner  
**REQ:** REQ-REV-004, REQ-REV-005 · ALS-RP1-00015-REQ §8.1  
**API:** `PUT /v1/artifacts/{artifact_id}/reviewers`

```
INPUT
  artifact_id         : UUID     — must be in Draft state
  reviewer_user_ids[] : UUID[]   — at least one; pass DT-02 eligibility
  actor_user_id       : UUID     — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                               → 409 INVALID_LIFECYCLE_STATE
  actor is Owner of the artifact                                   → 403 INSUFFICIENT_PRIVILEGES
  reviewer_user_ids is non-empty (at least one)                    → 422 REVIEWER_REQUIRED
  each reviewer_user_id passes DT-02 for artifact.sensitivity_classification → 422 REVIEWER_NOT_ELIGIBLE
  if Restricted: each reviewer_user_id ∈ artifact_access_rule AllowedUser list → 422 REVIEWER_NOT_IN_ALLOWED_USERS
  no reviewer_user_id equals any artifact owner_user_id (INV-C6)   → 422 OWNER_CANNOT_BE_REVIEWER
  no reviewer_user_id is an AI Teammate                            → 422 AI_CANNOT_BE_REVIEWER

DB READS
  SELECT artifact_access_rule WHERE artifact_id=? AND rule_type='AllowedUser'  (if Restricted)
  SELECT artifact_owner WHERE artifact_id=?

DB WRITES
  DELETE artifact_staged_reviewer WHERE artifact_id = ?  — replace any prior staging
  INSERT artifact_staged_reviewer per reviewer_user_id (
    artifact_id, reviewer_user_id, tenant_id,
    staged_by_user_id=actor, staged_at=now()
  )

AUDIT
  event_type: ARTIFACT_REVIEWERS_STAGED
  fields: actor_id, artifact_id, reviewer_user_ids[]

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE       : not Draft                         → 409
  INSUFFICIENT_PRIVILEGES       : actor not Owner                   → 403
  REVIEWER_REQUIRED             : empty reviewer list               → 422
  REVIEWER_NOT_ELIGIBLE         : fails DT-02                       → 422 + offending reviewer_user_id
  REVIEWER_NOT_IN_ALLOWED_USERS : Restricted + not in allowed list  → 422 + offending reviewer_user_id
  OWNER_CANNOT_BE_REVIEWER      : owner_user_id in reviewer list    → 422
  AI_CANNOT_BE_REVIEWER         : AI Teammate in reviewer list      → 422
```

---

### OP-10: Configure Approval Aggregation Policy

**Actor:** Owner  
**REQ:** REQ-REV-020, REQ-REV-021 · ALS-RP1-00015-REQ §8.8  
**API:** `PATCH /v1/artifacts/{artifact_id}/approval-policy`

```
INPUT
  artifact_id      : UUID  — must be in Draft state
  approval_policy  : enum  — Unanimous | Majority
  actor_user_id    : UUID  — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                               → 409 INVALID_LIFECYCLE_STATE
  actor is Owner of the artifact                                   → 403 INSUFFICIENT_PRIVILEGES
  approval_policy is a valid enum value                            → 422 INVALID_POLICY

DB WRITES
  UPDATE artifact
    SET staged_approval_policy = ?,
        updated_date = now()
  — staged_approval_policy is copied to review.approval_policy atomically when OP-11 fires

AUDIT
  event_type: ARTIFACT_APPROVAL_POLICY_SET
  fields: actor_id, artifact_id, approval_policy

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE   : not Draft                             → 409
  INSUFFICIENT_PRIVILEGES   : actor not Owner                       → 403
  INVALID_POLICY            : unrecognized enum value               → 422
```

---

### OP-11: Submit Artifact for Review

**Actor:** Owner  
**REQ:** REQ-TRN-006, REQ-REV-001, REQ-REV-004, REQ-REV-005  
**FSM Transitions:** Artifact T-02; Review R-01; Review Sheet RS-01  
**API:** `POST /v1/artifacts/{artifact_id}/submit-for-review`

```
INPUT
  artifact_id     : UUID  — must be in Draft state
  actor_user_id   : UUID  — Owner; from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                               → 409 INVALID_LIFECYCLE_STATE
  actor is Owner of the artifact                                   → 403 INSUFFICIENT_PRIVILEGES
  actor passes DT-01 for artifact.sensitivity_classification       → 403 OWNER_NOT_ELIGIBLE
  at least one ai_polish_cycle with status = 'Completed' exists
    for this artifact (INV-C8)                                     → 422 AI_POLISH_CYCLE_REQUIRED
  artifact.staged_approval_policy IS NOT NULL (INV-C9)             → 422 APPROVAL_POLICY_REQUIRED
  at least one artifact_staged_reviewer record exists (INV-C6)    → 422 REVIEWER_REQUIRED
  each staged reviewer passes DT-02                                → 422 REVIEWER_NOT_ELIGIBLE
  if Restricted: each staged reviewer ∈ allowed_users list        → 422 REVIEWER_NOT_IN_ALLOWED_USERS
  no staged reviewer equals any artifact owner (INV-C6)           → 422 OWNER_CANNOT_BE_REVIEWER

DB READS
  SELECT artifact WHERE artifact_id = ?
  SELECT ai_polish_cycle WHERE artifact_id=? AND status='Completed' LIMIT 1
  SELECT artifact_staged_reviewer WHERE artifact_id = ?
  SELECT artifact_access_rule WHERE artifact_id=? AND rule_type='AllowedUser' (if Restricted)
  SELECT artifact_owner WHERE artifact_id = ?

DB WRITES  (atomic transaction)
  UPDATE artifact
    SET lifecycle_state='In Review',
        submitted_for_review_date=now(),
        staged_approval_policy=NULL,
        updated_date=now()
  INSERT review (
    review_id, tenant_id, artifact_id,
    artifact_version_number = (SELECT version_number FROM artifact_version
                                WHERE artifact_id=? AND is_current=true),
    owner_user_id=actor,
    approval_policy = artifact.staged_approval_policy,
    status='Open', created_date=now()
  )
  INSERT artifact_reviewer per staged reviewer (
    artifact_id, reviewer_user_id, review_id, tenant_id,
    is_active=true, assigned_at=now()
  )
  INSERT review_sheet per artifact_reviewer (
    review_sheet_id, review_id, reviewer_user_id,
    artifact_under_review_id=artifact_id,
    artifact_version_under_review = (current version_number),
    is_submitted=false, created_date=now()
  )
  DELETE artifact_staged_reviewer WHERE artifact_id = ?
  — Outbox entry co-committed for state transition audit event

EVENTS EMITTED
  artifact.submitted_for_review → topic: artifact-lifecycle
  payload: { artifact_id, tenant_id, review_id, reviewer_ids[], approval_policy }

AUDIT
  event_type: ARTIFACT_SUBMITTED_FOR_REVIEW
  fields: artifact_id, review_id, reviewer_ids[], approval_policy, actor_id,
          from_state='Draft', to_state='In Review'

ERROR CONDITIONS
  ARTIFACT_NOT_FOUND          : artifact not found                  → 404
  INVALID_LIFECYCLE_STATE     : not Draft                           → 409
  INSUFFICIENT_PRIVILEGES     : actor not Owner                     → 403
  OWNER_NOT_ELIGIBLE          : Owner fails DT-01 for sensitivity   → 403
  AI_POLISH_CYCLE_REQUIRED    : no completed AI Polish Cycle        → 422
  APPROVAL_POLICY_REQUIRED    : staged_approval_policy null         → 422
  REVIEWER_REQUIRED           : no staged reviewers                 → 422
  REVIEWER_NOT_ELIGIBLE       : staged reviewer fails DT-02         → 422 + offending reviewer_user_id
  REVIEWER_NOT_IN_ALLOWED_USERS: Restricted + not in allowed list   → 422 + offending reviewer_user_id
  OWNER_CANNOT_BE_REVIEWER    : owner in reviewer list              → 422

IDEMPOTENCY
  Idempotency key: X-Idempotency-Key header (UUID); server caches response for 24h
```

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
