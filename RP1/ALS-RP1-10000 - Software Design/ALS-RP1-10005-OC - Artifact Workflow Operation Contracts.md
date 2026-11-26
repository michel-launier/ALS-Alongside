# Artifact Workflow Operation Contracts

**Document ID:** ALS-RP1-10005-SDD
**Version:** 1.3.3
**Status:** Draft
**Date:** 2026-04-12
**Audience:** Engineering, Architecture

**Related Documents:**
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements
- ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements
- ALS-RP1-00019-REQ — Alongside Artifact Access Control Requirements
- ALS-RP1-00005-DATA — Alongside Data Model
- ALS-RP1-10003-SDD — Artifact State Machine Specification
- ALS-RP1-10004-SDD — Artifact Workflow Decision Tables
- ALS-RP1-90011-STD — Activity Specification Standard for Code Generation

> **Layer 3 — Operation Contracts**
> This document is Layer 3 of the five-layer specification defined in ALS-RP1-90011-STD. It provides
> a structured contract for every non-trivial operation in the Artifact workflow. Each contract
> specifies: actor, inputs, guard conditions (with failure responses), DB operations, Kafka events,
> audit entries, and error catalog. Field names match ALS-RP1-00005-DATA column names exactly.

---

## Table of Contents

1. [Phase 1 — Workflow Triggering](#phase-1--workflow-triggering)
   - OP-01: Trigger Workflow
   - OP-02: Set Sensitivity Classification
   - OP-03: Assign Owner
2. [Phase 2 — Artifact Creation](#phase-2--artifact-creation)
   - OP-04: Workflow Executes (AI Content Generation)
3. [Phase 2b — AI Pre-Review Cycle and Review Setup](#phase-2b--ai-polish-cycle-and-review-setup)
   - OP-05: Submit AI Review Sheet
   - OP-06: Record AI Comment Decision
   - OP-07: Revise Artifact from Accepted AI Comments
   - OP-08: Set Allowed Users
   - OP-09: Assign Reviewers
   - OP-10: Configure Approval Aggregation Policy
   - OP-11: Submit Artifact for Review
4. [Phase 3 — Review and Comment Disposition](#phase-3--review-and-comment-disposition)
   - OP-12: Submit Review Sheet
   - OP-13: Accept Comment Disposition
   - OP-14: Initiate Comment Discussion
   - OP-15: Post Discussion Entry
   - OP-16: Record Modified or Refused Disposition
5. [Phase 4 — Evaluate Votes and Decide](#phase-4--evaluate-votes-and-decide)
   - OP-17: Evaluate Aggregated Disposition Votes
   - OP-18: DL Override Review Outcome
   - OP-19: Create and Archive Review Package
   - OP-20: Approve Artifact (as-is)
   - OP-21: Approve Artifact with Revision
   - OP-22: Initiate Re-Review
6. [Phase 5 — Release Package Consistency Check](#phase-5--release-package-consistency-check)
   - OP-23: Trigger Release Package Consistency Check
   - OP-24: Record Owner Decision on Consistency Finding
   - OP-25: Consistency Direct Approve
   - OP-26: Auto-Approve After AI Post-Review
   - OP-27: DL Override AI Post-Review
7. [Phase 6 — Release Package Lifecycle](#phase-6--release-package-lifecycle)
   - OP-28: Instantiate Release Package from Template
   - OP-29: Mark Release Package In Progress
   - OP-30: Mark Release Package Complete
   - OP-31: Archive Release Package

---

## Phase 1 — Workflow Triggering

---

### OP-01: Trigger Workflow

**Actor:** Initiator (User or Department Lead)
**REQ:** REQ-ART-001, REQ-ART-007, REQ-PERS-001, REQ-PERS-002, REQ-ACT-012
**FSM Transition:** None (pre-artifact; initiates RP workflow execution)

```
INPUT
  blueprint_step_id      : UUID       — must reference an active blueprint_step
  release_package_id     : UUID       — mandatory; Release Package that owns this execution
  tenant_id              : UUID       — from JWT
  initiator_user_id      : UUID       — from JWT
  artifact_configs[]     : object[]   — one per Artifact the Workflow will produce
    .artifact_template_id  : UUID     — must exist and be active
    .sensitivity_classification : enum? — Public | Internal | Confidential | Restricted
                                          (optional; falls back to artifact workflow default
                                           (blueprint_step.default_sensitivity_classification),
                                           then artifact_template default, then platform default Internal)
    .owner_user_id[]       : UUID[]   — at least one; subject to OP-02/OP-03 eligibility

GUARD CONDITIONS
  blueprint_step exists and status = 'Active'                             → 404 if not found, 422 STEP_INACTIVE
  release_package.status IN ('Draft', 'In Progress')                      → 422 RELEASE_PACKAGE_NOT_ACTIVE
  release_package.tenant_id = JWT tenant_id                               → 403 TENANT_MISMATCH
  initiator_user_id is a User or Department Lead                          → 403 INITIATOR_NOT_ELIGIBLE
  for each artifact_config:
    if sensitivity_classification provided: valid enum value               → 422 INVALID_SENSITIVITY
    each owner_user_id passes DT-01 eligibility for resolved sensitivity   → 422 OWNER_NOT_ELIGIBLE

SENSITIVITY RESOLUTION (per artifact_config, in priority order)
  1. artifact_config.sensitivity_classification (if provided)
  2. blueprint_step.default_sensitivity_classification (if set)
  3. artifact_template.default_sensitivity_classification (if set)
  4. Platform default: Internal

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
  — if release_package.status = 'Draft': transition RP to 'In Progress' via OP-29 (inline)
  — artifact creation deferred to OP-04 (workflow execution step)

EVENTS EMITTED
  rp.execution.started → topic: workflow-lifecycle
  payload: { execution_id, release_package_id, tenant_id, initiator_user_id }

AUDIT
  event_type: RP_EXECUTION_STARTED
  fields: actor_id=initiator_user_id, execution_id, release_package_id, tenant_id

ERROR CONDITIONS
  STEP_NOT_FOUND              : blueprint_step_id not found                 → 404
  STEP_INACTIVE               : artifact workflow status != Active          → 422
  RELEASE_PACKAGE_NOT_FOUND   : release_package_id not found               → 404
  RELEASE_PACKAGE_NOT_ACTIVE  : RP status not Draft or In Progress         → 422
  TENANT_MISMATCH             : RP tenant_id ≠ JWT tenant_id               → 403
  INITIATOR_NOT_ELIGIBLE      : actor_category not User or Department Lead  → 403
  OWNER_NOT_ELIGIBLE          : owner fails DT-01 eligibility check         → 422 + offending owner_user_id
  INVALID_SENSITIVITY         : unrecognized sensitivity_classification value → 422

IDEMPOTENCY
  Idempotency key: X-Idempotency-Key header (UUID); server caches response for 24h
```

---

### OP-02: Set Sensitivity Classification

**Actor:** Initiator (User or Department Lead)
**REQ:** REQ-ART-016 · ALS-RP1-00015-REQ §3.3 · ALS-RP1-00019-REQ §2.2
**Note:** Typically performed as part of OP-01 parameters. Exposed as a standalone operation to support pre-execution configuration.

```
INPUT
  artifact_id                    : UUID  — must exist in Draft state
  sensitivity_classification     : enum  — Public | Internal | Confidential | Restricted
  actor_user_id                  : UUID  — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                            → 409 INVALID_LIFECYCLE_STATE
  actor is Initiator for the artifact's workflow execution      → 403 INSUFFICIENT_PRIVILEGES

DB READS
  SELECT artifact WHERE artifact_id = ? AND lifecycle_state = 'Draft'

DB WRITES
  UPDATE artifact SET sensitivity_classification = ?, updated_date = now()
  — if Owner no longer eligible under new classification: flag for re-assignment (application layer)

AUDIT
  event_type: ARTIFACT_SENSITIVITY_SET
  fields: actor_id, artifact_id, old_value, new_value

ERROR CONDITIONS
  ARTIFACT_NOT_IN_DRAFT  : lifecycle_state != Draft             → 409
  INVALID_SENSITIVITY    : unrecognized enum value              → 422
  INSUFFICIENT_PRIVILEGES: actor not Initiator                  → 403
```

---

### OP-03: Assign Owner

**Actor:** Initiator (User or Department Lead)
**REQ:** REQ-ART-005, REQ-PERS-003, REQ-PERS-007
**Note:** Typically part of OP-01 parameters. Standalone for post-creation assignment.

```
INPUT
  artifact_id       : UUID    — must exist in Draft state
  owner_user_ids[]  : UUID[]  — at least one; must pass DT-01 eligibility
  actor_user_id     : UUID    — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                            → 409 INVALID_LIFECYCLE_STATE
  actor is Initiator for the artifact                           → 403 INSUFFICIENT_PRIVILEGES
  each owner_user_id passes DT-01 for artifact.sensitivity_classification → 422 OWNER_NOT_ELIGIBLE

DB READS
  SELECT artifact WHERE artifact_id = ?
  SELECT "user" WHERE user_id IN (owner_user_ids) — confirm existence + actor_category

DB WRITES
  DELETE artifact_owner WHERE artifact_id = ? — replace existing owners
  INSERT artifact_owner (artifact_id, owner_user_id, tenant_id, assigned_by_user_id=actor)

AUDIT
  event_type: ARTIFACT_OWNER_ASSIGNED
  fields: actor_id, artifact_id, owner_user_ids[]

ERROR CONDITIONS
  ARTIFACT_NOT_FOUND     : artifact not found                   → 404
  INVALID_LIFECYCLE_STATE: not Draft                            → 409
  OWNER_NOT_ELIGIBLE     : fails DT-01                         → 422 + offending owner_user_id
```

---

## Phase 2 — Artifact Creation

---

### OP-04: Workflow Executes (AI Content Generation)

**Actor:** System / AI Teammate (under Initiator delegation)
**REQ:** REQ-ACT-003, REQ-ART-001, REQ-ART-007, REQ-ART-008
**FSM Transition:** T-01 (artifact created in Draft state)

```
INPUT
  rp_execution_id       : UUID   — parent release_package_execution
  blueprint_step_id     : UUID   — the artifact workflow (`blueprint_step`) producing this artifact
  ai_teammate_id        : UUID   — AI Teammate performing the step
  artifact_template_id  : UUID
  content_object_key    : string — MinIO object key for generated content
  sensitivity_classification : enum — resolved by OP-01 sensitivity cascade
  owner_user_ids[]      : UUID[] — from OP-01 config
  release_package_id    : UUID   — inherited from release_package_execution.release_package_id

GUARD CONDITIONS
  rp_execution.status = 'Running'                               → 422 EXECUTION_NOT_RUNNING
  release_package.status IN ('Draft', 'In Progress')            → 422 RELEASE_PACKAGE_NOT_ACTIVE
  ai_teammate exists and is active                              → 404 TEAMMATE_NOT_FOUND
  content_object_key references a valid MinIO object            → 422 CONTENT_MISSING

DB WRITES
  INSERT artifact (
    tenant_id, department_id, initiator_id, initiator_type,
    ai_teammate_id, artifact_template_id, release_package_id,
    title, content_object_key, lifecycle_state='Draft',
    sensitivity_classification, created_date=now(), updated_date=now()
  )
  INSERT artifact_version (
    artifact_id, tenant_id, version_number=1,
    content_object_key, change_summary='Initial AI-generated draft',
    created_by_user_id=ai_teammate_id, creator_actor_category='AI Teammate',
    creator_persona_role='System', is_current=true
  )
  INSERT artifact_owner per owner_user_id (from OP-01 config)
  INSERT blueprint_step_execution (rp_execution_id, blueprint_step_id, artifact_id, completed_at=now())

EVENTS EMITTED
  artifact.created → topic: artifact-lifecycle
  payload: { artifact_id, tenant_id, rp_execution_id, release_package_id, lifecycle_state='Draft' }

AUDIT
  event_type: ARTIFACT_CREATED
  fields: artifact_id, ai_teammate_id, rp_execution_id, release_package_id, initiator_user_id, sensitivity_classification

ERROR CONDITIONS
  EXECUTION_NOT_RUNNING       : release_package_execution not in Running state → 422
  RELEASE_PACKAGE_NOT_ACTIVE  : RP not Draft or In Progress        → 422
  CONTENT_MISSING             : MinIO object not found             → 422
  TEMPLATE_NOT_FOUND          : artifact_template_id invalid       → 404
  TEAMMATE_NOT_FOUND          : ai_teammate_id invalid or inactive  → 404
```

---

## Phase 2b — AI Pre-Review Cycle and Review Setup

---

### OP-05: Submit AI Review Sheet

**Actor:** AI Teammate
**REQ:** REQ-POL-002, ALS-RP1-00015-REQ §7
**FSM Transition:** APC-02

```
INPUT
  artifact_id           : UUID   — must be in Draft state
  ai_polish_cycle_id    : UUID   — active cycle for this artifact (ai_polish_cycle.status = 'Active')
  ai_teammate_id        : UUID   — from JWT / system context
  comments[]            : object[] — zero or more improvement comments
    .location_reference   : string? — optional pointer to artifact location
    .comment_text         : string  — improvement suggestion

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                            → 409 INVALID_LIFECYCLE_STATE
  ai_polish_cycle.status = 'Active'                            → 422 CYCLE_NOT_ACTIVE
  actor is AI Teammate (not human)                             → 403 ACTOR_TYPE_MISMATCH

DB WRITES
  INSERT ai_review_sheet (ai_polish_cycle_id, artifact_id, ai_teammate_id, is_submitted=true, submitted_at=now())
  INSERT ai_review_sheet_comment per comment entry
  UPDATE ai_polish_cycle SET status='Awaiting Owner Review'

EVENTS EMITTED
  ai_review_sheet.submitted → topic: artifact-lifecycle
  payload: { artifact_id, ai_polish_cycle_id, comment_count }

AUDIT
  event_type: AI_REVIEW_SHEET_SUBMITTED
  fields: artifact_id, ai_polish_cycle_id, ai_teammate_id, comment_count

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE : artifact not in Draft              → 409
  CYCLE_NOT_ACTIVE        : cycle not in Active status         → 422
```

---

### OP-06: Record AI Comment Decision

**Actor:** Owner
**REQ:** REQ-POL-003, ALS-RP1-00015-REQ §7

```
INPUT
  ai_comment_id   : UUID   — must reference an undecided ai_review_sheet_comment (decision IS NULL)
  decision        : enum   — Accepted | Rejected
  actor_user_id   : UUID   — from JWT

GUARD CONDITIONS
  actor is Owner of the artifact                               → 403 INSUFFICIENT_PRIVILEGES
  ai_comment.decision IS NULL (not yet decided)                → 409 COMMENT_ALREADY_DECIDED
  parent ai_review_sheet.is_submitted = true                   → 422 SHEET_NOT_SUBMITTED

DB WRITES
  UPDATE ai_review_sheet_comment SET decision=?, decided_by_user_id=actor_user_id, decided_at=now()

AUDIT
  event_type: AI_COMMENT_DECISION_RECORDED
  fields: artifact_id, ai_comment_id, decision, actor_id

ERROR CONDITIONS
  INSUFFICIENT_PRIVILEGES   : actor not Owner                  → 403
  COMMENT_ALREADY_DECIDED   : decision not null                → 409
```

---

### OP-07: Revise Artifact from Accepted AI Comments

**Actor:** AI Teammate (triggered by system after Owner completes all decisions)
**REQ:** REQ-POL-004, ALS-RP1-00015-REQ §7

```
INPUT
  artifact_id           : UUID   — must be in Draft state
  ai_polish_cycle_id    : UUID   — the cycle whose Accepted comments are being incorporated
  new_content_object_key : string — MinIO key for revised content
  ai_teammate_id        : UUID

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                           → 409 INVALID_LIFECYCLE_STATE
  at least one Accepted ai_review_sheet_comment exists         → 422 NO_ACCEPTED_COMMENTS
  all ai_review_sheet_comments have been decided               → 422 UNDECIDED_COMMENTS_REMAIN

DB WRITES
  INSERT artifact_version (version_number=N+1, content_object_key=new, is_current=true)
  UPDATE previous artifact_version SET is_current=false
  UPDATE artifact SET content_object_key=new, updated_date=now()

AUDIT
  event_type: ARTIFACT_REVISED_BY_AI
  fields: artifact_id, ai_polish_cycle_id, ai_teammate_id, new_version_number

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE   : artifact not in Draft            → 409
  NO_ACCEPTED_COMMENTS      : nothing to incorporate           → 422
```

---

### OP-08: Set Allowed Users

**Actor:** Owner (must be Department Lead for Restricted Artifacts)
**REQ:** REQ-GRANT-001, REQ-PERS-004a, ALS-RP1-00019-REQ §6

```
INPUT
  artifact_id        : UUID     — must be Restricted + Draft state
  allowed_user_ids[] : UUID[]   — explicit list; replaces any existing list
  actor_user_id      : UUID     — from JWT

GUARD CONDITIONS
  artifact.sensitivity_classification = 'Restricted'           → 422 NOT_RESTRICTED_ARTIFACT
  artifact.lifecycle_state = 'Draft'                           → 409 INVALID_LIFECYCLE_STATE
  actor is Owner of the artifact AND is Department Lead        → 403 INSUFFICIENT_PRIVILEGES
  all allowed_user_ids reference valid active users            → 422 USER_NOT_FOUND

DB WRITES
  DELETE artifact_access_rule WHERE artifact_id = ? AND rule_type = 'AllowedUser'
  INSERT artifact_access_rule per allowed_user_id (rule_type='AllowedUser', granted_by=actor)

AUDIT
  event_type: ARTIFACT_ALLOWED_USERS_SET
  fields: actor_id, artifact_id, allowed_user_count, allowed_user_ids[]

ERROR CONDITIONS
  NOT_RESTRICTED_ARTIFACT   : sensitivity != Restricted        → 422
  INVALID_LIFECYCLE_STATE   : not Draft                        → 409
  INSUFFICIENT_PRIVILEGES   : actor not Owner+DL               → 403
  USER_NOT_FOUND            : any allowed_user_id invalid      → 422
```

---

### OP-09: Assign Reviewers

**Actor:** Owner
**REQ:** REQ-REV-004, REQ-REV-005, ALS-RP1-00015-REQ §8.1

```
INPUT
  artifact_id         : UUID     — must be in Draft state
  reviewer_user_ids[] : UUID[]   — at least one; pass DT-02 eligibility
  actor_user_id       : UUID     — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                           → 409 INVALID_LIFECYCLE_STATE
  actor is Owner of the artifact                               → 403 INSUFFICIENT_PRIVILEGES
  each reviewer_user_id passes DT-02 for artifact.sensitivity_classification → 422 REVIEWER_NOT_ELIGIBLE
  if Restricted: each reviewer_user_id ∈ allowed_users        → 422 REVIEWER_NOT_IN_ALLOWED_USERS
  Owner must not be listed as a Reviewer                       → 422 OWNER_CANNOT_BE_REVIEWER

DB READS
  SELECT artifact_access_rule WHERE artifact_id=? AND rule_type='AllowedUser' (if Restricted)

DB WRITES
  — Reviewers are staged in artifact_staged_reviewer (ALS-RP1-00005-DATA v1.8.0)
  — and committed to artifact_reviewer atomically when OP-11 executes.
  DELETE artifact_staged_reviewer WHERE artifact_id = ?   — replace any prior staging
  INSERT artifact_staged_reviewer per reviewer_user_id (artifact_id, reviewer_user_id, tenant_id, staged_by_user_id=actor)

AUDIT
  event_type: ARTIFACT_REVIEWERS_STAGED
  fields: actor_id, artifact_id, reviewer_user_ids[]

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE      : not Draft                     → 409
  INSUFFICIENT_PRIVILEGES      : actor not Owner               → 403
  REVIEWER_NOT_ELIGIBLE        : fails DT-02                   → 422 + offending reviewer_user_id
  REVIEWER_NOT_IN_ALLOWED_USERS: Restricted + not in list      → 422 + offending reviewer_user_id
  OWNER_CANNOT_BE_REVIEWER     : owner_user_id in reviewer list → 422
```

---

### OP-10: Configure Approval Aggregation Policy

**Actor:** Owner
**REQ:** REQ-REV-020, REQ-REV-021, ALS-RP1-00015-REQ §8.8

```
INPUT
  artifact_id      : UUID  — must be in Draft state
  approval_policy  : enum  — Unanimous | Majority
  actor_user_id    : UUID  — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                           → 409 INVALID_LIFECYCLE_STATE
  actor is Owner of the artifact                               → 403 INSUFFICIENT_PRIVILEGES

DB WRITES
  — staged_approval_policy is stored on the artifact (ALS-RP1-00005-DATA v1.8.0);
  — copied to review.approval_policy when OP-11 executes.
  UPDATE artifact SET staged_approval_policy = ?, updated_date = now()

AUDIT
  event_type: ARTIFACT_APPROVAL_POLICY_SET
  fields: actor_id, artifact_id, approval_policy

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE   : not Draft                        → 409
  INSUFFICIENT_PRIVILEGES   : actor not Owner                  → 403
  INVALID_POLICY            : unrecognized enum value          → 422
```

---

### OP-11: Submit Artifact for Review

**Actor:** Owner
**REQ:** REQ-TRN-006, REQ-REV-004, REQ-REV-005
**FSM Transition:** Artifact T-02; Review R-01; Review Sheet RS-01

```
INPUT
  artifact_id      : UUID   — must be in Draft state
  actor_user_id    : UUID   — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                           → 409 INVALID_LIFECYCLE_STATE
  actor is Owner of the artifact                               → 403 INSUFFICIENT_PRIVILEGES
  at least one row in artifact_staged_reviewer for this artifact → 422 NO_REVIEWERS_ASSIGNED
  artifact.staged_approval_policy IS NOT NULL                  → 422 NO_APPROVAL_POLICY
  if Restricted: allowed_users defined (OP-08 completed)      → 422 NO_ALLOWED_USERS_DEFINED
  all staged reviewers pass current DT-02 check               → 422 REVIEWER_NOT_ELIGIBLE

DB WRITES (single transaction)
  UPDATE artifact SET lifecycle_state='In Review', submitted_for_review_date=now()
  INSERT review (
    tenant_id, artifact_id, artifact_version_number=current,
    owner_user_id=actor, approval_policy=artifact.staged_approval_policy,
    status='Open', created_date=now()
  )
  INSERT artifact_reviewer per row in artifact_staged_reviewer (review_id=new, is_active=true)
  INSERT review_sheet per row in artifact_staged_reviewer (
    artifact_id=<new review sheet artifact_id>,  — review_sheet.artifact_id references its own Artifact identity
    review_id=new, reviewer_user_id, artifact_under_review_id=artifact_id,
    artifact_version_under_review=current, is_submitted=false
  )
  DELETE artifact_staged_reviewer WHERE artifact_id = ?   — consume staging records

EVENTS EMITTED
  artifact.submitted_for_review → topic: artifact-lifecycle
  payload: { artifact_id, review_id, reviewer_ids[], approval_policy, tenant_id }

AUDIT
  event_type: ARTIFACT_SUBMITTED_FOR_REVIEW
  fields: actor_id, artifact_id, review_id, reviewer_ids[], approval_policy

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE      : not Draft                     → 409
  INSUFFICIENT_PRIVILEGES      : actor not Owner               → 403
  NO_REVIEWERS_ASSIGNED        : no staged reviewers           → 422
  NO_APPROVAL_POLICY           : policy not configured         → 422
  NO_ALLOWED_USERS_DEFINED     : Restricted + no allowed users → 422
  REVIEWER_NOT_ELIGIBLE        : re-check fails                → 422 + offending reviewer_user_id

IDEMPOTENCY
  Idempotency key: X-Idempotency-Key header; deduplicate on (artifact_id, actor_user_id, submitted_for_review_date::date)
```

---

## Phase 3 — Review and Comment Disposition

---

### OP-12: Submit Review Sheet

**Actor:** Reviewer
**REQ:** REQ-RS-003, REQ-RS-004, REQ-RS-005
**FSM Transition:** Review Sheet RS-02

```
INPUT
  review_sheet_id   : UUID   — must belong to actor and be in Open state
  disposition_vote  : enum   — Approved | Request Re-Review | Rejected
  actor_user_id     : UUID   — from JWT

GUARD CONDITIONS
  review_sheet.reviewer_user_id = actor_user_id                → 403 INSUFFICIENT_PRIVILEGES
  review_sheet.is_submitted = false                            → 409 ALREADY_SUBMITTED
  if disposition_vote IN ('Request Re-Review', 'Rejected'):
    at least one review_sheet_comment exists on this sheet     → 422 COMMENT_REQUIRED_FOR_VOTE
  parent review.status = 'Open'                                → 409 REVIEW_NOT_OPEN

DB WRITES (single transaction)
  UPDATE review_sheet SET
    disposition_vote=?, is_submitted=true, submitted_at=now(), updated_date=now()
  — evaluate thresholds immediately after (triggers OP-17 async or inline)

EVENTS EMITTED
  review_sheet.submitted → topic: review-lifecycle
  payload: { review_sheet_id, review_id, artifact_id, disposition_vote, reviewer_user_id }

NOTIFICATION
  notify artifact owner_user_id: "Review Sheet submitted by [reviewer]"

AUDIT
  event_type: REVIEW_SHEET_SUBMITTED
  fields: actor_id, review_sheet_id, review_id, artifact_id, disposition_vote

ERROR CONDITIONS
  INSUFFICIENT_PRIVILEGES   : sheet does not belong to actor   → 403
  ALREADY_SUBMITTED         : is_submitted = true              → 409
  COMMENT_REQUIRED_FOR_VOTE : Re-Review or Rejected with 0 comments → 422
  REVIEW_NOT_OPEN           : review.status != Open            → 409
```

---

### OP-13: Accept Comment Disposition

**Actor:** Owner
**REQ:** REQ-RS-010, REQ-PERS-010
**FSM Transition:** Review Sheet Comment C-02

```
INPUT
  comment_id      : UUID   — must be Undisposed
  actor_user_id   : UUID   — from JWT

GUARD CONDITIONS
  actor is Owner of the artifact under review                  → 403 INSUFFICIENT_PRIVILEGES
  review_sheet_comment.disposition IS NULL                     → 409 ALREADY_DISPOSED
  parent review_sheet.is_submitted = true                      → 422 SHEET_NOT_SUBMITTED

DB WRITES
  UPDATE review_sheet_comment SET
    disposition='Accepted',
    disposition_set_by_user_id=actor_user_id,
    disposition_set_at=now(),
    updated_date=now()

AUDIT
  event_type: COMMENT_DISPOSITION_RECORDED
  fields: actor_id, comment_id, disposition='Accepted', artifact_id

ERROR CONDITIONS
  INSUFFICIENT_PRIVILEGES   : actor not Owner                  → 403
  ALREADY_DISPOSED          : disposition not null             → 409
  SHEET_NOT_SUBMITTED       : sheet not yet submitted          → 422
```

---

### OP-14: Initiate Comment Discussion

**Actor:** Owner
**REQ:** REQ-PERS-010, REQ-PERS-011, ALS-RP1-00017-REQ §3.2

```
INPUT
  comment_id       : UUID   — must be Undisposed
  initial_entry    : string — first discussion entry text (Owner's message)
  actor_user_id    : UUID   — from JWT

GUARD CONDITIONS
  actor is Owner of the artifact under review                  → 403 INSUFFICIENT_PRIVILEGES
  review_sheet_comment.disposition IS NULL                     → 409 ALREADY_DISPOSED
  parent review_sheet.is_submitted = true                      → 422 SHEET_NOT_SUBMITTED
  no existing discussion entries on this comment (discussion not yet open) → 409 DISCUSSION_ALREADY_EXISTS

DB READS
  SELECT review_sheet_comment WHERE comment_id = ?
  SELECT artifact_owner WHERE artifact_id = ? — verify ownership

DB WRITES
  INSERT comment_discussion_entry (
    comment_id, review_sheet_id, tenant_id,
    posted_by_user_id=actor_user_id, actor_category,
    entry_text=initial_entry, created_date=now()
  )

NOTIFICATION
  notify reviewer_user_id: "Owner has opened a discussion on your comment"

AUDIT
  event_type: COMMENT_DISCUSSION_INITIATED
  fields: actor_id, comment_id, review_sheet_id, artifact_id

ERROR CONDITIONS
  INSUFFICIENT_PRIVILEGES      : actor not Owner               → 403
  ALREADY_DISPOSED             : disposition already set       → 409
  DISCUSSION_ALREADY_EXISTS    : entries already exist         → 409
```

---

### OP-15: Post Discussion Entry

**Actor:** Owner or Reviewer
**REQ:** ALS-RP1-00017-REQ §3.2

```
INPUT
  comment_id      : UUID   — discussion thread on this comment
  entry_text      : string — message body
  actor_user_id   : UUID   — from JWT

GUARD CONDITIONS
  actor is Owner of artifact OR is the Reviewer who authored the parent review_sheet → 403
  review_sheet_comment.disposition IS NULL (discussion open)   → 409 DISCUSSION_CLOSED
  at least one prior entry exists (discussion was initiated)   → 422 DISCUSSION_NOT_INITIATED

DB WRITES
  INSERT comment_discussion_entry (
    comment_id, review_sheet_id, tenant_id,
    posted_by_user_id=actor_user_id, actor_category,
    entry_text, created_date=now()
  )
  — No UPDATE or DELETE permitted on this table (append-only)

AUDIT
  event_type: DISCUSSION_ENTRY_POSTED
  fields: actor_id, comment_id, entry_length

ERROR CONDITIONS
  INSUFFICIENT_PRIVILEGES      : actor not Owner or relevant Reviewer → 403
  DISCUSSION_CLOSED            : comment already disposed      → 409
  DISCUSSION_NOT_INITIATED     : no prior entries              → 422
```

---

### OP-16: Record Modified or Refused Disposition

**Actor:** Owner
**REQ:** REQ-RS-010, REQ-PERS-010
**FSM Transitions:** Review Sheet Comment C-03 (Modified), C-04 (Refused)

```
INPUT
  comment_id                  : UUID   — must be Undisposed
  disposition                 : enum   — Modified | Refused
  modification_description    : string — required if disposition = Modified
  disposition_justification   : string — required if disposition = Refused
  actor_user_id               : UUID   — from JWT

GUARD CONDITIONS
  actor is Owner of the artifact under review                  → 403 INSUFFICIENT_PRIVILEGES
  review_sheet_comment.disposition IS NULL                     → 409 ALREADY_DISPOSED
  parent review_sheet.is_submitted = true                      → 422 SHEET_NOT_SUBMITTED
  at least one comment_discussion_entry exists (DT-07)         → 422 DISCUSSION_REQUIRED
  if Modified: modification_description is non-empty           → 422 DESCRIPTION_REQUIRED
  if Refused: disposition_justification is non-empty           → 422 JUSTIFICATION_REQUIRED

DB WRITES
  UPDATE review_sheet_comment SET
    disposition=?,
    modification_description=? (if Modified),
    disposition_justification=? (if Refused),
    disposition_set_by_user_id=actor_user_id,
    disposition_set_at=now(),
    updated_date=now()

AUDIT
  event_type: COMMENT_DISPOSITION_RECORDED
  fields: actor_id, comment_id, disposition, artifact_id

ERROR CONDITIONS
  INSUFFICIENT_PRIVILEGES   : actor not Owner                  → 403
  ALREADY_DISPOSED          : disposition not null             → 409
  DISCUSSION_REQUIRED       : no discussion entries exist      → 422
  DESCRIPTION_REQUIRED      : modification_description missing → 422
  JUSTIFICATION_REQUIRED    : disposition_justification missing → 422
```

---

## Phase 4 — Evaluate Votes and Decide

---

### OP-17: Evaluate Aggregated Disposition Votes

**Actor:** System (triggered after each OP-12 submission)
**REQ:** REQ-REV-020, REQ-REV-021, ALS-RP1-00015-REQ §8.8
**Decision Tables:** DT-03 (Unanimous), DT-04 (Majority), DT-05 (Impasse), DT-06 (Routing)

```
INPUT
  review_id        : UUID   — current Open review cycle

GUARD CONDITIONS
  review.status = 'Open'                                       → no-op if not Open

COMPUTATION
  1. Count active reviewers: N = COUNT(*) FROM artifact_reviewer WHERE review_id=? AND is_active=true
  2. Count submitted sheets: submitted = COUNT(*) FROM review_sheet WHERE review_id=? AND is_submitted=true
  3. If submitted < N: evaluation deferred (not all sheets in)
  4. Count undisposed comments:
     undisposed = COUNT(*) FROM review_sheet_comment rsc
       JOIN review_sheet rs ON rsc.review_sheet_id = rs.review_sheet_id
       WHERE rs.review_id=? AND rsc.disposition IS NULL
  5. If undisposed > 0: evaluation deferred (not all comments disposed)
  6. Tally votes: approved_count, re_review_count, rejected_count
  7. Apply DT-03 or DT-04 based on review.approval_policy
  8. Apply DT-05 to detect impasse
  9. If outcome determined: apply DT-06 to route to OP-18/OP-19/OP-20/OP-21/OP-22

DB WRITES (conditional on outcome)
  If impasse: UPDATE review SET status='Impasse'
  Otherwise: proceed to relevant downstream operation

EVENTS EMITTED
  review.evaluation_complete → topic: review-lifecycle
  payload: { review_id, artifact_id, outcome, policy }

AUDIT
  event_type: REVIEW_VOTES_EVALUATED
  fields: review_id, artifact_id, policy, outcome, vote_counts
```

---

### OP-18: DL Override Review Outcome

**Actor:** Department Lead
**REQ:** REQ-REV-017, REQ-REV-018
**Decision Table:** DT-09
**FSM Transitions:** Review R-04; Artifact T-07 (In Review → AI Post-Review) or T-08 (In Review → Archived)
**Note:** The Approve override path (T-07) routes to `AI Post-Review`, not directly to `Approved`.
The AI Post-Review gate is non-bypassable from the Review phase; use OP-27 to override the CR gate.

```
INPUT
  review_id      : UUID   — must be in Open or Impasse status
  override_action: enum   — Approve | Archive
  justification  : string — mandatory; non-empty
  actor_user_id  : UUID   — from JWT

GUARD CONDITIONS
  review.status IN ('Open', 'Impasse')                         → 409 REVIEW_NOT_OVERRIDABLE
  actor passes DT-09 (is DL for artifact's department)         → 403 INSUFFICIENT_PRIVILEGES
  justification is non-empty                                   → 422 JUSTIFICATION_REQUIRED

DB WRITES (single transaction)
  INSERT dl_override (tenant_id, review_id, artifact_id, dl_user_id=actor_user_id, override_action,
    justification, prior_review_status=review.status, created_date=now())
  UPDATE review SET status='Closed', closed_date=now()
  If Approve: proceed to OP-19 then OP-20 (cycle_outcome='DL Override Approved')
    — OP-20 sets lifecycle_state='AI Post-Review'; triggers OP-23
  If Archive: proceed to OP-19 then artifact T-08 (cycle_outcome='DL Override Archived')

EVENTS EMITTED
  review.dl_override → topic: review-lifecycle (priority=ELEVATED)
  payload: { review_id, artifact_id, override_action, actor_user_id }

AUDIT
  event_type: DL_OVERRIDE_EXECUTED
  priority: ELEVATED
  fields: actor_id, review_id, artifact_id, override_action, justification

ERROR CONDITIONS
  REVIEW_NOT_OVERRIDABLE    : status Closed                    → 409
  INSUFFICIENT_PRIVILEGES   : fails DT-09                      → 403
  JUSTIFICATION_REQUIRED    : empty justification              → 422
```

---

### OP-19: Create and Archive Review Package

**Actor:** System (automatic; triggered after review cycle concludes)
**REQ:** REQ-TRN-002a, REQ-RS-STR-001, ALS-RP1-00017-REQ §7
**FSM Transition:** Creates `review_package` record

```
INPUT
  review_id        : UUID
  cycle_outcome    : enum — Approved | Approved with Changes | Request Re-Review | Rejected | DL Override Approved | DL Override Archived

GUARD CONDITIONS
  review.status = 'Closed'                                     → 422 REVIEW_NOT_CLOSED

DB WRITES (single transaction)
  INSERT review_package (
    tenant_id, review_id, artifact_id,
    artifact_version_number=current,
    cycle_outcome=?,
    archived_at=now(), created_date=now()
  )
  UPDATE artifact SET review_package_id=new_review_package_id, updated_date=now()

AUDIT
  event_type: REVIEW_PACKAGE_CREATED
  fields: review_package_id, review_id, artifact_id, cycle_outcome
```

---

### OP-20: Approve Artifact (as-is) — Enter AI Post-Review

**Actor:** Owner (or System following DL Override)
**REQ:** REQ-REV-012-a, REQ-RPCK-001
**FSM Transition:** Artifact T-03 (In Review → AI Post-Review)
**Note:** Approval threshold met with no Accepted/Modified comments routes to `AI Post-Review`,
not directly to `Approved`. The AI Post-Review gate is mandatory; use OP-26/OP-27 to exit it.

```
INPUT
  artifact_id     : UUID   — must be In Review
  actor_user_id   : UUID   — from JWT (Owner or System for DL Override path)

GUARD CONDITIONS
  artifact.lifecycle_state = 'In Review'                       → 409 INVALID_LIFECYCLE_STATE
  approval threshold met (DT-03 or DT-04) with no Accepted/Modified comments → 422 THRESHOLD_NOT_MET
  all review_sheet_comments disposed                           → 422 UNDISPOSED_COMMENTS_REMAIN

DB WRITES (single transaction)
  UPDATE artifact SET lifecycle_state='AI Post-Review', updated_date=now()
  — approved_date is NOT set here; set by OP-26 or OP-27 when artifact exits AI Post-Review

EVENTS EMITTED
  artifact.entered_consistency_review → topic: artifact-lifecycle
  payload: { artifact_id, tenant_id, review_id, release_package_id, transition='T-03' }

AUDIT
  event_type: ARTIFACT_ENTERED_CONSISTENCY_REVIEW
  fields: actor_id, artifact_id, review_id, transition='T-03'

DOWNSTREAM
  Trigger OP-23 (Release Package Consistency Check) immediately after state transition
```

---

### OP-21: Approve Artifact with Revision — Enter AI Post-Review

**Actor:** Owner (or System following DL Override)
**REQ:** REQ-REV-012-b, REQ-RPCK-001
**FSM Transition:** Artifact T-04 (In Review → AI Post-Review)
**Note:** Revision is incorporated and a new version is created; the revised artifact enters
`AI Post-Review` (not `Approved`) so the new content is checked for RP coherency.

```
INPUT
  artifact_id              : UUID   — must be In Review
  new_content_object_key   : string — MinIO key for revised content incorporating comments
  actor_user_id            : UUID   — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'In Review'                       → 409 INVALID_LIFECYCLE_STATE
  approval threshold met (DT-03 or DT-04)                      → 422 THRESHOLD_NOT_MET
  at least one Accepted or Modified comment across all sheets  → 422 NO_COMMENTS_TO_INCORPORATE
  all review_sheet_comments disposed                           → 422 UNDISPOSED_COMMENTS_REMAIN

DB WRITES (single transaction)
  UPDATE artifact_version SET is_current=false WHERE artifact_id=? AND is_current=true
  INSERT artifact_version (version_number=N+1, content_object_key=new, is_current=true,
    created_by_user_id=actor, creator_persona_role='Owner',
    change_summary='Incorporates review comments; entering AI Post-Review')
  UPDATE artifact SET
    content_object_key=new,
    lifecycle_state='AI Post-Review',
    updated_date=now()
  — approved_date is NOT set here; set by OP-26 or OP-27 when artifact exits AI Post-Review

EVENTS EMITTED
  artifact.entered_consistency_review → topic: artifact-lifecycle
  payload: { artifact_id, tenant_id, review_id, release_package_id, new_version_number, transition='T-04' }

AUDIT
  event_type: ARTIFACT_ENTERED_CONSISTENCY_REVIEW
  fields: actor_id, artifact_id, review_id, new_version_number, transition='T-04'

DOWNSTREAM
  Trigger OP-23 (Release Package Consistency Check) immediately after state transition
```

---

### OP-22: Initiate Re-Review

**Actor:** Owner
**REQ:** REQ-REV-014, ALS-RP1-00015-REQ §8.4
**FSM Transition:** Artifact T-06

```
INPUT
  artifact_id              : UUID    — must be In Review
  new_content_object_key   : string  — MinIO key for revised content
  curated_reviewer_ids[]   : UUID[]  — subset of prior reviewers who voted Re-Review
  actor_user_id            : UUID    — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'In Review'                       → 409 INVALID_LIFECYCLE_STATE
  re-review threshold met (DT-03 or DT-04)                     → 422 THRESHOLD_NOT_MET
  all review_sheet_comments disposed                           → 422 UNDISPOSED_COMMENTS_REMAIN
  all curated_reviewer_ids ∈ prior reviewers with Re-Review vote → 422 INVALID_REVIEWER_SELECTION
  at least one curated_reviewer_id provided                    → 422 NO_REVIEWERS_FOR_RE_REVIEW

DB WRITES (single transaction)
  — Close current review cycle
  UPDATE review SET status='Closed', closed_date=now() WHERE review_id=current
  — Incorporate comments into new artifact version
  UPDATE artifact_version SET is_current=false WHERE artifact_id=? AND is_current=true
  INSERT artifact_version (version_number=N+1, content_object_key=new, is_current=true,
    change_summary='Incorporates comments for re-review')
  UPDATE artifact SET content_object_key=new, updated_date=now()
  — Artifact remains In Review; open new cycle
  INSERT review (new review_id, artifact_version_number=N+1, approval_policy=same, status='Open')
  INSERT artifact_reviewer per curated_reviewer_id (review_id=new)
  INSERT review_sheet per curated_reviewer_id (review_id=new, is_submitted=false)

EVENTS EMITTED
  artifact.re_review_initiated → topic: artifact-lifecycle
  payload: { artifact_id, new_review_id, reviewer_ids[], new_version_number }

AUDIT
  event_type: ARTIFACT_RE_REVIEW_INITIATED
  fields: actor_id, artifact_id, prior_review_id, new_review_id, reviewer_ids[], new_version_number

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE      : not In Review                 → 409
  THRESHOLD_NOT_MET            : re-review threshold not met   → 422
  UNDISPOSED_COMMENTS_REMAIN   : undisposed comments exist     → 422
  INVALID_REVIEWER_SELECTION   : reviewer did not vote Re-Review → 422 + offending reviewer_user_id
  NO_REVIEWERS_FOR_RE_REVIEW   : empty curated list            → 422
```

---

## Phase 5 — Release Package Consistency Check

---

### OP-23: Trigger Release Package Consistency Check

**Actor:** System (AI Teammate); triggered automatically by OP-20, OP-21, OP-18 (Approve path)
**REQ:** REQ-RPCK-001, REQ-RPCK-002, REQ-RPCK-003
**FSM Transition:** ConsistencyReport CR-01, CR-02
**Note:** This operation fires when an Artifact ENTERS `AI Post-Review` state (T-03, T-04, T-07).
The triggering artifact is in `AI Post-Review`; the check compares it against all other
`Approved` Artifacts in the same Release Package. Per INV-15, T-14 does NOT trigger this operation.

```
INPUT
  triggering_artifact_id   : UUID  — Artifact that just entered AI Post-Review
  release_package_id       : UUID  — artifact.release_package_id
  tenant_id                : UUID  — artifact.tenant_id
  ai_teammate_id           : UUID  — AI Teammate assigned to perform analysis

GUARD CONDITIONS
  triggering artifact.lifecycle_state = 'AI Post-Review'     → 422 INVALID_LIFECYCLE_STATE
  triggering artifact.release_package_id IS NOT NULL             → 422 ARTIFACT_NOT_IN_RELEASE_PACKAGE
  release_package.status IN ('Draft', 'In Progress')             → 404 if not found
  no existing open consistency_report for triggering_artifact_id
    (is_submitted=false or findings undecided)                    → 409 REPORT_ALREADY_IN_PROGRESS

DB READS
  SELECT artifact WHERE release_package_id = ? AND lifecycle_state = 'Approved'
    AND artifact_id != triggering_artifact_id
  SELECT artifact_version WHERE artifact_id IN (prior_approved_artifact_ids) AND is_current = true
  — (AI Teammate receives current content of all prior Approved Artifacts for analysis)

DB WRITES (single transaction — two phases)

  — Phase 1: create report record before AI analysis
  INSERT consistency_report (consistency_report_id, tenant_id, release_package_id,
    triggering_artifact_id, ai_teammate_id, is_submitted=false, finding_count=0,
    created_date=now())

  — Phase 2: after AI analysis completes, in same or follow-on transaction
  INSERT consistency_report_finding per inconsistency found
    (finding_id, consistency_report_id, tenant_id, prior_artifact_id,
     sequence_number=N, inconsistency_description, owner_decision=NULL, created_date=now())
  UPDATE consistency_report SET is_submitted=true, submitted_at=now(),
    finding_count=N, updated_date=now()

EVENTS EMITTED
  artifact.consistency_check.started → topic: artifact-lifecycle
  payload: { consistency_report_id, release_package_id, triggering_artifact_id, ai_teammate_id }

  artifact.consistency_check.completed → topic: artifact-lifecycle (after Phase 2)
  payload: { consistency_report_id, release_package_id, triggering_artifact_id,
             finding_count, affected_artifact_ids[] }

NOTIFICATION (on completion)
  notify Release Package Owner: "Consistency check complete for [artifact title]: [N] finding(s)"
  notify triggering Artifact Owner: "Consistency check complete: [N] finding(s) require attention"

AUDIT
  event_type: CONSISTENCY_CHECK_STARTED
  fields: ai_teammate_id, consistency_report_id, release_package_id, triggering_artifact_id

  event_type: CONSISTENCY_REPORT_SUBMITTED (on completion)
  fields: ai_teammate_id, consistency_report_id, release_package_id,
          triggering_artifact_id, finding_count

DOWNSTREAM
  If finding_count = 0: trigger OP-26 immediately (T-15: AI Post-Review → Approved, no findings)
  If finding_count > 0: notify affected prior-artifact Owners to record decisions via OP-24

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE         : triggering artifact not in AI Post-Review → 422
  ARTIFACT_NOT_IN_RELEASE_PACKAGE : triggering artifact.release_package_id IS NULL → 422
  REPORT_ALREADY_IN_PROGRESS      : open consistency_report already exists for artifact → 409
```

---

### OP-24: Record Owner Decision on Consistency Finding

**Actor:** Owner (of the prior affected Artifact — `consistency_report_finding.prior_artifact_id`)
**REQ:** REQ-RPCK-004, REQ-RPCK-005, REQ-RPCK-006, REQ-RPCK-007, REQ-RPCK-008
**FSM Transition:** ConsistencyReportFinding CF-01, CF-02, or CF-03
**Note:** The TRIGGERING artifact (in `AI Post-Review`) is different from the PRIOR artifact
(in `Approved`) to which the finding refers. The actor is the Owner of the PRIOR artifact.
After all findings for a consistency_report are decided, OP-26 (T-16) is triggered automatically.

```
INPUT
  finding_id               : UUID   — target consistency_report_finding
  owner_decision           : enum   — 'No Action' | 'Correct Without Review' | 'Correct With Review'
  new_content_object_key   : string — MinIO key for corrected content
                                      (required if owner_decision ≠ 'No Action')
  change_summary           : string — human-readable description of correction applied
                                      (required if owner_decision ≠ 'No Action')
  actor_user_id            : UUID   — from JWT

GUARD CONDITIONS
  finding exists                                                 → 404 if not found
  finding.owner_decision IS NULL                                 → 409 FINDING_ALREADY_DECIDED
  actor_user_id is Owner of finding.prior_artifact_id           → 403 INSUFFICIENT_PRIVILEGES
  parent consistency_report.is_submitted = true                 → 422 REPORT_NOT_YET_SUBMITTED
  triggering artifact.lifecycle_state = 'AI Post-Review'    → 409 TRIGGERING_ARTIFACT_NOT_IN_CR
  prior artifact (finding.prior_artifact_id).lifecycle_state = 'Approved'
                                                                 → 409 INVALID_LIFECYCLE_STATE
  if owner_decision ≠ 'No Action':
    new_content_object_key provided                             → 422 CONTENT_REQUIRED
    change_summary provided                                     → 422 CHANGE_SUMMARY_REQUIRED

DB WRITES (single transaction)

  — Path A: No Action
  if owner_decision = 'No Action':
    UPDATE consistency_report_finding SET owner_decision='No Action',
      decided_by_user_id=actor_user_id, decided_at=now(), updated_date=now()

  — Path B: Correct Without Review or Correct With Review
  if owner_decision IN ('Correct Without Review', 'Correct With Review'):
    UPDATE artifact_version SET is_current=false
      WHERE artifact_id=prior_artifact_id AND is_current=true
    INSERT artifact_version (artifact_version_id=new_uuid, artifact_id=prior_artifact_id,
      tenant_id, version_number=N+1, content_object_key=new_content_object_key,
      change_summary, created_by_user_id=actor_user_id,
      creator_actor_category='User'|'Department Lead', creator_persona_role='Owner',
      is_current=true, consistency_report_id=consistency_report_id, created_date=now())
    UPDATE artifact SET content_object_key=new_content_object_key,
      lifecycle_state='Draft', updated_date=now()
      WHERE artifact_id=prior_artifact_id
    UPDATE consistency_report_finding SET
      owner_decision=owner_decision, decided_by_user_id=actor_user_id,
      decided_at=now(), correction_artifact_version_id=new_artifact_version_id,
      updated_date=now()
    — If 'Correct Without Review': immediately invoke OP-25 (in same transaction, per INV-15)
    — If 'Correct With Review': Owner subsequently submits for review via T-02 (OP-11)

EVENTS EMITTED
  consistency_finding.decided → topic: artifact-lifecycle
  payload: { finding_id, consistency_report_id, triggering_artifact_id, prior_artifact_id,
             owner_decision, actor_user_id }

AUDIT
  event_type: CONSISTENCY_FINDING_DECIDED
  fields: actor_id, finding_id, consistency_report_id, triggering_artifact_id, prior_artifact_id, owner_decision

DOWNSTREAM
  After recording decision: evaluate whether all findings in consistency_report are decided
    (SELECT COUNT(*) FROM consistency_report_finding
     WHERE consistency_report_id = ? AND owner_decision IS NULL)
  If all findings decided (count = 0): trigger OP-26 (T-16: AI Post-Review → Approved)
    on consistency_report.triggering_artifact_id

NOTIFICATION
  notify Release Package Owner on each decision recorded
  notify triggering Artifact Owner when all findings decided

ERROR CONDITIONS
  FINDING_ALREADY_DECIDED          : owner_decision already set               → 409
  REPORT_NOT_YET_SUBMITTED         : report not yet submitted by AI            → 422
  INSUFFICIENT_PRIVILEGES          : actor is not Owner of prior artifact      → 403
  CONTENT_REQUIRED                 : correction chosen but no content key      → 422
  CHANGE_SUMMARY_REQUIRED          : correction chosen but no summary          → 422
  TRIGGERING_ARTIFACT_NOT_IN_CR    : triggering artifact not in AI Post-Review → 409
  INVALID_LIFECYCLE_STATE          : prior artifact not in Approved state      → 409
```

---

### OP-25: Consistency Direct Approve

**Actor:** System (invoked automatically within OP-24 when `owner_decision = 'Correct Without Review'`)
**REQ:** REQ-RPCK-007
**FSM Transition:** Artifact T-14 (Draft → Approved; bypasses AI Post-Review)
**INV-15:** T-14 does NOT trigger a new AI Post-Review on the PRIOR artifact being corrected.
This is by design to prevent infinite correction loops. The correction is treated as a
system-approved change that does not re-enter the `AI Post-Review` gate.

```
INPUT
  artifact_id              : UUID  — prior artifact being corrected (in Draft state after OP-24)
  actor_user_id            : UUID  — Owner who triggered the correction (from OP-24 context)
  consistency_report_id    : UUID  — the report whose finding triggered this correction
  finding_id               : UUID  — the specific finding that led to this correction

GUARD CONDITIONS
  artifact.lifecycle_state = 'Draft'                             → 409 INVALID_LIFECYCLE_STATE
  current artifact_version.consistency_report_id IS NOT NULL     → 409 NOT_A_CONSISTENCY_CORRECTION
  consistency_report_finding.owner_decision = 'Correct Without Review'
                                                                 → 409 WRONG_DECISION_TYPE

DB WRITES (single transaction — co-committed with OP-24)
  UPDATE artifact SET lifecycle_state='Approved', approved_date=now(), updated_date=now()
  — No consistency_report is created or triggered for this transition (INV-15)

EVENTS EMITTED
  artifact.approved → topic: artifact-lifecycle
  payload: { artifact_id, tenant_id, consistency_report_id, finding_id,
             approved_by=actor_user_id, source='consistency_correction' }

AUDIT
  event_type: ARTIFACT_CONSISTENCY_APPROVED
  fields: actor_id, artifact_id, consistency_report_id, finding_id, source='T-14'

DOWNSTREAM
  Trigger RAG indexing: document_storage.index(artifact_id) via artifact-lifecycle consumer
  — NO new AI Post-Review triggered (INV-15)

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE      : artifact not in Draft                       → 409
  NOT_A_CONSISTENCY_CORRECTION : artifact_version.consistency_report_id NULL → 409
  WRONG_DECISION_TYPE          : finding decision is not 'Correct Without Review' → 409
```

---

### OP-26: Auto-Approve After AI Post-Review

**Actor:** System (triggered by OP-23 when finding_count = 0, or by OP-24 when all findings decided)
**REQ:** REQ-RPCK-001
**FSM Transitions:** T-15 (AI Post-Review → Approved, no findings) or T-16 (AI Post-Review → Approved, all findings decided)
**Note:** Both T-15 and T-16 result in the identical state transition and DB operation.
The `source` field in the audit entry distinguishes the trigger path.

```
INPUT
  artifact_id              : UUID  — must be in AI Post-Review state
  consistency_report_id    : UUID  — the completed consistency_report
  source                   : enum  — 'no_findings' (T-15) | 'all_findings_decided' (T-16)

GUARD CONDITIONS
  artifact.lifecycle_state = 'AI Post-Review'                → 409 INVALID_LIFECYCLE_STATE
  consistency_report.is_submitted = true                         → 422 REPORT_NOT_YET_SUBMITTED
  if source = 'no_findings':
    consistency_report.finding_count = 0                         → 422 FINDINGS_EXIST
  if source = 'all_findings_decided':
    all consistency_report_finding.owner_decision IS NOT NULL
      for this consistency_report                                 → 422 FINDINGS_PENDING

DB WRITES (single transaction)
  UPDATE artifact SET lifecycle_state='Approved', approved_date=now(), updated_date=now()

EVENTS EMITTED
  artifact.approved → topic: artifact-lifecycle
  payload: { artifact_id, tenant_id, consistency_report_id, source, transition }

NOTIFICATION
  notify Artifact Owner: "Artifact approved — consistency check complete"
  notify Release Package Owner: "Artifact [title] has been approved"

AUDIT
  event_type: ARTIFACT_APPROVED
  fields: artifact_id, consistency_report_id, source, transition=('T-15'|'T-16')

DOWNSTREAM
  Trigger RAG indexing: document_storage.index(artifact_id) via artifact-lifecycle consumer
  Evaluate RP completeness: check if all required Artifacts in RP are Approved (INV-14)

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE  : artifact not in AI Post-Review          → 409
  REPORT_NOT_YET_SUBMITTED : consistency_report not yet submitted        → 422
  FINDINGS_EXIST           : finding_count > 0 when expecting no_findings → 422
  FINDINGS_PENDING         : undecided findings remain                   → 422
```

---

### OP-27: DL Override AI Post-Review

**Actor:** Department Lead
**REQ:** REQ-DL-008
**FSM Transition:** T-17 (AI Post-Review → Approved; DL override bypasses outstanding findings)
**Note:** OP-27 overrides the AI Post-Review gate specifically. It is distinct from OP-18
(which overrides the Review phase gate). If findings exist but the DL determines the artifact
should proceed, OP-27 bypasses them with mandatory justification.

```
INPUT
  artifact_id    : UUID   — must be in AI Post-Review state
  justification  : string — mandatory; non-empty; recorded verbatim on dl_override
  actor_user_id  : UUID   — from JWT

GUARD CONDITIONS
  artifact.lifecycle_state = 'AI Post-Review'                → 409 INVALID_LIFECYCLE_STATE
  actor passes DT-09 (is DL for artifact's department)           → 403 INSUFFICIENT_PRIVILEGES
  justification is non-empty                                     → 422 JUSTIFICATION_REQUIRED
  consistency_report.is_submitted = true (analysis complete)     → 422 REPORT_NOT_YET_SUBMITTED
    — DL may not override before the AI analysis finishes; must await OP-23 Phase 2

DB WRITES (single transaction)
  INSERT dl_override (
    tenant_id, review_id=NULL, artifact_id, dl_user_id=actor_user_id,
    override_action='Override AI Post-Review',
    justification, consistency_report_id,
    prior_artifact_state='AI Post-Review', created_date=now()
  )
  UPDATE artifact SET lifecycle_state='Approved', approved_date=now(), updated_date=now()
  — Outstanding findings (owner_decision IS NULL) are left as-is; their undecided state is preserved
  — for audit/compliance purposes but no longer blocks the artifact

EVENTS EMITTED
  artifact.approved → topic: artifact-lifecycle (priority=ELEVATED)
  payload: { artifact_id, tenant_id, consistency_report_id, transition='T-17', actor_user_id }

  review.dl_override → topic: review-lifecycle (priority=ELEVATED)
  payload: { artifact_id, consistency_report_id, override_action='Override AI Post-Review', actor_user_id }

NOTIFICATION
  notify Artifact Owner: "DL has overridden AI Post-Review for [artifact title]"
  notify Release Package Owner: "DL override applied on [artifact title]"

AUDIT
  event_type: DL_OVERRIDE_EXECUTED
  priority: ELEVATED
  fields: actor_id, artifact_id, consistency_report_id, override_action='Override AI Post-Review', justification

  event_type: ARTIFACT_APPROVED
  fields: actor_id, artifact_id, consistency_report_id, transition='T-17'

DOWNSTREAM
  Trigger RAG indexing: document_storage.index(artifact_id) via artifact-lifecycle consumer
  Evaluate RP completeness: check if all required Artifacts in RP are Approved (INV-14)

ERROR CONDITIONS
  INVALID_LIFECYCLE_STATE    : artifact not in AI Post-Review           → 409
  INSUFFICIENT_PRIVILEGES    : actor fails DT-09                           → 403
  JUSTIFICATION_REQUIRED     : empty justification                         → 422
  REPORT_NOT_YET_SUBMITTED   : AI analysis not yet complete                → 422
```

---

## Phase 6 — Release Package Lifecycle

---

### OP-28: Instantiate Release Package from Template

**Actor:** Department Lead (with active rp_blueprint_access for the template)
**REQ:** REQ-PERS-018, REQ-RPTA-001, REQ-RPTA-002, REQ-RPTA-003, REQ-RPTA-004
**FSM Transition:** RP-01 (— → Draft)

```
INPUT
  rp_blueprint_id   : UUID   — must reference an active rp_process_blueprint
  department_id    : UUID   — Department in which the RP is created
  name             : string — human-readable name for the instantiated Release Package
  description      : string? — optional
  actor_user_id    : UUID   — from JWT (must be DL with active template access)

GUARD CONDITIONS
  rp_template.status = 'Active'                                  → 422 TEMPLATE_NOT_ACTIVE
  rp_blueprint_access row exists: blueprint_id = ?, dl_user_id = actor_user_id,
    revoked_date IS NULL                                          → 403 NO_TEMPLATE_ACCESS
  actor_user_id holds Department Lead designation for department_id → 403 NOT_DEPARTMENT_LEAD
  department.tenant_id = JWT tenant_id                           → 403 TENANT_MISMATCH

DB READS
  SELECT rp_process_blueprint WHERE blueprint_id = ?
  SELECT rp_blueprint_access WHERE blueprint_id = ? AND dl_user_id = ? AND revoked_date IS NULL
  SELECT department WHERE department_id = ?

DB WRITES (single transaction)
  INSERT release_package (
    package_id=new_uuid, blueprint_id, department_id,
    owner_id=actor_user_id, tenant_id,
    name, description,
    status='Draft', created_date=now(), updated_date=now()
  )

EVENTS EMITTED
  release_package.created → topic: workflow-lifecycle
  payload: { package_id, blueprint_id, department_id, owner_id=actor_user_id, tenant_id }

AUDIT
  event_type: RELEASE_PACKAGE_CREATED
  fields: actor_id=actor_user_id, package_id, blueprint_id, department_id, tenant_id

IDEMPOTENCY
  Idempotency key: X-Idempotency-Key header (UUID); server caches response for 24h

ERROR CONDITIONS
  TEMPLATE_NOT_FOUND   : rp_blueprint_id not found                → 404
  TEMPLATE_NOT_ACTIVE  : template status != Active               → 422
  NO_TEMPLATE_ACCESS   : no active rp_blueprint_access record     → 403
  NOT_DEPARTMENT_LEAD  : actor is not DL for department          → 403
  TENANT_MISMATCH      : department tenant ≠ JWT tenant          → 403
```

---

### OP-29: Mark Release Package In Progress

**Actor:** System (triggered automatically by OP-01 when first release_package_execution starts within a Draft RP)
**REQ:** (RP-02 FSM transition)
**FSM Transition:** RP-02 (Draft → In Progress)

```
INPUT
  package_id        : UUID  — must be in Draft status
  execution_id      : UUID  — the release_package_execution that triggered this transition

GUARD CONDITIONS
  release_package.status = 'Draft'                               → no-op if already In Progress
    (idempotent: if already In Progress, skip silently)

DB WRITES (single transaction, co-committed with OP-01 INSERT of release_package_execution)
  UPDATE release_package SET status='In Progress', activated_date=now(), updated_date=now()
    WHERE package_id = ? AND status = 'Draft'

EVENTS EMITTED
  release_package.started → topic: release-package-lifecycle
  payload: { package_id, execution_id, tenant_id }

AUDIT
  event_type: RELEASE_PACKAGE_STARTED
  fields: package_id, execution_id, tenant_id
```

---

### OP-30: Mark Release Package Complete

**Actor:** Release Package Owner (Department Lead for the RP's department)
**REQ:** REQ-PERS-020
**FSM Transition:** RP-03 (In Progress → Complete)

```
INPUT
  package_id        : UUID   — must be in In Progress status
  actor_user_id     : UUID   — from JWT

GUARD CONDITIONS
  release_package.status = 'In Progress'                         → 409 INVALID_RP_STATUS
  actor_user_id = release_package.owner_id                       → 403 NOT_RP_OWNER
  all artifact workflow rows (`blueprint_step`) for this RP's template have at least one Artifact in 'Approved' state
                                                                  → 422 REQUIRED_STEPS_INCOMPLETE
  no Artifact in this RP is in 'In Review' or 'AI Post-Review' state
                                                                  → 422 ARTIFACTS_PENDING_REVIEW
  no consistency_report_finding in this RP has owner_decision IS NULL
                                                                  → 422 CONSISTENCY_FINDINGS_PENDING

DB READS
  SELECT artifact WHERE release_package_id = ? AND lifecycle_state IN ('In Review', 'AI Post-Review')
  SELECT consistency_report_finding crf
    JOIN consistency_report cr ON crf.consistency_report_id = cr.consistency_report_id
    WHERE cr.release_package_id = ? AND crf.owner_decision IS NULL
  SELECT blueprint_step WHERE blueprint_id = release_package.blueprint_id
    — verify each required artifact workflow has >= 1 Approved artifact in this RP

DB WRITES (single transaction)
  UPDATE release_package SET status='Complete', completed_date=now(), updated_date=now()

EVENTS EMITTED
  release_package.completed → topic: release-package-lifecycle
  payload: { package_id, tenant_id, owner_id, completed_date }

NOTIFICATION
  notify all Artifact Owners in this RP: "Release Package [name] has been marked Complete"

AUDIT
  event_type: RELEASE_PACKAGE_COMPLETED
  fields: actor_id=actor_user_id, package_id, tenant_id

ERROR CONDITIONS
  INVALID_RP_STATUS              : RP not In Progress                         → 409
  NOT_RP_OWNER                   : actor is not the RP Owner                 → 403
  REQUIRED_STEPS_INCOMPLETE      : a required artifact workflow has no Approved artifact → 422
  ARTIFACTS_PENDING_REVIEW       : artifact in In Review or AI Post-Review → 422
  CONSISTENCY_FINDINGS_PENDING   : undecided finding in RP                   → 422
```

---

### OP-31: Archive Release Package

**Actor:** Release Package Owner (for RP-04, RP-06) or Department Lead (for RP-05 force-archive)
**REQ:** (RP-04, RP-05, RP-06 FSM transitions)
**FSM Transitions:**
- RP-04: Complete → Archived (normal archive by RP Owner)
- RP-05: In Progress → Archived (DL force-archive with justification)
- RP-06: Draft → Archived (abandon; only when no Artifacts exist in the RP)

```
INPUT
  package_id     : UUID   — target Release Package
  justification  : string — mandatory for RP-05 (force-archive); optional for RP-04/RP-06
  actor_user_id  : UUID   — from JWT

GUARD CONDITIONS
  release_package.status IN ('Draft', 'In Progress', 'Complete')
    → 409 INVALID_RP_STATUS (if already Archived)
  if status = 'Draft' (RP-06):
    actor_user_id = release_package.owner_id                     → 403 NOT_RP_OWNER
    no Artifacts exist for this RP                               → 422 ARTIFACTS_EXIST
  if status = 'Complete' (RP-04):
    actor_user_id = release_package.owner_id                     → 403 NOT_RP_OWNER
  if status = 'In Progress' (RP-05):
    actor passes DT-09 (is DL for RP's department)               → 403 INSUFFICIENT_PRIVILEGES
    justification is non-empty                                    → 422 JUSTIFICATION_REQUIRED

DB WRITES (single transaction)
  UPDATE release_package SET status='Archived', updated_date=now()
  if RP-05 (force):
    INSERT dl_override (tenant_id, artifact_id=NULL, package_id, dl_user_id=actor_user_id,
      override_action='Force Archive Release Package',
      justification, prior_rp_status='In Progress', created_date=now())

EVENTS EMITTED
  release_package.archived → topic: release-package-lifecycle
  payload: { package_id, tenant_id, prior_status, archived_by=actor_user_id }

AUDIT
  event_type: RELEASE_PACKAGE_ARCHIVED
  fields: actor_id, package_id, prior_status, justification (if RP-05)
  priority: ELEVATED (if RP-05)

ERROR CONDITIONS
  INVALID_RP_STATUS      : RP already Archived                    → 409
  NOT_RP_OWNER           : actor is not RP Owner (RP-04, RP-06)  → 403
  INSUFFICIENT_PRIVILEGES: actor fails DT-09 (RP-05)             → 403
  JUSTIFICATION_REQUIRED : force-archive with empty justification → 422
  ARTIFACTS_EXIST        : Draft RP has artifacts (RP-06 only)   → 422
```

---

## Document Change History

| Version | Date | Author | Summary of Changes |
|:---|:---|:---|:---|
| 1.0.0 | 2026-03-20 | Architecture | Initial release — Phases 1–5, OP-01 through OP-25 |
| 1.1.0 | 2026-03-28 | Architecture | Added staged reviewer model (OP-09); split OP-08 from OP-11 |
| 1.2.0 | 2026-04-03 | Architecture | Added sensitivity cascade; OP-24 Path B; OP-25 guard refinement |
| 1.3.3 | 2026-04-12 | Architecture | **Nomenclature update:** Renamed concept "blueprint step" → "artifact workflow" in all prose. Technical entity `blueprint_step` and all derived identifiers (`blueprint_step_id`, `blueprint_step_execution`, etc.) unchanged. Updated: OP-01 sensitivity fallback description; OP-01 STEP_INACTIVE error message; OP-04 `blueprint_step_id` field description; OP-30 guard prose and DB READ comment; OP-30 REQUIRED_STEPS_INCOMPLETE error message. |
| 1.3.2 | 2026-04-10 | Architecture | **Nomenclature update:** Removed 'RP Artifact Workflow' concept. OP-01: `rp_workflow_id` parameter → `blueprint_step_id`; guard updated from `rp_artifact_workflow` to `blueprint_step`; `INSERT rp_workflow_execution` → `INSERT release_package_execution` (without `rp_workflow_id` FK); Kafka event `rp.workflow.execution_started` → `rp.execution.started`; sensitivity cascade level 2 → `blueprint_step.default_sensitivity_classification`. OP-04: `rp_step_id` → `blueprint_step_id`; `INSERT rp_workflow_step_execution` → `INSERT blueprint_step_execution`; source FK updated to `release_package_execution`. OP-29: trigger description updated from `rp_workflow_execution` to `release_package_execution`. OP-30: guard `rp_artifact_workflow rows` → `blueprint_step rows`; DB READ updated; error code `REQUIRED_WORKFLOWS_INCOMPLETE` → `REQUIRED_STEPS_INCOMPLETE`. All active content updated; historical changelog entries preserved. |
| 1.3.1 | 2026-04-09 | Architecture | **Nomenclature update:** 'Release Package Template' → 'Release Package Process Blueprint'; `release_package_template` → `rp_process_blueprint`; `rp_template_access` → `rp_blueprint_access`; `template_id` (RP context) → `blueprint_id`; `rp_template_id` → `rp_blueprint_id`. All active content updated; historical changelog entries preserved. |
| 1.3.0 | 2026-04-08 | Architecture | **Release Package Process Blueprint architecture pivot:** OP-01 updated to use `rp_artifact_workflow` and mandatory `release_package_id`; OP-04 updated to use `rp_workflow_execution`/`rp_workflow_step` entities and insert `release_package_id` on Artifact; OP-18 updated to route Approve override through `AI Post-Review` (T-07); OP-20/OP-21 updated — T-03/T-04 now transition to `AI Post-Review` (not `Approved`); OP-23 rewritten — triggered when Artifact enters CR state (not post-Approved), adds DOWNSTREAM auto-approve on no findings; OP-24 updated — clarified triggering vs prior artifact roles, added DOWNSTREAM all-findings-decided check to trigger OP-26; OP-25 updated — added INV-15 note and `finding_id` input; added OP-26 (T-15/T-16 auto-approve after CR); added OP-27 (T-17 DL override CR); added Phase 6 — OP-28 (instantiate RP from template), OP-29 (mark RP In Progress), OP-30 (mark RP Complete), OP-31 (archive RP). |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
