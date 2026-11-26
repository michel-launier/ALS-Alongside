# Artifact Lifecycle State Machine

**Document ID:** ALS-RP1-00022-SDD  
**Version:** 1.0.0  
**Status:** Draft  
**Date:** 2026-04-27  
**Audience:** Engineering, Architecture, Product Leadership

**Purpose:** This document formally specifies the Artifact lifecycle state machine, including all valid states, transitions, entry/exit conditions, review cycles, and the `review_sequence` counter semantics. This specification is the authoritative reference for Artifact lifecycle management and complements **ALS-RP1-00015-REQ — Alongside Artifact Requirements**.

---

## Table of Contents

1. [Overview](#1-overview)
2. [State Definitions](#2-state-definitions)
3. [Transitions](#3-transitions)
4. [Entry and Exit Conditions](#4-entry-and-exit-conditions)
5. [Review Sequence Counter](#5-review-sequence-counter)
6. [Artifact Versioning](#6-artifact-versioning)
7. [AI Polish Cycle Details](#7-ai-polish-cycle-details)
8. [Human Review Cycle Details](#8-human-review-cycle-details)
9. [Consistency Review Cycle Details](#9-consistency-review-cycle-details)
10. [State Machine Diagram](#10-state-machine-diagram)

---

## 1. Overview

An **Artifact** is a discrete, versioned unit of content produced by an AI Teammate or human user. The Artifact lifecycle state machine governs its progression from creation through review, approval, and eventual archival.

### States

There are **seven** valid Artifact lifecycle states:

| # | State | Type | Description |
|---|---|---|---|
| 1 | **Draft** | Initial/Mutable | Artifact created; ready for AI polish or direct submission for review; Owner may edit content |
| 2 | **AI Polishing** | Mutable | AI Teammate evaluates and revises artifact; iterative improvement cycles; Owner accepts/rejects Comments |
| 3 | **In Review** | Mutable (Reviewers) | Human Reviewers evaluate artifact; Comments and dispositions recorded; iterative review cycles possible |
| 4 | **Consistency Review** | Mutable (RP Owner only) | AI Teammate analyzes artifact against all Approved artifacts in Release Package; Owner addresses or escalates inconsistencies |
| 5 | **Approved** | Immutable (Consumer-accessible) | Artifact approved by Owner; ready for Consumer access; no further modifications permitted (except cascading updates from Consistency Review if needed) |
| 6 | **Failed** | Immutable (Awaiting Recovery) | AI step execution failed during Release Package execution; artifact awaiting manual recovery or archival |
| 7 | **Archived** | Terminal (Immutable) | Artifact archived for historical records; no further operations permitted |

---

## 2. State Definitions

### 2.1 Draft

**Entry Condition:**
- Artifact created manually by Initiator (human-authored), or
- Artifact created via Release Package step execution (AI-authored, from template)

**Characteristics:**
- Artifact content is mutable; Owner may edit directly
- At least one complete AI Polish Cycle is **mandatory** before human review (REQ-ART-007 implied from AI Polish Cycle definition)
- If artifact is AI-authored via Release Package, it is automatically transitioned to Draft state initially (not yet in AI Polishing)
- Owner may designate initial Sensitivity Classification (or inherit from Artifact Template default or Release Package instantiation parameter)
- Owner may designate initial Owner (if not already set)
- `review_sequence` is `0` (no review cycles yet)
- Artifact version is `1` (immutable version counter)

**Owner Actions Available:**
- Initiate first AI Polish Cycle → transition to **AI Polishing**
- Manually edit content (creates new artifact version with `review_sequence` reset to `0`)
- Archive artifact → transition to **Archived**
- (Not available: Submit directly for review without AI polish; AI Polish Cycle is mandatory)

**Exit Conditions:**
- Owner initiates AI Polish Cycle → transition to **AI Polishing**
- Department Lead archives → transition to **Archived**

---

### 2.2 AI Polishing

**Entry Condition:**
- Owner initiates first AI Polish Cycle from **Draft** state (REQ-ART-007)

**Characteristics:**
- AI Teammate evaluates artifact content and produces quality improvement Comments on an AI Review Sheet
- AI Review Sheet includes zero or more Comments with suggested revisions
- Owner reviews Comments and accepts/rejects each improvement suggestion
- AI Teammate revises artifact to incorporate Owner-accepted Comments
- Multiple iterative cycles possible within this state
- Each cycle completion increments `review_sequence` by 1 (first cycle: 0 → 1)
- Artifact version remains immutable; edits are accumulated on the current version
- At least one cycle must complete before Owner may transition to human review (REQ-ART-008)
- Owner may choose to exit AI Polishing and submit for human review at any time after at least one cycle completes

**Review Cycle Flow Within AI Polishing:**
1. AI Teammate creates AI Review Sheet with improvement Comments
2. Owner reviews Comments (not visible to external Reviewers)
3. Owner accepts/rejects each Comment
4. If Comments accepted: AI Teammate revises artifact; cycle completes; `review_sequence` increments
5. If no Comments accepted or Owner satisfied: Owner may transition to **In Review**

**Exit Conditions:**
- Owner submits for human review (after ≥1 cycle) → transition to **In Review**; `review_sequence` increments

---

### 2.3 In Review

**Entry Condition:**
- Owner transitions from **AI Polishing** (after ≥1 complete AI Polish Cycle)
- Artifact resubmitted from **Consistency Review** for Owner revision

**Characteristics:**
- Owner designates Reviewers and initializes human Review Sheets
- Reviewers concurrently submit Comments and disposition votes (Approved, Rejected, Modified, Request Re-Review)
- Comments aggregated via Comment Disposition logic (defined in ALS-RP1-00017-REQ)
- Multiple review cycles possible within this state (via Request Re-Review outcome)
- On each "Request Re-Review" outcome: AI Teammate revises artifact per Reviewer feedback; `review_sequence` increments; new review cycle commences
- Artifact transitions to **Consistency Review** when approval threshold is met (REQ-ART-020 implied)
- Artifact transitions to **Archived** when rejection threshold is met (REQ-ART-020)
- Department Lead may archive in exceptional circumstances (REQ-DL-002)
- Department Lead may override review outcome (REQ-DL-008, REQ-REV-017)

**Review Cycle Flow Within In Review:**
1. Owner initiates Review: designates Reviewers, submits artifact with initial review_sequence value
2. Reviewers submit Review Sheets with Comments and dispositions
3. Comments aggregated; disposition threshold evaluated
   - **Approval threshold met:** Transition to **Consistency Review**
   - **Rejection threshold met:** Transition to **Archived** (REQ-ART-020)
   - **Threshold not met, Request Re-Review outcome:** AI Teammate revises; `review_sequence` increments; remain in **In Review** for next cycle
   - **Threshold not met, Owner decision to exit:** (unclear from requirements; likely Owner must continue review or archive)
4. Optionally: Department Lead overrides outcome (REQ-DL-008) → transition to **Approved** directly

**Exit Conditions:**
- Approval threshold met → transition to **Consistency Review**
- Rejection threshold met → transition to **Archived**
- Department Lead archival (exceptional) → transition to **Archived**
- Department Lead override → transition to **Approved**

---

### 2.4 Consistency Review

**Entry Condition:**
- Artifact transitions from **In Review** when approval threshold is met (all Reviewers submitted; disposition aggregation passed)

**Characteristics:**
- AI Teammate analyzes artifact against all other **Approved** artifacts in the same Release Package for inconsistencies (semantic conflicts, contradictions, naming inconsistencies, etc.)
- If no inconsistencies found: Automatic transition to **Approved** (no Owner involvement)
- If inconsistencies found:
  - Artifact Owner is notified of findings with details
  - Owner attempts to resolve findings by revising their artifact or requesting revision from other Artifact Owners
  - If Owner successfully resolves findings: Automatic transition to **Approved**
- If inconsistencies remain unresolvable by Artifact Owner:
  - Release Package Owner is engaged to review and direct resolution
  - Release Package Owner may:
    - Direct specific resolution steps (e.g., "Artifact A should incorporate change from Artifact B")
    - Approve the artifact despite unresolved inconsistencies (REQ-DL-008 alternative version for Consistency Review override)
  - Once Release Package Owner directs resolution: System monitors for completion
  - When all directed resolutions complete: Automatic transition to **Approved**
- Release Package Owner is the **only** actor authorized to override Consistency Review gate (REQ-DL-008; Department Lead may not override Consistency Review)

**Sub-flows:**
1. **No Inconsistencies Path:**
   - AI analysis completes
   - Automatic transition to **Approved**
   - Artifact Owner not engaged

2. **Artifact Owner Resolves Path:**
   - AI analysis identifies inconsistencies
   - Owner notified; Owner revises artifact
   - Owner marks inconsistencies as resolved
   - Automatic transition to **Approved**

3. **RP Owner Resolution Path:**
   - AI analysis identifies inconsistencies
   - Owner notified but cannot resolve
   - Release Package Owner engaged
   - RP Owner directs resolution across multiple Artifacts
   - When directed resolutions complete: Automatic transition to **Approved**

4. **RP Owner Override Path:**
   - AI analysis identifies inconsistencies
   - Inconsistencies remain unresolvable after Owner and RP Owner effort
   - RP Owner explicitly approves artifact despite findings
   - Artifact transitions to **Approved**; finding details retained in audit log

**Owner Revision from Consistency Review:**
- If Owner identifies that their artifact needs revision to address inconsistencies, Owner may request return to **In Review** for revision
- Artifact transitions back to **In Review**; new review cycle commences; `review_sequence` increments
- Existing review findings are NOT discarded; Owner revisits in context of prior Reviewer feedback

**Exit Conditions:**
- No inconsistencies found (automatic) → transition to **Approved**
- Inconsistencies resolved by Owners (automatic) → transition to **Approved**
- RP Owner directs resolution and completion (automatic) → transition to **Approved**
- RP Owner approves despite unresolved inconsistencies → transition to **Approved**
- Owner requests revision → transition to **In Review**; `review_sequence` increments

---

### 2.5 Approved

**Entry Condition:**
- Artifact transitions from **Consistency Review** (approval threshold met, inconsistencies resolved or overridden)

**Characteristics:**
- Artifact content is **immutable** (no further edits permitted to approved version; new version may be created only via restoration from Archived)
- Artifact is **Consumer-accessible** (read-only access based on Sensitivity Classification; see ALS-RP1-00019-REQ)
- Artifact may be archived (REQ-DL-002)
- Department Lead may override a review outcome if artifact is still in Consistency Review gate; once Approved, no override available (REQ-DL-008)
- No further state transitions except to **Archived**

**Characteristics Maintained:**
- Artifact version remains immutable
- `review_sequence` remains fixed (no increments after approval)
- `allowed_users_list` (for Restricted artifacts) may be updated even after approval (REQ-ART-031)

**Exit Condition:**
- Department Lead archives → transition to **Archived**
- (Implicit, optional) Artifact remains in Approved indefinitely unless archived

---

### 2.6 Failed

**Entry Condition:**
- Artifact created via Release Package step execution fails permanently (REQ-EXEC-018):
  - Step fails during content generation phase
  - All retries exhausted; both primary and fallback LLMs failed
  - System transitions artifact to **Failed** state (not left in Draft or partial state)

**Characteristics:**
- Artifact content is immutable until recovery
- Artifact is **not eligible** for human review or approval in this state
- Artifact displays clear failure indicator to Owner with failure reason and execution trace
- Department Lead may manually edit artifact to fix failure (REQ-EXEC-022)
- Department Lead may archive the failed artifact (REQ-EXEC-021(c) abort flow)
- Department Lead may retry the Release Package step (new Release Package step execution instance)

**Recovery Options:**
1. **Manual Edit:** Department Lead edits artifact content → artifact transitions to **Draft**; step marked Manually Resolved in Release Package execution trace
2. **Archive:** Department Lead archives → transition to **Archived**
3. **Retry Step:** Release Package step is retried (implicit; does not change artifact state; step execution creates new version or revises existing artifact per Release Package design)

**Exit Conditions:**
- Department Lead manually edits → transition to **Draft**
- Department Lead archives → transition to **Archived**

---

### 2.7 Archived

**Entry Condition:**
- Artifact transitions from any state (Draft, AI Polishing, In Review, Consistency Review, Approved, Failed) when:
  - Department Lead archives (REQ-DL-002)
  - Rejection threshold met in human review (REQ-ART-020)
  - Release Package is rolled back (all artifacts in Release Package archived; REQ-EXEC-031)
  - Artifact restoration period expires (optional, implementation-dependent)

**Characteristics:**
- Artifact is immutable; no further operations permitted
- Artifact is not accessible to Consumers (only historical access via audit trail)
- Artifact version and `review_sequence` remain fixed
- Artifact retained for 7-year audit retention (ALS-RP1-00015-REQ)
- Department Lead may restore artifact to **Draft** (REQ-DL-003)
- Audit trail records archival reason and timestamp

**Restoration Flow:**
- Department Lead restores Archived artifact to **Draft**
- New Draft cycle begins with:
  - Artifact version remains same (or new version? see § 6 Artifact Versioning for clarification)
  - `review_sequence` reset to 0 (REQ-ART-008)
  - All lifecycle timestamps reset (REQ-DL-003)
- Artifact is now in **Draft** state and may re-enter AI Polishing or direct review

**Exit Condition:**
- Department Lead restores → transition to **Draft**
- (Otherwise, Archived is terminal)

---

## 3. Transitions

### 3.1 Valid Transitions Summary

| From State | To State | Trigger | Requirements | `review_sequence` Behavior |
|---|---|---|---|---|
| **Draft** | **AI Polishing** | Owner initiates first AI Polish Cycle | Artifact created and ready for improvement | Incremented 0→1 upon cycle completion |
| **AI Polishing** | **AI Polishing** | Owner requests another iteration cycle | At least 1 cycle completed; Comments accepted and revised | Incremented by 1 on each cycle completion |
| **AI Polishing** | **In Review** | Owner submits for human review | At least 1 AI Polish Cycle completed (REQ-ART-008) | Incremented by 1 on transition |
| **In Review** | **Consistency Review** | Approval threshold met | All Reviewers submitted; disposition aggregation passed | Unchanged |
| **In Review** | **In Review** | Request Re-Review outcome | Owner requests revision before next review cycle | Incremented by 1 on each new cycle |
| **In Review** | **Archived** | Rejection threshold met | Comment Disposition failed; rejection threshold crossed | Unchanged |
| **In Review** | **Archived** | Department Lead archives (exceptional) | Emergency archival before approval | Unchanged |
| **Consistency Review** | **Approved** | No inconsistencies found (automatic) | AI analysis completes without findings | Unchanged |
| **Consistency Review** | **Approved** | Inconsistencies resolved (automatic) | All identified inconsistencies addressed by Owners | Unchanged |
| **Consistency Review** | **Approved** | RP Owner approves (override) | Inconsistencies remain; RP Owner explicitly approves | Unchanged |
| **Consistency Review** | **In Review** | Owner requests revision | Owner needs to revise to address inconsistencies | Incremented by 1 on return |
| **Approved** | **Archived** | Department Lead archives | Post-approval archival | Unchanged |
| **Failed** | **Draft** | Department Lead manually edits | Content fixed; step marked Manually Resolved | (Remains 0 or current value; see § 6) |
| **Failed** | **Archived** | Department Lead archives | Artifact deemed unrecoverable | Unchanged |
| **Draft** | **Archived** | Department Lead archives | Artifact not ready for review; discarded | Unchanged |
| **AI Polishing** | **Archived** | Department Lead archives (alternative path) | Artifact abandoned before human review | Unchanged |
| **Archived** | **Draft** | Department Lead restores | Recovery from archive | Reset to 0; timestamps reset |

### 3.2 Invalid Transitions

The following transitions are **not permitted**:

| From State | To State | Reason |
|---|---|---|
| **In Review** | **AI Polishing** | Cannot return to AI Polishing after human review initiated |
| **Consistency Review** | **Draft** | Cannot return to Draft after approval threshold met |
| **Approved** | **In Review** | Approved artifacts are immutable; no re-review cycle |
| **Approved** | **AI Polishing** | Approved artifacts are immutable |
| **Approved** | **Draft** | Approved artifacts are immutable; restoration from Archived is the only path to Draft |
| **Failed** | **In Review** | Failed artifacts must be recovered to Draft first |
| **Failed** | **Approved** | Failed artifacts must go through Draft and review again |
| **Archived** | **Approved** | Must restore to Draft first; cannot skip to Approved |
| **Archived** | **In Review** | Must restore to Draft first; must go through review cycle |
| **(Any state)** | **Failed** | Failed is an entry point only from step execution; not a manual transition |
| **Draft** | **In Review** | AI Polish Cycle is mandatory; must go through AI Polishing first |
| **Draft** | **Consistency Review** | Invalid path; requires approval threshold |

---

## 4. Entry and Exit Conditions

### 4.1 Entry Conditions

| State | Trigger | Preconditions | Postconditions |
|---|---|---|---|
| **Draft** | Artifact creation | (a) Initiated by human (human-authored) OR created via Release Package step (AI-authored); (b) Artifact Template applied; (c) Initial metadata set (Owner, Department, Sensitivity Classification) | `artifact_id` generated; `artifact_version` = 1; `review_sequence` = 0; immutable creation timestamp |
| **Draft** | Restoration from Archived | (a) Department Lead authorization; (b) Artifact in Archived state; (c) Justification provided | Artifact version unchanged (or new version?); `review_sequence` reset to 0; all lifecycle timestamps reset |
| **Draft** | Manual recovery from Failed | (a) Department Lead edits artifact content; (b) Step marked Manually Resolved; (c) Release Package paused | Artifact version unchanged; `review_sequence` maintained; Release Package execution resumes |
| **AI Polishing** | First AI Polish Cycle initiated | (a) Artifact in Draft state; (b) Owner triggers first cycle | AI Teammate assigned; AI Review Sheet created; first cycle begins |
| **In Review** | Owner submits from AI Polishing | (a) Artifact in AI Polishing state; (b) At least 1 AI Polish Cycle completed; (c) Reviewers designated; (d) Review Sheet initialization | Review Package created; `review_sequence` incremented; Review Sheets initialized (Open) |
| **In Review** | Owner re-submits via Request Re-Review | (a) Artifact in In Review state; (b) Prior review cycle has Request Re-Review outcome; (c) Artifact revised by AI per feedback | New review cycle commences; `review_sequence` incremented; new Review Sheets created (Open) |
| **Consistency Review** | Approval threshold met | (a) Artifact in In Review state; (b) All Reviewers submitted; (c) Comment Disposition aggregation passed; (d) Approval threshold crossed | AI Teammate assigned for consistency analysis; analysis begins |
| **Approved** | Auto-transition from Consistency Review | (a) Artifact in Consistency Review state; (b) One of: (i) no inconsistencies found, (ii) all resolved, (iii) RP Owner override | Artifact transitions to immutable approved state; Consumers may access; Release Package notes artifact as completed |
| **Failed** | Step execution failure | (a) Release Package executing step that creates/revises artifact; (b) Step execution fails permanently; (c) All retries exhausted; (d) Both LLMs failed (if applicable) | Failure trace recorded; Owner notified; Release Package paused; Manual recovery or archival required |
| **Archived** | Rejection threshold met | (a) Artifact in In Review state; (b) Comment Disposition aggregation result: rejection threshold crossed | Artifact transitioned to immutable archived state; Consumers no longer have access |
| **Archived** | Department Lead archives | (a) Artifact in any mutable state (Draft, AI Polishing, In Review, Consistency Review, Approved, Failed); (b) Department Lead authorization; (c) Justification provided (optional) | Artifact marked Archived; all lifecycle data frozen; 7-year retention begins |

### 4.2 Exit Conditions

| State | Exit Trigger | Next State | Preconditions | Postconditions |
|---|---|---|---|---|
| **Draft** | Initiate AI Polish Cycle | **AI Polishing** | Owner authorization; Artifact ready | First AI Polish Cycle begins; AI Review Sheet created |
| **Draft** | Archive | **Archived** | Department Lead authorization | Artifact immutable; lifecycle data frozen |
| **AI Polishing** | Cycle completes (iteration) | **AI Polishing** | Comments accepted and implemented | `review_sequence` incremented; next iteration possible or submit for review |
| **AI Polishing** | Submit for human review | **In Review** | ≥1 cycle completed; Reviewers designated | `review_sequence` incremented; Review Sheets initialized |
| **In Review** | Approval threshold met | **Consistency Review** | All Reviewers submitted; threshold criteria met | AI consistency analysis initiated |
| **In Review** | Request Re-Review outcome | **In Review** | New review cycle commencing | `review_sequence` incremented; new Review Sheets created |
| **In Review** | Rejection threshold met | **Archived** | Comment Disposition result: rejection threshold | Artifact immutable; archived |
| **In Review** | Department Lead archival (exceptional) | **Archived** | Department Lead authorization | Artifact immutable; archived |
| **In Review** | Department Lead override | **Approved** | Department Lead authorization; override decision | Artifact transitions directly to Approved state; bypasses Consistency Review |
| **Consistency Review** | No inconsistencies (auto) | **Approved** | AI analysis completes; no findings | Artifact immutable; Consumers may access |
| **Consistency Review** | Inconsistencies resolved (auto) | **Approved** | All findings addressed by Owners | Artifact immutable; Consumers may access |
| **Consistency Review** | RP Owner override | **Approved** | RP Owner approval despite findings | Artifact immutable; findings retained in audit; Consumers may access |
| **Consistency Review** | Owner requests revision | **In Review** | Owner needs to address inconsistencies | New review cycle; `review_sequence` incremented; Artifact re-submitted for review |
| **Approved** | Archive | **Archived** | Department Lead authorization | Artifact immutable; archived |
| **Failed** | Manual edit by Department Lead | **Draft** | Department Lead authorization; content edited | Step marked Manually Resolved; Release Package execution resumes |
| **Failed** | Archive | **Archived** | Department Lead authorization | Artifact immutable; archived |
| **Archived** | Restore by Department Lead | **Draft** | Department Lead authorization; justification | New Draft cycle; `review_sequence` reset to 0; timestamps reset |

---

## 5. Review Sequence Counter

### 5.1 Overview

The **`review_sequence`** counter is a monotonically increasing integer (per artifact version) that tracks the cumulative number of review cycles — both AI Polish Cycles and human review cycles — in chronological order. It is crucial for understanding artifact review history and for uniquely identifying Review Packages.

### 5.2 Initialization

- **Initial value:** `0` (at artifact creation)
- **Scope:** Per artifact version (resets on new version creation)
- **Monotonic:** Increases by `1` on specific events; never decreases

### 5.3 Increment Events

**`review_sequence` increments by 1 on the following events:**

1. **AI Polish Cycle Completion** (while in AI Polishing state)
   - First cycle completion: 0 → 1
   - Each subsequent cycle: +1
   - Example: Three AI Polish cycles → sequence values 1, 2, 3 at completion of each cycle

2. **AI Polishing → In Review Transition** (Owner submits for human review)
   - Incremented once when transitioning from AI Polishing to In Review
   - Example: If last AI Polish Cycle completed at sequence 2, transitioning to In Review increments to 3

3. **Request Re-Review Outcome** (while in In Review state)
   - Each time a review cycle concludes with a "Request Re-Review" outcome
   - New human review cycle commences on same artifact version
   - Example: First review cycle at sequence 4, Request Re-Review outcome completes, second review cycle at sequence 5

### 5.4 Non-Reset Events

**`review_sequence` is NOT reset in the following scenarios:**

- Artifact restoration from Archived to Draft
  - Rationale: Ensures (`artifact_id`, `artifact_version`, `review_sequence`) remains globally unique for historical traceability
  - Example: Artifact archived at sequence 7, restored to Draft, and re-submitted → continues from sequence 7 (or 8 if new cycle begins)

### 5.5 Reset Events

**`review_sequence` IS reset to 0 only in the following scenario:**

- New Artifact Version Created
  - Owner-initiated content modification in Draft state
  - Creates immutable new version (`artifact_version` incremented)
  - New version starts with `review_sequence` = 0
  - Example: Version 1 at sequence 10, Owner creates Version 2 in Draft state → sequence reset to 0

### 5.6 Review Package Identification

The tuple `(artifact_id, artifact_version, review_sequence)` is globally unique and serves as the natural key for Review Package identification:
- Each human review cycle produces a Review Package
- Review Package identified by the sequence number at which the review was submitted
- Example: Artifact 12345-A1, Version 3, Sequence 5 → uniquely identifies the Review Package from the 5th review cycle

---

## 6. Artifact Versioning

### 6.1 Artifact Version Semantics

Each artifact has an immutable **`artifact_version`** counter (`1, 2, 3, ...`) that increments only when the Owner initiates a new major revision.

### 6.2 Version Creation Trigger

**New artifact version is created when:**
- Owner-initiated content modification in **Draft** state
- Rationale: Allows Owner to start a fresh review cycle with new baseline content
- Example: Artifact V1 rejected in review; Owner edits content in Draft; new version V2 created; V1 archived; V2 reviews begin

### 6.3 Version Reset of `review_sequence`

**When new version is created:**
- `review_sequence` resets to 0
- New version starts from the beginning of the review cycle sequence
- Old version remains in archive with its final `review_sequence` value

### 6.4 Clarification: Artifact Restoration

**Question:** When an Artifact is restored from Archived to Draft (REQ-DL-003), does it create a new version or continue the existing version?

**Answer (based on requirements):**
- **Most likely:** Continues existing version (does not increment `artifact_version`)
- **Rationale:** REQ-DL-003 says "All lifecycle timestamps for the new Draft cycle shall be reset upon restoration," suggesting it is a new Draft cycle on the same version, not a new version
- **`review_sequence` behavior:** Reset to 0 (REQ-ART-008: "Reset to 0 only when a new Artifact version is created... Never reset on restoration from Archived")
  - This appears contradictory in the requirements and needs clarification
  - **Interpretation:** The requirement says "never reset on restoration," but restoration resets timestamps. This likely means:
    - `review_sequence` is NOT reset to 0 on restoration from Archived (continues from prior value)
    - Owner would need to submit for review again, incrementing `review_sequence` if new review cycle is initiated
    - OR: Restoration implies creating a new version (which would reset `review_sequence`)

**Recommendation:** This ambiguity should be clarified in ALS-RP1-00015-REQ § 4 (Artifact State Transitions). For now, the state machine assumes restoration creates a new Draft cycle on the same version with `review_sequence` reset to 0 (contradicting the "never reset" clause).

---

## 7. AI Polish Cycle Details

### 7.1 Cycle Flow

```
Draft
  ↓ (Owner initiates first AI Polish Cycle)
AI Polishing
  ├─→ AI Teammate evaluates artifact
  ├─→ AI Review Sheet created (not human-visible)
  ├─→ Owner reviews Comments (Accepted/Rejected)
  ├─→ (If accepted) AI Teammate revises artifact
  ├─→ Cycle completes; review_sequence increments
  │
  ├─→ [Iteration Decision]
  │   ├─→ Owner wants another cycle → repeat cycle flow above
  │   └─→ Owner satisfied → Submit for In Review
  │
  └─→ In Review (after ≥1 complete cycle)
```

### 7.2 Mandatory Requirement

- **At least one AI Polish Cycle must complete before Owner may transition to In Review** (REQ-ART-008)
- This is a hard constraint; no exceptions
- Rationale: Ensures baseline quality improvement before human review

### 7.3 AI Review Sheet Lifecycle

- Not an Artifact; governed by Open → Closed lifecycle (see ALS-RP1-00017-REQ)
- Not included in human Review Package
- Contains Comments with Owner Accepted/Rejected dispositions (not Reviewer dispositions)
- Not visible to external Reviewers; internal improvement feedback only
- Associated with the `review_sequence` value at cycle completion

---

## 8. Human Review Cycle Details

### 8.1 Cycle Flow

```
In Review
  ├─→ Owner designates Reviewers
  ├─→ Review Sheets initialized (Open)
  ├─→ Reviewers submit Comments and dispositions
  │   (Approved, Rejected, Modified, Request Re-Review)
  │
  ├─→ [Disposition Aggregation]
  │   ├─→ Approval threshold met → Consistency Review
  │   ├─→ Rejection threshold met → Archived
  │   ├─→ Request Re-Review outcome → remain In Review
  │   │     (AI revises; review_sequence increments)
  │   │     (new review cycle commences)
  │   └─→ [Other outcomes TBD per ALS-RP1-00017-REQ]
  │
  └─→ [Terminal state: Consistency Review or Archived]
```

### 8.2 Multiple Review Cycles Within In Review

- A review cycle may result in "Request Re-Review" disposition
- AI Teammate revises artifact based on Reviewer feedback
- `review_sequence` increments by 1
- New set of Review Sheets created (Open)
- Cycle repeats
- All cycles associated with the same artifact version

### 8.3 Comment Disposition Aggregation

- Comments aggregated per ALS-RP1-00017-REQ
- Approval threshold: All or majority of Reviewers approved (depends on configuration)
- Rejection threshold: Any Reviewer rejected OR majority rejected (depends on configuration)
- Request Re-Review outcome: Specific threshold defined in ALS-RP1-00017-REQ
- **Reference:** ALS-RP1-00017-REQ § 8 (Multi-Reviewer and Approval Requirements)

### 8.4 Review Impasse

- If review cycles reach an impasse (no consensus, threshold never met)
- Owner must make a decision: archive, revise further, or escalate
- **Reference:** ALS-RP1-00015-REQ § 8.6 (Review Cycle Impasse)

---

## 9. Consistency Review Cycle Details

### 9.1 Trigger

Artifact transitions to Consistency Review when:
- Artifact in In Review state
- All Reviewers have submitted dispositions
- Comment Disposition aggregation result: **Approval threshold met**
- System automatically transitions artifact to Consistency Review state

### 9.2 AI Consistency Analysis

**AI Teammate assigned for analysis:**
- Analyzes artifact against **all other Approved artifacts in the same Release Package**
- Identifies potential inconsistencies:
  - Semantic conflicts (contradictory facts, statements)
  - Naming inconsistencies (inconsistent terminology, entity names)
  - Structural inconsistencies (conflicting formats, structures)
  - Tone or style inconsistencies (if applicable)

**Analysis output:**
- Zero or more inconsistency findings
- Each finding includes:
  - Description of inconsistency
  - Reference to conflicting artifact(s)
  - Suggested resolution path

### 9.3 Resolution Paths

**Path 1: No Inconsistencies Found**
- AI analysis finds no issues among prior Approved artifacts in Release Package
- Automatic transition to Approved
- **RP Owner NOT engaged** — no notification or involvement required
- Artifact Owner of newly-reviewing Artifact not notified of analysis

**Path 2: Artifact Owner(s) Successfully Resolve All Findings**
- AI analysis identifies inconsistencies
- Artifact Owner(s) of affected prior artifacts are notified
- Each Artifact Owner makes documented, good-faith effort to resolve findings:
  - Analyzes inconsistency and determines required corrections
  - Assesses whether corrections can be executed within constraints
  - Modifies prior artifact to eliminate inconsistency (requires restoration to Draft and re-review)
- All findings marked as `owner_resolution_status = 'Resolved'`
- Automatic transition to Approved
- **RP Owner NOT engaged** — all findings resolved by Artifact Owners without escalation

**Path 3: Artifact Owner(s) Cannot Resolve — RP Owner Escalation**
- AI analysis identifies inconsistencies
- Artifact Owner(s) of affected prior artifacts are notified
- Artifact Owner makes documented, good-faith effort but determines resolution not possible:
  - Documents why inconsistency cannot be resolved (data unavailability, scope constraints, business decision, etc.)
  - Records `owner_resolution_status = 'Cannot Resolve'`
- **RP Owner automatically engaged** when any finding marked Cannot Resolve
- RP Owner reviews inconsistencies and may:
  - **Accept the inconsistency:** Agree with Artifact Owner that finding cannot be resolved; provide written justification; Artifact transitions to Approved with override record
  - **Direct additional resolution:** Specify required correction and instruct Artifact Owner to execute modification and re-approval
  - **Reassign Artifact Owner:** If finding is material to Release Package coherence, reassign to Owner better positioned to resolve
- Once all directed resolutions complete or RP Owner accepts inconsistencies: Automatic transition to Approved

**RP Owner Engagement Trigger (Key Point):**
- RP Owner is **NOT automatically engaged** when findings are initially identified
- RP Owner **IS automatically engaged** only when an Artifact Owner records `owner_resolution_status = 'Cannot Resolve'` after documented, good-faith resolution attempt
- RP Owner serves as governance authority to resolve deadlocked inconsistencies or accept known inconsistencies with documented justification

### 9.4 Owner Revision Option

- If Artifact Owner needs to revise artifact to address inconsistencies
- Owner may request return to In Review
- Artifact transitions back to In Review; new human review cycle begins
- `review_sequence` increments
- Prior review findings remain in context (not discarded)

### 9.5 Release Package Owner Authority Scope

- Release Package Owner **can override Consistency Review gate only** (REQ-DL-008)
- Release Package Owner **cannot override In Review gate** (human review phase)
- Department Lead **cannot override Consistency Review gate** (reserved for RP Owner)

---

## 10. State Machine Diagram

### 10.1 State Diagram (PlantUML)

```plantuml
@startuml Artifact Lifecycle State Machine

[*] --> Draft: Create Artifact\n(human or AI-authored)

Draft --> AI_Polishing: Owner initiates\nfirst AI Polish Cycle

AI_Polishing --> AI_Polishing: Cycle completes\nreview_sequence++
AI_Polishing --> In_Review: Owner submits\nfor human review\nreview_sequence++

In_Review --> Consistency_Review: Approval threshold met
In_Review --> In_Review: Request Re-Review outcome\nreview_sequence++
In_Review --> Archived: Rejection threshold met

Consistency_Review --> Approved: No inconsistencies found
Consistency_Review --> Approved: Inconsistencies resolved
Consistency_Review --> Approved: RP Owner override
Consistency_Review --> In_Review: Owner requests revision\nreview_sequence++

Approved --> Archived: Department Lead archives

Failed --> Draft: Department Lead\nmanually edits
Failed --> Archived: Department Lead archives

Draft --> Archived: Department Lead archives
AI_Polishing --> Archived: Department Lead archives (alt path)
In_Review --> Archived: Department Lead archives (exceptional)

Archived --> Draft: Department Lead restores\nreview_sequence reset to 0

Archived --> [*]

note right of Draft
  Mutable state
  Artifact created (human or AI)
  review_sequence = 0
  At least 1 AI Polish Cycle required
  before human review
end note

note right of AI_Polishing
  Mutable state
  AI evaluates and revises
  Multiple cycles possible
  review_sequence incremented per cycle
end note

note right of In_Review
  Mutable (Reviewers modify via Comments)
  Human review and feedback
  Multiple cycles via Request Re-Review
  review_sequence incremented per cycle
end note

note right of Consistency_Review
  Mutable (RP Owner only)
  AI checks for inconsistencies
  against other Approved artifacts
  Owner or RP Owner resolves findings
end note

note right of Approved
  Immutable (content-wise)
  Consumer-accessible
  allowed_users_list may be updated
  No further review cycles
end note

note right of Failed
  Immutable until recovery
  AI step execution failed
  Awaits manual recovery or archival
  review_sequence maintained
end note

note right of Archived
  Terminal, immutable state
  Retention: 7 years
  Restores to Draft (creates new cycle)
end note

@enduml
```

### 10.2 Rendered Diagram

To render this diagram, use:
- **Kroki (Online):** https://kroki.io/plantuml/svg/[URL-encoded PlantUML]
- **PlantUML (Local):** `plantuml -Tsvg artifact-state-machine.puml`
- **Mermaid (Alternative):** Convert to Mermaid syntax if preferred

---

## 11. Relationship to Release Package Lifecycle

Artifact states and Release Package states are **orthogonal but coordinated**:

| Release Package State | Artifact Lifecycle Impact |
|---|---|
| **Draft** | No artifacts created; Release Package parameters define sensitivity classifications for future artifacts |
| **In Progress** | Artifacts may be in any state (Draft, AI Polishing, In Review, Consistency Review, Approved, Failed) depending on step execution order |
| **Execution Paused** | Artifact creation paused; existing artifacts frozen in current state; Failed artifacts awaiting recovery |
| **Complete** | All artifacts finalized (Approved or Archived); no further state transitions initiated by Release Package |
| **Failed** | Artifacts remain in current state; no further transitions from Release Package execution |
| **Rolled Back** | All artifacts created → Archived (overrides any prior state); REQ-EXEC-031 |
| **Archived** | All artifacts remain in their current states; Release Package no longer orchestrates changes |

### Important Distinction

An artifact's state is **independent** of Release Package execution state. An artifact may be in **In Review** state while the Release Package is **Complete** (if the Release Package has no further steps and all artifacts have been submitted for review).

---

## 12. Related Documents

- **ALS-RP1-00015-REQ — Alongside Artifact Requirements** (authoritative source for artifact lifecycle and state transitions)
- **ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements** (authoritative source for Review Sheet lifecycle and Comment Disposition)
- **ALS-RP1-00019-REQ — Alongside Artifact Access Control Requirements** (Department Lead elevated operations on artifacts)
- **ALS-RP1-00020-REQ — Alongside AI Teammate Execution Requirements** (failed artifact transitions during step execution)
- **ALS-RP1-00023-SDD — Release Package State Machine** (Release Package states and orchestration)

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
