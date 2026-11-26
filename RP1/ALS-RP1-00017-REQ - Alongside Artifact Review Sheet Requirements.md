# Alongside Artifact Review Sheet Requirements

**Document ID:** ALS-RP1-00017-REQ  
**Version:** 1.21.0  
**Status:** Draft  
**Date:** 2026-05-08  
**Audience:** Engineering, Architecture, Product Leadership  

**Related Documents:**
- ALS-RP1-00001-TERM — Alongside Terminology
- ALS-RP1-00005-DATA — Alongside Data Model
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Review Sheet Entity Requirements](#2-review-sheet-entity-requirements)
3. [Comment Disposition](#3-comment-disposition)
4. [Access Control Requirements](#4-access-control-requirements)
5. [Audit Requirements](#5-audit-requirements)
6. [Performance Requirements](#6-performance-requirements)
7. [Storage Requirements](#7-storage-requirements)
8. [Field Properties Specification](#8-field-properties-specification)
9. [Definitions](#9-definitions)

---

## 1. Purpose & Scope

### 1.1 Purpose

This document specifies the requirements for the **Review Sheet data structure, field properties, and access control** within the Alongside platform. A Review Sheet is the unified container for review feedback across all review contexts.

### 1.2 In Scope

This document **exclusively** covers:

1. **Review Sheet Structure & Format** — the unified data model for Review Sheets, Comments, and Discussion entries used across all review contexts (human reviews and AI Review type in both AI Pre-Review and AI Post-Review phases), including field definitions (§8).
2. **Field Properties & Constraints** — the data types, nullable rules, enumeration values, and format specifications for all Review Sheet fields (§8).
3. **Access Control Rules** — who may read, write, or append to Review Sheets and Comments based on actor persona (§4, REQ-RS-006).
4. **Comment Disposition Mechanics** — how the Artifact Owner records Comment Dispositions (`Accepted`, `Modified`, `Refused`) as a metadata operation on the Review Sheet (§3, REQ-RS-009 through REQ-RS-016). **Note:** The mechanics describe the metadata recording only—the separate Artifact regeneration process triggered by these dispositions is **not** covered here.
5. **Review Sheet Lifecycle States** — the two states (`Open`, `Closed`) and the immutability rules governing transitions (§3.3, §3.4).
6. **Archival & Storage** — Review Package creation, content snapshot storage, and retention rules (§7).
7. **Audit Event Requirements** — the immutable audit records produced for Review Sheet events (§5).

### 1.3 Out of Scope — Review Process

This document **explicitly does not** cover the **review process** itself, which is defined in **ALS-RP1-00015-REQ**. Out of scope:

- **When reviews are triggered** — When does a human review cycle start? When is AI Pre-Review initiated? When is AI Post-Review triggered? (→ ALS-RP1-00015-REQ)
- **Review orchestration** — How are multiple reviewers assigned and coordinated? How are Review Sheets from multiple reviewers aggregated? (→ ALS-RP1-00015-REQ)
- **Artifact regeneration process** — When and how are Comments with `Accepted` or `Modified` dispositions applied to the Artifact? What happens to the Artifact version? (→ ALS-RP1-00015-REQ)
- **State transitions on Artifact** — How does the Artifact move between lifecycle states (e.g., `Human Review` → `AI Post-Review` → `Approved`) in response to review outcomes? (→ ALS-RP1-00015-REQ)
- **Approval aggregation logic** — How are multiple reviewer dispositions combined to reach an overall approval decision? (→ ALS-RP1-00015-REQ)
- **Re-review cycle initiation** — How are new review cycles created when a `Request Re-Review` disposition is recorded? (→ ALS-RP1-00015-REQ)

**Key distinction:** This document defines **what a Review Sheet looks like and who can access it**. ALS-RP1-00015-REQ defines **what happens to the Artifact as a result of reviewing a Review Sheet**.

### 1.4 Unified Review Sheet Format

A unified Review Sheet structure and Comment format is used across all review contexts (human reviews and AI Review type in both AI Pre-Review and AI Post-Review phases). The structure and field properties are identical; the semantics and constraints differ:

- **Comment Structure**: Identical for all contexts — description/location, impact, recommendation, plus integrated discussion thread (fields defined in §8.2).
- **Disposition Vote Model**: Identical field structure, but constrained differently per context:
  - Human reviews: `Approved` | `Request Re-Review` | `Rejected`
  - AI Review type (both AI Pre-Review and AI Post-Review): `Approved` only (Owner decides next action based on findings)
- **Comment Disposition Recording**: Identical mechanics for all contexts — Owner records `Accepted` | `Modified` | `Refused` per Comment (§3).
- **Access Control**: Identical rules per actor persona (Reviewer, Owner, Initiator) (§4, REQ-RS-006).
- **Post-Closure Treatment**: Different handling—human Review Sheets and AI Post-Review Review Sheets are archived in Review Packages; AI Pre-Review Review Sheets are deleted as temporary documents (§7).

### 1.5 Review Sheet Lifecycle

Review Sheets have their own distinct, bounded lifecycle that is entirely separate from the standard Artifact lifecycle. A Review Sheet is not an Artifact and does not participate in the Artifact state machine. Its lifespan is bounded by the review cycle that produced it.

| State | Description |
|---|---|
| **Open** | The Review Sheet is active during its review cycle. Reviewer authors Comments and records a disposition vote. After submission, Owner records Comment Dispositions and both parties conduct discussions. Review Sheet enters `Open` state upon creation. **Remains Open until the Owner explicitly requests closure—no automatic transitions occur.** |
| **Closed** | Owner **explicitly** requests closure via manual operation after all Comment Dispositions are recorded and closure preconditions are met. Fully immutable thereafter. Archived into Review Package (human & AI Post-Review) or deleted as temporary document (AI Pre-Review). Review Sheets **never** transition to Closed automatically; closure is always a result of Owner's manual request. |

Review Sheets are never eligible for RAG indexing and are never visible to Consumers.

### 1.6 Requirement Terminology

| Term | Meaning |
|---|---|
| **shall** | Mandatory requirement. Non-compliance constitutes a defect. |
| **should** | Recommended requirement. Deviation requires documented justification. |
| **could** | Optional capability. Desirable but not required for MVP. |

---

## 2. Review Sheet Entity Requirements

This section specifies the detailed requirements governing Review Sheet creation, structure, submission, access, roles, and closure. See §1 for the unified format overview, lifecycle definition, and scope.

### 2.1 Creation and Structure

- **REQ-RS-001:** For each designated Reviewer of an Artifact (human reviewer or AI Teammate), the system **shall** create exactly one Review Sheet, linked to that Reviewer's identity, the Artifact under review (`artifact_id`), the Artifact version (`artifact_version`), and the current review sequence (`review_sequence`). The created Review Sheet **shall** enter `Open` state immediately upon creation. The `review_sequence` field is a non-negative integer starting at 0 and incremented for each successive review cycle. The combination of `artifact_id`, `artifact_version`, and `review_sequence` uniquely identifies the review cycle. The `review_sequence` field is identical regardless of review type (human or AI). Review Sheet field structure and properties are specified in §8.1 (Field Properties Specification).

- **REQ-RS-002:** A Review Sheet **shall** contain zero or more individual Comments using the unified Comment structure. Each Comment **shall** include five components:
  - **Identifier** — a unique comment identifier within the Review Sheet
  - **Description and Location** — a description of the identified issue or finding and its location within the Artifact (e.g., section, heading, line number, or specific reference)
  - **Impact** — the impact or consequence of the issue (e.g., severity, scope of effect, business consequence)
  - **Recommendation** — recommended action(s) to resolve or address the issue
  - **Discussion Thread** — an append-only thread of messages between the Reviewer (who authored the Comment) and the Owner (see REQ-RS-002a through 002c for discussion mechanics)

  The first four fields (identifier, description/location, impact, recommendation) are submitted with the Review Sheet and become immutable. The Discussion Thread is empty at submission and **shall** be populated with append-only entries as the Owner and Reviewer communicate.

  - **REQ-RS-002a:** The Discussion Thread within each Comment **shall** be recorded as an append-only chat record attached to that Comment. Each Discussion entry **shall** include: the author's identity (UUID of the Reviewer, AI Teammate, or Owner), timestamp, and message text. The `author_type` field **shall** be recorded as `Reviewer`, `AI Teammate`, or `Owner` (see §8.3 for Discussion Entry field properties). (Immutability of Discussion entries is defined in §3.4 REQ-RS-018.)

  - **REQ-RS-002b:** Discussion entries **shall** only add context, clarification, or negotiation — they **shall not** replace or alter the original Comment's core fields. (Protection of core Comment fields is defined in §3.4 REQ-RS-017.)

  - **REQ-RS-002c:** When the Owner does not accept a Comment as-is, the Owner **shall** post a Discussion entry to initiate dialogue (see REQ-RS-013 for discussion mechanics). The Artifact Owner and Reviewer/AI Teammate **may** post subsequent Discussion entries to clarify the Comment's intent, negotiate resolution, and reach consensus on the Comment Disposition. Discussion continues until the Owner records a final Comment Disposition (`Accepted`, `Modified`, or `Refused`).

  - **REQ-RS-002d:** Each Comment identifier **shall** be auto-generated by the system in sequential order based on creation timestamp (e.g., `C001` for the first Comment created, `C002` for the second, etc.). The sequential format **shall** be `C` followed by a three-digit zero-padded number (e.g., `C001`, `C002`, `C003`, ... `C999`). Comment identifiers **shall** be assigned at Comment creation time and **shall not** change thereafter, regardless of any subsequent reordering of Comments. Comment identifiers **shall not** be editable by any actor and **shall** serve as the immutable primary reference for discussing or dispositioning that Comment.

- **REQ-RS-003:** A Review Sheet **shall** record the Reviewer's overall disposition vote for the Artifact. The disposition vote **shall** be required before a Review Sheet is considered complete and submittable. For human reviews, the disposition **may** be `Approved`, `Request Re-Review`, or `Rejected`. For AI Review type (in AI Pre-Review or AI Post-Review phase), the disposition **shall** always be `Approved` (the Owner decides next action based on the review findings). A Reviewer **may** submit an `Approved` disposition with or without Comments.
- **REQ-RS-004:** Review Sheet Comment requirements by disposition type are as follows:

  - **REQ-RS-004a:** A Review Sheet with a disposition of `Request Re-Review` **shall** contain at least one Comment. The Comment **shall** explain the basis for the re-review request. The system **shall** prevent submission of a `Request Re-Review` Review Sheet that contains no Comments.

  - **REQ-RS-004b:** A Review Sheet with a disposition of `Rejected` **shall** contain at least one Comment. The Comment **shall** explain why the Reviewer believes the Artifact does not fulfill its stated purpose and cannot be approved even with the incorporation of review Comments. The system **shall** prevent submission of a `Rejected` Review Sheet that contains no Comments.


### 2.2 Submission and Closure

- **REQ-RS-005:** Submitting a Review Sheet constitutes the Artifact Reviewer's formal delivery of their feedback to the Artifact Owner. The following rules **shall** govern the state of the Review Sheet after submission:
  - **REQ-RS-005a:** Upon submission, the Review Sheet's Comments and disposition vote become subject to the immutability rules defined in §3.4 (REQ-RS-017).
  - **REQ-RS-005b:** After submission, Discussion entries **may** be appended to individual Comments by the Artifact Owner or the Artifact Reviewer (see REQ-RS-013 for how discussions are initiated and conducted). The Review Sheet **shall** remain open for Comment Discussion activity until it is closed upon the Owner's explicit manual closure request (see REQ-RS-008). **Review Sheets are never automatically closed.**

- **REQ-RS-005c — Manual Closure Only:** Review Sheets **shall never** transition to `Closed` state automatically. Closure is exclusively a result of the Artifact Owner's explicit manual request. Any system attempt to automatically close a Review Sheet **shall** be prevented. (See REQ-RS-008 for closure preconditions and operation details.)

- **REQ-RS-005d — Pre-Submission Comment Mutability:** Before the Review Sheet is submitted, the Artifact Reviewer **shall** have full read/write access to Comments, including the ability to create, edit, and delete Comments. Comments remain fully mutable until the Review Sheet is submitted. Upon submission, all Comments become immutable per REQ-RS-017.

### 2.3 Access

- **REQ-RS-006:** Access to a Review Sheet **shall** be governed by the following rules per actor:
    - **REQ-RS-006a — Artifact Reviewer** (the Reviewer designated for the Artifact under review): **shall** have read/write access to their Review Sheet until it is submitted. After submission, the Artifact Reviewer **shall** have read access and the right to append Discussion entries to Comments (see REQ-RS-005b). The Comments and disposition vote are immutable per REQ-RS-005a.
    - **REQ-RS-006b — Artifact Owner** (the Owner of the Artifact under review): **shall** have read access and append rights to record Comment Dispositions on the Review Sheet. All Comment Disposition actions performed by the Artifact Owner **shall** be reflected directly in the Review Sheet.
    - **REQ-RS-006c — Artifact Initiator** (the Initiator of the Artifact under review): **shall** have read-only access to all submitted Review Sheets for the current review instance. If the Artifact Initiator also holds the Owner or Reviewer persona on the Artifact under review, access **shall** be governed by the corresponding rule above rather than this read-only default.
    - **REQ-RS-006d — Department Lead**: Department Lead of the Artifact under review as well as all Department Leads of ancestor departments until the tenant level **shall** have read-only access to human Review Sheets for the current review instance. If a Department Lead also holds the Owner or Reviewer persona, access is governed by the corresponding rule above instead.

### 2.4 Review Sheet Roles and Responsibilities

Two actors govern each Review Sheet with complementary and non-overlapping responsibilities: the **Reviewer** (human or AI), who authors the review content and expresses a disposition, and the **Artifact Owner**, who validates, clarifies, and acts on that content using the Review Sheet as the shared record.

**Reviewer responsibilities (Human or AI):**
The Reviewer is the sole author of the Review Sheet. Using the Review Sheet, the Reviewer:
- Records zero or more Comments, each identifying a specific location within the Artifact and describing the finding/feedback.
- Records an overall disposition vote expressing their verdict on the Artifact version under review. For human reviews: `Approved`, `Request Re-Review`, or `Rejected`. For AI reviews: always `Approved` (Owner decides next action).
- Submits the completed Review Sheet to the Artifact Owner, after which the Comments and disposition vote become permanently immutable with no correction path (see REQ-RS-005a).
- Participates in discussions within Comments initiated by the Artifact Owner to clarify the intent of submitted Comments and reach a documented consensus on Comment Disposition (see §3.2).
- For human reviews only: If the Reviewer believes the Artifact requires re-evaluation after comments have been applied, they **shall** set their disposition vote to `Request Re-Review` before submitting the Review Sheet.

**Artifact Owner responsibilities:**
The Artifact Owner holds no authoring rights on the Review Sheet's Comments or disposition vote. Using the Review Sheet as a shared record, the Artifact Owner:
- Reviews all submitted Comments and, for each Comment, either accepts it directly or initiates a discussion within the Comment with the Reviewer to clarify, negotiate, and reach a documented consensus.
- Records a formal Comment Disposition (`Accepted`, `Modified`, or `Refused`) for every Comment across all submitted Review Sheets, based on the agreed outcome of any discussion.
- Based on the Comment Dispositions and the Review Sheet's disposition vote, decides on next action (e.g., for human `Rejected` vote: reject the Artifact; for AI `Approved`: decide whether to iterate or proceed).

- **REQ-RS-007:** The system **shall** automatically designate the Reviewer as the sole author of their Review Sheet at creation time. No other actor **shall** be permitted to author, modify, or submit the Review Sheet on behalf of the Reviewer.

- **REQ-RS-007a — Review Cycle Closure Gate (Critical Constraint):** The system **shall** enforce a mandatory constraint: the review cycle **shall not** transition to a closed state if one or more Review Sheets for that review cycle remain in `Open` state. All Review Sheets associated with a review cycle **must** be successfully transitioned to `Closed` state before the review cycle itself may close. This requirement applies uniformly to all review types: human reviews, AI Pre-Review cycles, and AI Post-Review cycles. The enforcement of this gate—including any attempt to close a review cycle while Review Sheets remain Open—is implemented in ALS-RP1-00015-REQ and **shall** return an error status (e.g., 409 Conflict) with a message stating which Review Sheets remain unclosed.
- **REQ-RS-008 — Review Sheet Closure:** The Artifact Owner **shall** manually and explicitly request closure of each Review Sheet (or all Review Sheets for a review instance collectively) when the following precondition is met. The Owner may request closure of a Review Sheet only after the following condition is met for that Review Sheet:
  - (a) All Comments across all submitted Review Sheets for that review instance have been assigned a final Comment Disposition (`Accepted`, `Modified`, or `Refused`)

  **Review Sheet Closure Operation:** Upon the Owner's explicit closure request, the system **shall** close the specified Review Sheet(s) by performing one of the following:
  - **For AI Pre-Review phases:** **Atomically** (1) transition the Review Sheet to `Closed` state, and (2) delete the Review Sheet from persistent storage before the closure response is returned to the Owner. If deletion fails, the entire closure operation **shall** roll back and the Review Sheet **shall** remain in `Open` state. Deleted AI Pre-Review Review Sheets leave no audit trail and cannot be recovered.
  - **For human reviews and AI Post-Review phases:** Transition the Review Sheet to `Closed` state. The Review Sheet remains in persistent storage for inclusion in the Review Package (see §7).

  **Review Cycle Closure Gate (Separate Operation):** The closure of the review cycle itself (human review cycle, AI Pre-Review cycle, or AI Post-Review cycle) is independent from individual Review Sheet closure. However, the review cycle **shall not** close if any Review Sheet for that cycle remains in `Open` state (see REQ-RS-007a). Review Package creation and archival occur as part of review cycle closure, not Review Sheet closure. See ALS-RP1-00015-REQ for review cycle closure requirements and enforcement of the Review Sheet status gate.

  **Key Principle:** No automatic closure occurs at any level. The Owner's explicit manual request is required to close each Review Sheet, and the review cycle itself is blocked from closure by a mandatory gate until all Review Sheets are closed.

---

## 3. Comment Disposition

The Artifact Owner is responsible for recording a Comment Disposition for every Comment on every submitted Review Sheet. No Comment may be left without a final recorded disposition before the Artifact under review may proceed. Recording a disposition (`Accepted`, `Modified`, or `Refused`) is a metadata operation — it schedules the Comment (or its Discussion-agreed variation) for the next Artifact regeneration but does not immediately modify the Artifact content. Artifact content is updated in a single batch regeneration triggered by the Owner once all Review Sheets have been submitted and all Comments dispositioned (see ALS-RP1-00015-REQ REQ-REV-009). An `Accepted` disposition means the original Comment Recommendation is applied; a `Modified` disposition means the Discussion Thread is the authoritative source for what to apply; a `Refused` disposition excludes the Comment entirely.

### 3.1 Comment Disposition Process

- **REQ-RS-009:** For every Comment on every submitted Review Sheet in the current review instance, the Artifact Owner **shall** record a final Comment Disposition through one of the following two paths:
    - **REQ-RS-009a — Direct Acceptance:** If the Artifact Owner agrees with the Comment as stated and intends to apply it to the Artifact, they **may** record an `Accepted` disposition immediately without initiating a discussion. An `Accepted` disposition indicates the Owner's intent to incorporate the Comment's Recommendation into the next artifact regeneration (per ALS-RP1-00015-REQ).
    - **REQ-RS-009b — Comment Discussion:** If the Artifact Owner does not accept the Comment as stated, they **shall** post a Discussion entry to the Comment (per REQ-RS-013) before recording a final disposition, ensuring no Comment is silently disregarded. The disposition recorded at the close of the discussion **shall** be one of: `Accepted` (the Comment is applied as stated in the original Recommendation field), `Modified` (the Owner shall post a final Discussion entry that explicitly begins with "Final modification:" and states the specific modification to apply; this entry becomes the authoritative source for artifact modification per ALS-RP1-00015-REQ), or `Refused` (the Comment will not be applied, with the basis documented in the discussion). No Comment **shall** be dispositioned as `Modified` or `Refused` without a prior Comment Discussion establishing the basis for that disposition.
    
    - **REQ-RS-009c — Final Modification Entry:** When the Artifact Owner intends to record a `Modified` disposition, the Owner **shall** post a Discussion entry before recording the disposition. This entry **shall** begin with the phrase "Final modification:" and state the specific modification text or change that will be applied to the Artifact. The "Final modification:" entry **shall be the final substantive Discussion entry** posted before the `Modified` disposition is recorded; no further Discussion entries may be posted to that Comment after the disposition is recorded. This entry is immutable (per REQ-RS-018) and serves as the definitive specification of what will be applied during artifact regeneration.

    - **REQ-RS-009d — Modified Disposition Enforcement:** The system **shall** prevent the Artifact Owner from recording a `Modified` disposition for a Comment unless a Discussion entry beginning with "Final modification:" exists in that Comment's Discussion Thread. Any attempt to record a `Modified` disposition without this entry **shall** be rejected with a `422 Unprocessable Entity` error, and the Owner **shall** be required to post the required "Final modification:" entry before the disposition can be recorded.
- **REQ-RS-010:** The system **shall** prevent the Owner of the Artifact under review from issuing a final approval decision until the following conditions are met:
  - (a) Every Review Sheet for the current review instance has been submitted with a recorded disposition vote
  - (b) All Comments across all submitted Review Sheets have been assigned a final Comment Disposition (same condition as REQ-RS-008(a) for Review Sheet closure)
- **REQ-RS-011:** A Review Sheet containing no Comments **shall** have a disposition vote of `Approved` only (no-comment `Request Re-Review` and `Rejected` dispositions are prohibited per REQ-RS-004a and REQ-RS-004b). Such a Review Sheet requires no Comment Disposition processing by the Artifact Owner, as the no-comment `Approved` disposition is unconditional.
- **REQ-RS-012:** Only the Artifact Owner **shall** be permitted to record Comment Dispositions on a Review Sheet. No authoring or editing rights on the Review Sheet's Comments or disposition vote are conferred to the Artifact Owner; the Artifact Owner may only add Comment Dispositions, not modify Comments or the disposition vote. No other actor **shall** set or override a Comment Disposition.

### 3.2 Comment Discussion Workflow

- **REQ-RS-013 — Initiating Comment Discussions:** A Comment Discussion is initiated when the Artifact Owner posts the first Discussion entry to a Comment. When the Owner does not accept a Comment as-is, the Owner **shall** post a Discussion entry within that Comment to initiate dialogue and solicit the Reviewer/AI Teammate's input. The Artifact Reviewer/AI Teammate **shall** be notified of new Discussion entries and **shall** participate in the Discussion Thread to provide clarification, propose modifications, or express objections.

- **REQ-RS-014:** It is the responsibility of the Artifact Owner to drive each Comment's Discussion Thread and record the final Comment Disposition. The Owner **shall** engage the Reviewer in Discussion before recording a disposition for any Comment the Owner does not initially accept as-is. However, the Owner retains full authority to record a `Modified` or `Refused` disposition even if the Reviewer disagrees, provided the basis for disagreement is documented in the Discussion Thread. Discussion entries **may** include clarifications, proposed modifications, negotiated resolutions, or expressions of disagreement — all documented within the Comment itself per REQ-RS-002a-c. The Discussion Thread serves as the record of the Owner's decision-making process.

- **REQ-RS-015:** Comment Discussions (Discussion entries within Comments) and the negotiation of Comment Dispositions **shall not** trigger a state transition on the Artifact under review. The Artifact **shall** remain in `Human Review` state throughout the entire Comment Disposition process, regardless of the number or duration of discussion within individual Comments.

### 3.3 Comment Disposition Mutability

- **REQ-RS-016:** Comment Dispositions recorded by the Artifact Owner **shall** be mutable while the Review Sheet remains in `Open` state. The Owner **may** revise a Comment Disposition at any time before requesting closure of the Review Sheet, particularly if discussions are reopened or if the Owner's position changes based on further clarification. Once the Review Sheet is closed (transitioned to `Closed` state per REQ-RS-008), Comment Dispositions **shall** become permanently immutable and may not be changed. Each Comment's `disposition` field is independent; concurrent updates to different Comments' dispositions do not require locking or conflict detection, as they operate on separate fields with no shared state.

### 3.4 Immutability Principles

The following immutability model applies across all Review Sheet types and shall not be bypassed:

- **REQ-RS-017:** Upon submission of a Review Sheet by the Artifact Reviewer, the following entities **shall** become permanently immutable and no modification is permitted:
  - (a) Each Comment's four core fields (description/location, impact, recommendation, identifier)
  - (b) The Reviewer's disposition vote (`Approved`, `Request Re-Review`, or `Rejected`)
  
  No actor **shall** have edit or delete rights on submitted Comment core fields or disposition votes. Only the Artifact Reviewer may correct mistakes by initiating a new review cycle (see REQ-RS-008).

- **REQ-RS-018:** Discussion entries within each Comment **shall** become immutable immediately upon posting and **shall never** be edited, deleted, modified, or supplemented (including via "clarifying entries"). Each Discussion entry **shall** be recorded with timestamp and author. Any errors in Discussion entries remain immutable in the audit record; the author may not post follow-up entries to correct or clarify the original. The core Comment fields (description/location, impact, recommendation) **shall never** be modified by any Discussion entry — Discussion entries only add context (per REQ-RS-002b).

- **REQ-RS-019:** Comment Dispositions **may** be revised by the Artifact Owner while the Review Sheet remains in `Open` state (see REQ-RS-016). Once the Review Sheet is closed (transitioned to `Closed` state per REQ-RS-008), Comment Dispositions **shall** become permanently immutable. No actor, including the Owner, **shall** modify, delete, or override a recorded disposition after the Review Sheet is closed.

- **REQ-RS-020:** Upon closure of a Review Sheet (transitioning to `Closed` state per REQ-RS-008), the entire Review Sheet — including all Comments, Discussion entries, disposition votes, Comment Dispositions, and metadata — **shall** become fully immutable. A Closed Review Sheet **shall** be accessible only through its containing Review Package and **shall** never be modified, partially archived, or re-opened. This immutability persists indefinitely as part of the audit record.

- **REQ-RS-021:** The Review Sheet state transition from `Open` to `Closed` **shall** be atomic. The state change and the transition of all Comment Disposition fields to immutability **shall** occur in a single atomic operation. Any attempt to update a Comment Disposition that is received after the state transition commits to `Closed` **shall** be rejected with a `409 Conflict` response, indicating that the Review Sheet is no longer in `Open` state and Dispositions are immutable. There is no pre-closure locking phase; updates that race with closure may be rejected, and the requestor shall retry or treat the closure as committed.

- **REQ-RS-021a — Comment Scope Prevents Multi-Party Concurrent Disposition Updates:** Each Review Sheet is uniquely created for exactly one Reviewer (per REQ-RS-001 and REQ-RS-001a-i: the natural key includes `reviewer_id`). Each Comment belongs exclusively to one Review Sheet. Therefore, concurrent updates to the same Comment's disposition cannot originate from different Reviewers or AI Teammates—only the single designated Reviewer/AI Teammate for that Review Sheet submits Comments, and only the Artifact Owner records dispositions on those Comments. Concurrent disposition updates are limited to the Artifact Owner making multiple simultaneous updates across Comments, which is handled by standard optimistic concurrency control: if two updates to different Comments' dispositions race, both succeed independently; if two updates to the *same Comment's* disposition race, standard DB last-write-wins or pessimistic lock semantics apply (implementation-specific, not constrained by this specification).

---

## 4. Access Control Requirements

### 4.1 Access Control Model

Access to Review Sheets is governed by persona-specific rules: **detailed persona-specific rules** per actor category with specific operation rights (read, write, append, view discussions). These rules are the **authoritative source** for Review Sheet access and take precedence over the summary table below.

**For All Review Sheet Types:** REQ-RS-006 defines granular access rules per actor persona (Reviewer, Owner, Initiator, Department Lead) with specific operation rights (read, write, append, view discussions). These persona-specific rules apply uniformly to human Review Sheets and AI Review Sheets (regardless of whether the AI Review occurs in AI Pre-Review or AI Post-Review phase).

**Summary Permissions Table:** REQ-RS-ACC-001 below provides a quick reference for common operations. It **supplements** (not replaces) the detailed rules in REQ-RS-006. When a specific operation's requirements conflict between this table and the detailed rules, **the detailed requirement (REQ-RS-006) is authoritative**.

---

- **REQ-RS-ACC-001:** The following permissions **shall** apply to human Review Sheet operations per actor category (see REQ-RS-006 for detailed persona-specific rules):

| Operation | AI Teammate | User | Department Lead | Administrator |
|---|---|---|---|---|
| Complete and submit Review Sheet | If Artifact Reviewer | If Artifact Reviewer | If Artifact Reviewer | — |
| View own submitted Review Sheet | If Artifact Reviewer | If Artifact Reviewer | If Artifact Reviewer | — |
| View all Review Sheets for a review instance | If Artifact Owner or Artifact Initiator | If Artifact Owner or Artifact Initiator | Yes (human Review Sheets) | — |
| Manage Comment Dispositions | If Artifact Owner | If Artifact Owner | If Artifact Owner | — |
| Initiate and post to Comment Discussion | If Artifact Owner or Artifact Reviewer | If Artifact Owner or Artifact Reviewer | If Artifact Owner or Artifact Reviewer | — |
| View Comment Discussions | If Artifact Owner, Artifact Reviewer, or Artifact Initiator | If Artifact Owner, Artifact Reviewer, or Artifact Initiator | Yes (human Review Sheets) | — |

**Note on AI Teammate Permissions:** When an AI Teammate is designated as the Artifact Reviewer, it shall have identical permissions to a human User in the Reviewer role. The "If Artifact Reviewer" condition applies equally to both AI Teammates and human Users. This includes the ability to submit Review Sheets, view their own submitted Review Sheets, post Discussion entries, and participate in all reviewer-level operations defined in REQ-RS-006a.

---

## 5. Audit Requirements

Every Review Sheet event for human reviews and AI Post-Review phases **shall** produce an immutable audit record co-committed with the triggering action via the Outbox Pattern. There are no silent operations on human Review Sheets or AI Post-Review Review Sheets (see ALS-RP1-00015-REQ REQ-POL-009). AI Pre-Review cycles do not produce audit records (see §5.2).

### 5.1 Human Review Sheet Audit Events

- **REQ-RS-AUD-001:** Review Sheet created — **shall** capture: `review_sheet_id`, `reviewer_id`, `artifact_id`, `artifact_version`, `review_sequence`, `review_id`, `tenant_id`, `timestamp`.
- **REQ-RS-AUD-002:** Review Sheet submitted — **shall** capture: `review_sheet_id`, `reviewer_id`, `disposition_vote`, `comment_count`, `timestamp`.
- **REQ-RS-AUD-003:** Review Sheet closed — **shall** capture: `review_sheet_id`, `artifact_id`, `review_id`, `artifact_version`, `review_sequence`, `review_outcome`, `tenant_id`, `timestamp`. The `review_outcome` field **shall** record the human reviewer's disposition vote and **shall** be one of: `Approved` (the reviewer voted `Approved`); `Request Re-Review` (the reviewer voted `Request Re-Review`); `Rejected` (the reviewer voted `Rejected`). These outcomes are determined solely by the reviewer's disposition vote recorded in the Review Sheet, independent of any subsequent artifact state transitions.

### 5.2 AI Post-Review Audit Events

The following audit events **shall** be produced for AI Post-Review cycles only. AI Pre-Review cycles do not produce audit records.

- **REQ-RS-AUD-004:** AI Review Sheet created — **shall** capture: `ai_review_sheet_id`, `ai_teammate_id`, `artifact_id`, `artifact_version`, `ai_review_sequence`, `tenant_id`, `timestamp`.
- **REQ-RS-AUD-005:** AI Review Sheet submitted by AI Teammate — **shall** capture: `ai_review_sheet_id`, `ai_teammate_id`, `artifact_id`, `artifact_version`, `ai_review_sequence`, `comment_count`, `tenant_id`, `timestamp`. A zero `comment_count` is a valid submission and **shall** be recorded.
- **REQ-RS-AUD-006:** Owner Accept/Reject decision recorded on an AI Review Sheet Comment — **shall** capture: `ai_review_sheet_id`, `comment_id`, `owner_id`, `decision` (`Accepted` | `Refused`), `artifact_id`, `ai_review_sequence`, `tenant_id`, `timestamp`.
- **REQ-RS-AUD-007:** Artifact revised following accepted AI Review Comments — **shall** capture: `artifact_id`, `ai_teammate_id`, `prior_artifact_version`, `new_artifact_version`, `accepted_comment_count`, `ai_review_sequence`, `tenant_id`, `timestamp`. This event **shall** only be produced when at least one Comment was `Accepted`; no revision event is produced when all Comments are `Refused`.
- **REQ-RS-AUD-008:** AI Review completed — Owner decision — **shall** capture: `artifact_id`, `owner_id`, `ai_review_sequence`, `owner_decision`, `tenant_id`, `timestamp`. The specific decision values and corresponding state transitions are defined in ALS-RP1-00015-REQ based on the review context and outcome.

---

## 6. Performance Requirements

| Requirement | Target |
|---|---|
| **REQ-RS-PERF-001** Review Sheet creation response time | P95 ≤ 500ms |
| **REQ-RS-PERF-002** Review Sheet submission response time | P95 ≤ 500ms |
| **REQ-RS-PERF-003** Comment Disposition recording response time | P95 ≤ 500ms |
| **REQ-RS-PERF-004** Load all Review Sheets for a review instance | P95 ≤ 1,000ms |

---

## 7. Storage Requirements

- **REQ-RS-STR-001:** Upon completion of a human review cycle or AI Post-Review cycle, the system **shall** create a Review Package, except for AI Pre-Review cycles (see REQ-RS-STR-001d).

  - **REQ-RS-STR-001a:** A Review Package **shall** be created when the review cycle completion results in one of the following outcomes:
    - The Artifact proceeds to `AI Post-Review` (approval path, with or without changes)
    - The Artifact enters a new review cycle (Request Re-Review path)
    - The Artifact is transitioned to `Archived` (rejection path)

  - **REQ-RS-STR-001b:** A Review Package **shall** contain:
    - A snapshot of the Artifact content as it existed when submitted for that review cycle (identified by `artifact_version` and `review_sequence`)
    - All Review Sheets produced by the designated Reviewers for that review instance
    - All associated Comment Discussions

  - **REQ-RS-STR-001c:** The Review Package **shall** be created and archived before any content changes are applied to the Artifact and before any subsequent state transition occurs.

  - **REQ-RS-STR-001d:** No Review Package **shall** be created for AI Pre-Review cycles. AI Pre-Review Review Sheets are temporary documents and **shall** be atomically deleted when the Review Sheet is closed. The atomic operation **shall** transition the Review Sheet to `Closed` state and delete it from persistent storage; if deletion fails, the closure operation **shall** roll back and the Review Sheet **shall** remain in `Open` state. Deleted Review Sheets leave no persistent record and cannot be recovered. No audit events are produced for AI Pre-Review cycles (see §5.2).
- **REQ-RS-STR-002:** A Review Package **shall** be archived immediately upon creation. No modification to a Review Package **shall** be permitted after archival.
- **REQ-RS-STR-003:** Upon archival of the Review Package, the system **shall** record a reference to it in the Artifact metadata (see ALS-RP1-00015-REQ REQ-ART-010a), enabling direct access to the full review history from the Artifact.
- **REQ-RS-STR-004:** The content snapshot included in each Review Package **shall** be stored in MinIO object storage as a first-class document store artifact at the following path structure:

  **Path:** `/{tenant_id}/{artifact_id}/{version}/{review_sequence}/review_package_snapshot.json`

  **Path Components:**
  - `{tenant_id}` — the tenant identifier (UUID)
  - `{artifact_id}` — the artifact identifier (UUID)
  - `{version}` — the artifact version (format as defined in ALS-RP1-00015-REQ)
  - `{review_sequence}` — the review cycle sequence number (non-negative integer starting at 0, matching the Review Sheet `review_sequence`)
  - `review_package_snapshot.json` — fixed filename; JSON format containing the artifact content as it existed at the moment of submission for the given review cycle

  This path uniquely identifies the content snapshot for a specific review cycle. The snapshot object **shall** be written once at Review Package creation time, before any in-place content changes are applied, and **shall** never be overwritten or deleted. Access to Review Package content snapshots **shall** be governed by the same pre-signed URL and access-right validation mechanism that applies to all Artifact content objects (see ALS-RP1-00015-REQ REQ-STR-009 and REQ-STR-010).

---

## 8. Field Properties Specification

This section defines the detailed field structure and data types for Review Sheets, Comments, and Discussion entries. These field properties are the authoritative data contract for Review Sheet format and structure.

**Enum Value Storage:** All enum fields **shall** be stored as string values. Enum values are case-sensitive and must match the defined values exactly. Valid values for each enum field are specified in the field constraints column of the respective field property tables.

**Timestamp Format:** All timestamp fields **shall** be stored as ISO 8601 UTC strings in the format `YYYY-MM-DDTHH:MM:SSZ` (without milliseconds, UTC timezone only). Example: `2026-05-04T14:30:45Z`.

**Character Encoding:** All text string fields **shall** be encoded in UTF-8 and support all Unicode characters, including emojis and multi-language text. No character set restrictions are enforced.

**Required String Validation:** For fields marked as "No" (not nullable), both `null` and empty string `""` are considered invalid. Required string fields **must** contain at least one character. The system **shall** reject any attempt to store a null or empty string in a required string field.

### 8.1 Review Sheet Field Properties

**REQ-RS-001a:** The Review Sheet **shall** have the following field structure and properties:

| Field Name | Data Type | Nullable | Constraints |
|---|---|---|---|
| `review_sheet_id` | UUID | No | System-generated, globally unique identifier. Immutable. Primary key. |
| `reviewer_id` | UUID | No | Identity of the designated Reviewer (human User ID or AI Teammate ID). Immutable. Part of natural key. |
| `artifact_id` | UUID | No | Reference to the Artifact under review. Immutable. Part of natural key. |
| `artifact_version` | String | No | The version of the Artifact being reviewed. Immutable. Part of natural key. Format as defined in ALS-RP1-00015-REQ. |
| `review_sequence` | Integer | No | Non-negative integer starting at 0, incremented for each successive review cycle. Part of natural key. Immutable. |
| `tenant_id` | UUID | No | Reference to the Tenant. Immutable. |
| `disposition_vote` | Enum | No | Reviewer's overall verdict. **Human reviews:** `Approved` \| `Request Re-Review` \| `Rejected`. **AI reviews:** `Approved` (only value allowed). Immutable after submission. |
| `comments` | Array<Comment> | Yes | Zero or more Comments using the unified Comment structure (see §8.2). Ordered by creation time (earliest first). Initialized to `[]` (empty array) at Review Sheet creation, simultaneous with entering `Open` state (per REQ-RS-001). Never null after initialization. |
| `created_at` | String (ISO 8601 UTC) | No | System-generated timestamp indicating when the Review Sheet was created (format: `YYYY-MM-DDTHH:MM:SSZ`). Immutable. |
| `submitted_at` | String (ISO 8601 UTC) | Yes | System-generated timestamp indicating when the Review Sheet was submitted by the Reviewer (format: `YYYY-MM-DDTHH:MM:SSZ`). Null until submission. Immutable after submission. |

**REQ-RS-001a-i — Uniqueness Constraint:** The combination of `artifact_id` + `artifact_version` + `review_sequence` + `reviewer_id` **shall** be unique. This natural key constraint prevents the same Reviewer from creating multiple Review Sheets for the same review cycle. The system **shall** enforce this uniqueness at creation time.

### 8.2 Comment Field Properties

**REQ-RS-001b:** Each Comment **shall** have the following field structure and properties:

| Field Name | Data Type | Nullable | Constraints |
|---|---|---|---|
| `identifier` | String | No | Auto-generated sequential reference assigned at Comment creation time, in order of creation (e.g., first Comment = `C001`, second = `C002`, etc.). Format: `C` followed by three-digit zero-padded number. Once assigned, identifier never changes. Immutable. Non-editable. |
| `description_and_location` | String | No | A single combined field containing both: (1) description of the identified issue/finding, and (2) its location within the Artifact. Location can be expressed as section, heading, line number, specific reference, or other artifact-appropriate locator. Format is a free-form string combining both elements (e.g., "Line 45: Missing validation for email format" or "Section 3.2 - Data Model: Incorrect cardinality"). Maximum 4000 characters. Immutable after submission. |
| `impact` | String | No | Impact or consequence of the issue (e.g., severity, scope of effect, business consequence). Maximum 2000 characters. Immutable after submission. |
| `recommendation` | String | No | Recommended action(s) to resolve or address the issue. Maximum 2000 characters. Immutable after submission. |
| `discussion_thread` | Array<DiscussionEntry> | Yes | Append-only thread of Discussion entries between Reviewer and Owner. Ordered chronologically by timestamp (earliest first). Null until Comment is created; becomes `[]` (empty array) at Comment creation. Never returns to null. Immutable entries once posted. |
| `disposition` | Enum | Yes | The Artifact Owner's recorded response to this Comment. Valid values: `Accepted` \| `Modified` \| `Refused`. Null until Owner records a disposition. Mutable while Review Sheet is in `Open` state. Immutable once Review Sheet transitions to `Closed` state. |

### 8.3 Discussion Entry Field Properties

**REQ-RS-001c:** Each Discussion entry within a Comment's discussion thread **shall** have the following field structure and properties:

| Field Name | Data Type | Nullable | Constraints |
|---|---|---|---|
| `author_identity` | UUID | No | UUID of the Discussion entry author (Reviewer, AI Teammate, or Owner ID). Immutable. |
| `author_type` | Enum | No | Type of author: `Reviewer` \| `AI Teammate` \| `Owner`. Immutable. (An `AI Teammate` author is recorded with type `AI Teammate` to distinguish AI-authored entries from human Reviewers.) |
| `timestamp` | String (ISO 8601 UTC) | No | System-generated timestamp indicating when the Discussion entry was posted (format: `YYYY-MM-DDTHH:MM:SSZ`). Immutable. |
| `message_text` | String | No | The text content of the Discussion entry. Maximum 2000 characters. Plain text or markdown as supported by the platform. Immutable after posting. |

---

## 9. Definitions

| Term | Definition |
|---|---|
| **Review Sheet** | A single unified structured document used for all review contexts (human reviews and AI Review type in AI Pre-Review or AI Post-Review phases). Produced by a Reviewer (human or AI) to record their review findings and recommendations. Lifecycle: `Open` (from creation at cycle start) → `Closed` (when the Owner manually requests closure after all Comment Dispositions are recorded; archived into a Review Package for human reviews and AI Post-Review phases; deleted as a temporary document for AI Pre-Review phases). Records zero or more individual Comments (each with description/location, impact, recommendation, plus integrated discussion thread) and an overall disposition vote. For human reviews: disposition may be `Approved`, `Request Re-Review`, or `Rejected`. For AI Review type: disposition is always `Approved`. Immutable once submitted (core Comment fields and disposition vote). Discussion entries within Comments are append-only and immutable. Never RAG-indexed. Not visible to Consumers. Not an Artifact; does not follow the standard Artifact lifecycle. |
| **AI Review** | A unified review type between an AI Teammate and an Artifact Owner in which the AI Teammate evaluates an Artifact, submits a Review Sheet (with disposition always `Approved`), and revises the Artifact to incorporate Owner-accepted Comments. AI Review type occurs in two phases of the Artifact lifecycle: **AI Pre-Review phase** (early quality improvement cycle before human review assignment) and **AI Post-Review phase** (consistency checking cycle after approval). The AI Teammate and Artifact Owner collaborate through the Comment Disposition process to refine the Artifact based on AI findings and recommendations. Phase-specific triggering, completion gates, and orchestration mechanics are defined in ALS-RP1-00015-REQ. |
| **Comment** | An individual feedback item within a Review Sheet using the unified structure across all Review Sheet types. Comprises five components: (1) unique comment identifier; (2) Description and Location — identifies the issue/finding and its location in the Artifact; (3) Impact — describes the consequence or severity of the issue; (4) Recommendation — describes the suggested action(s) to resolve; (5) Discussion Thread — an integrated append-only thread of messages between the Comment's author (Reviewer/AI) and the Owner, populated after submission. The four core fields (identifier, description, impact, recommendation) become immutable upon submission. Discussion entries are appended immutably as communication proceeds. |
| **Comment Disposition** | The Artifact Owner's final recorded response to an individual Comment: `Accepted` (the Owner agrees with the Comment and intends to apply the original Comment Recommendation as stated in the next artifact regeneration; may be recorded directly or as the outcome of a Comment Discussion), `Modified` (the Owner posts a final Discussion entry explicitly beginning with "Final modification:" that specifies the exact modification to apply; this entry is the authoritative source for artifact modification), or `Refused` (the Comment will not be applied; basis documented in the Comment Discussion). A `Modified` or `Refused` disposition requires a prior Comment Discussion. |
| **Disposition Vote** | The Reviewer's overall verdict on the Artifact expressed in the Review Sheet: `Approved`, `Request Re-Review`, or `Rejected` (human reviews only). AI Review type always records `Approved` as the disposition vote in both AI Pre-Review and AI Post-Review phases, with the Owner deciding next action based on the review findings. An `Approved` vote may be accompanied by Comments conveying non-blocking feedback. A `Request Re-Review` vote shall always include at least one Comment explaining the basis for the re-review request. A `Rejected` vote shall always include at least one Comment explaining why the Reviewer believes the Artifact does not fulfill its stated purpose and cannot be approved even with the incorporation of review Comments; it constitutes a hard block on approval. |
| **Review Package** | An immutable archive bundle created by the system at the conclusion of each review cycle. Contains a snapshot of the Artifact content as it existed when submitted for that review cycle (identified by the natural key `artifact_id`, `artifact_version`, and `review_sequence`), all Review Sheets produced by the designated Reviewers, and all associated Comment Discussions. Archived immediately upon creation. A reference to the Review Package is recorded in the Artifact metadata via the surrogate key `review_package_id` (see ALS-RP1-00015-REQ REQ-ART-010a). |
| **Review Instance** | A single review cycle for a specific Artifact version, uniquely identified by the combination of `artifact_id`, `artifact_version`, and `review_sequence`. Comprises all Review Sheets submitted by all designated Reviewers for that cycle. |
| **Artifact** | A discrete, versioned unit of content within the Alongside platform. See ALS-RP1-00015-REQ for the full Artifact specification. |
| **Owner** | The human actor accountable for processing Review Sheets and managing Comment Dispositions. See ALS-RP1-00016-REQ for the full Owner persona specification. |
| **Reviewer** | A User or Department Lead designated to evaluate an Artifact and submit a Review Sheet. See ALS-RP1-00016-REQ for the full Reviewer persona specification. |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
