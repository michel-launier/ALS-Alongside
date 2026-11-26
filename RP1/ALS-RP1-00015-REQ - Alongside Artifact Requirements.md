# Alongside Artifact Requirements

**Document ID:** ALS-RP1-00015-REQ  
**Version:** 5.26.0  
**Status:** Draft  
**Date:** 2026-04-24  
**Audience:** Engineering, Architecture, Product Leadership

**Latest Update:** v5.26.0 — Clarified Review Package creation and disposition recording sequence (Issue 3.0): Enhanced REQ-TRN-002a to explicitly define three-phase atomic sequence: (1) Review Package creation with complete disposition data capture, archival, and immutability; (2) Artifact state transition based on recorded disposition; (3) Optional content changes applied after immutable record is created. Added REQ-TRN-002a-1 to establish Review Package disposition data as authoritative source of truth for all downstream workflow phases. Updated REQ-TRN-001 table descriptions for Approval/Rejected/Re-review rows to emphasize disposition recording and durability. This ensures disposition record exists and is durable regardless of outcome, supporting RP Owner decisions, audit systems, recovery logic, and all downstream processes.

**Related Documents:**
- ALS-RP1-00001-TERM — Alongside Terminology
- ALS-RP1-00003-FEAT — Alongside Feature Description
- ALS-RP1-00004-SWAD — Alongside Service Architecture
- ALS-RP1-00005-DATA — Alongside Data Model
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements
- ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements
- ALS-RP1-00021-REQ — Alongside Release Package Requirements

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Definitions](#2-definitions)
3. [Artifact Creation Phase](#3-artifact-creation-phase)
   - 3.1 Artifact Identity and Core Metadata
   - 3.2 Artifact Authorship
   - 3.3 Artifact Content and Storage
   - 3.4 Artifact Review Lifecycle
   - 3.5 Artifact Sensitivity Classification and Access Control
   - 3.6 Artifact Dependencies
   - 3.7 Artifact Timestamps
4. [AI Pre-Review Phase](#4-ai-pre-review-phase)
   - 4.1 AI Pre-Review Cycle Overview
   - 4.2 AI Review Sheet and Comment Management
   - 4.3 Owner Decisions and Cycle Progression
5. [Human Review Phase](#5-human-review-phase)
   - 5.1 Review Initiation and Setup
   - 5.2 Concurrent Reviewer Feedback
   - 5.3 Comment Disposition and Artifact Regeneration
   - 5.4 Approval Decision Paths
   - 5.5 Re-Review Decision
   - 5.6 Rejection Decision
   - 5.7 Review Cycle Impasse
   - 5.8 Department Lead Override
   - 5.9 Approval Aggregation Policy
   - 5.10 Sensitivity Classification Rules
   - 5.11 Approval Event Recording
6. [Release Package AI Post-Review Phase](#6-release-package-ai-post-review-phase)
   - 6.1 AI Post-Review Overview and Activation
   - 6.2 Consistency Check Process
   - 6.3 Artifact Owner Resolution
   - 6.4 Release Package Owner Governance
   - 6.5 Automatic Approval Paths
   - 6.6 RP Owner Explicit Approval
7. [Artifact Final Disposition Phase](#7-artifact-final-disposition-phase)
   - 7.1 Approved State and Publication
   - 7.2 Archival and Restoration
   - 7.3 Archived State Management
   - 7.4 RAG Indexing and Visibility
8. [Artifact Metadata and Versioning](#8-artifact-metadata-and-versioning)
   - 8.1 Artifact State Lifecycle
   - 8.2 Version Creation and Management
   - 8.3 Version History and Tracking
   - 8.4 Vector Storage and Indexing
   - 8.5 Object Storage and Data Volumes
9. [Access Control Requirements](#9-access-control-requirements)
10. [Audit and Compliance Requirements](#10-audit-and-compliance-requirements)
11. [Performance Requirements](#11-performance-requirements)

---

## 1. Purpose & Scope

This document specifies the requirements for the **Artifact** entity within the Alongside platform. An Artifact is a discrete, versioned unit of content — document, report, template, analysis, or structured output — produced by an AI Teammate through Workflow execution or by a human user through manual creation.

The requirements herein govern the full lifecycle of an Artifact: its creation and metadata, state transitions, storage and indexing, version history, and the multi-reviewer approval process.

Actor categories and lifecycle persona definitions are specified in **ALS-RP1-00016-REQ — Alongside Product Actor Requirements**. Review Sheet entity and Comment Disposition requirements are specified in **ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements**.

### Requirement Terminology

| Term | Meaning |
|---|---|
| **shall** | Mandatory requirement. Non-compliance constitutes a defect. |
| **should** | Recommended requirement. Deviation requires documented justification. |
| **could** | Optional capability. Desirable but not required for MVP. |

---

## 2. Definitions

| Term | Definition |
|---|---|
| **Artifact** | A discrete, versioned unit of content produced by either a human user (human-authored) or an AI Teammate (AI-authored). The artifact author (who created the content) is distinct from any entity that may have triggered a Workflow to initiate AI-authored artifact creation. |
| **Artifact Template** | A schema defining the structure, required fields, and validation rules for a class of Artifacts. |
| **Artifact Version** | An immutable snapshot of an Artifact's content at a specific point in its lifecycle. |
| **Lifecycle State** | The current stage of an Artifact within the defined state machine: Draft, AI Pre-Review, Human Review, AI Post-Review, Approved, or Archived. |
| **AI Post-Review** | A lifecycle state entered by an Artifact when the approval threshold is met, prior to final transition to `Approved`. An AI Teammate analyzes all other Approved Artifacts in the same Release Package for inconsistencies. The Artifact proceeds to `Approved` automatically when: (a) no inconsistencies are found; (b) all identified inconsistencies have been resolved by the Artifact Owners of the affected prior Artifacts; or (c) all escalated inconsistencies have been resolved through Release Package Owner-directed resolution. If inconsistencies remain unresolvable after the RP Owner has directed resolution efforts, the RP Owner — and only the RP Owner — may explicitly approve the Artifact as a final resolution. The RP Owner is engaged only when the Artifact Owner cannot resolve all findings; the RP Owner shall not be involved if no inconsistencies are found or all are resolved. Complete governance requirements for AI Post-Review are specified in **ALS-RP1-00021-REQ — Release Package Requirements** §7. |
| **Review** | A structured feedback and approval process initiated by the Owner and assigned to one or more Reviewers. |
| **Review Sheet** | A structured document produced by each designated human Reviewer to record Comments and a disposition vote. Not an Artifact; governed by its own `Open → Closed` lifecycle (see ALS-RP1-00017-REQ §1), independent of the standard Artifact lifecycle. Each Review Sheet is archived as a component of the Review Package for its review cycle. See ALS-RP1-00017-REQ for full specification. |
| **Review Package** | An immutable archive bundle created by the system at the conclusion of each review cycle, comprising a snapshot of the Artifact content as it existed when submitted for that cycle, all Review Sheets produced by the designated Reviewers, and all associated Comment Discussions. Uniquely identified globally by the natural key (`artifact_id`, `artifact_version`, `review_sequence`); the surrogate key `review_package_id` (UUID) is used as the primary reference in Artifact metadata (see REQ-ART-010a). Archived immediately upon creation. See ALS-RP1-00017-REQ §7 for full specification. |
| **Review Sequence** | A monotonically increasing integer counter (`review_sequence`) scoped to an Artifact version that tracks every review cycle — AI Pre-Review Cycles and human review cycles — in chronological order. Incremented by `1` on: (a) completion of each AI Pre-Review Cycle iteration while the Artifact is in `AI Pre-Review` state (the first completed cycle advances from `0` to `1`); (b) every `AI Pre-Review → Human Review` transition (human review submission, including initial submission and re-submissions following restoration from `Archived`); and (c) every Request Re-Review cycle — each time a `Request Re-Review` outcome concludes a review cycle and a new review cycle commences on the same Artifact version while the Artifact remains in `Human Review` state. The AI Review Sheet produced by each AI Pre-Review Cycle is associated with the `review_sequence` value current at cycle completion. The Review Package produced at the conclusion of each human review cycle is associated with the `review_sequence` value current at that transition. Never reset on restoration from `Archived`, ensuring (`artifact_id`, `artifact_version`, `review_sequence`) remains globally unique. Reset to `0` only when a new Artifact version is created by an Owner-initiated content modification in `Draft` state. |
| **Release Package Process Blueprint** | A marketplace template defining the complete orchestration and steps required to produce a Release Package. See **ALS-RP1-00021-REQ — Release Package Requirements** §5 for complete specification. |
| **Release Package** | A concrete instantiation of a Release Package Process Blueprint with specified operating parameters (approval policy, artifact sensitivity classifications, etc.). The Release Package is the primary coherency scope for all Artifacts produced within it. Every Artifact **shall** belong to exactly one Release Package (`release_package_id NOT NULL`). See **ALS-RP1-00021-REQ — Release Package Requirements** for complete specification including lifecycle (Draft → In Progress → Complete → Archived), state management, and consistency check governance. |
| **Sensitivity Classification** | A label designating the confidentiality level of an Artifact: Public, Internal, Confidential, or Restricted. |
| **Allowed Users List** | An ordered set of `user_id` values stored on a `Restricted` Artifact (`allowed_users_list`) that explicitly names every actor permitted to access the Artifact in any lifecycle state — from initial creation through post-publication. This is the sole access control mechanism for `Restricted` Artifacts; it governs access for all roles (Owner, Reviewer, Consumer) at every stage of the lifecycle. Defined only for `Restricted` Artifacts; null for all other sensitivity classifications. Initialized at Artifact creation with the Owner's `user_id` as the first entry. The Owner may add or remove entries at any time and in any lifecycle state, including after the Artifact is Approved. Changes take effect immediately. See REQ-ART-031. |
| **RAG Indexing** | The process of embedding and indexing an Artifact's content into the vector store for retrieval-augmented generation queries. |
| **AI Pre-Review Cycle** | A mandatory pre-human-review evaluation cycle in which an AI Teammate evaluates the Artifact content, records zero or more improvement Comments on an AI Review Sheet, and revises the Artifact to incorporate Owner-accepted Comments. The first cycle is initiated from `Draft` state, which triggers the `Draft → AI Pre-Review` transition. All subsequent cycles run within `AI Pre-Review` state. At least one complete cycle must be executed before the Artifact may be submitted for human review (`AI Pre-Review → Human Review`). |
| **AI Review Sheet** | A structured document produced by an AI Teammate during the AI Pre-Review Cycle, containing zero or more quality improvement Comments on the Draft Artifact. Not an Artifact; governed by the same `Open → Closed` lifecycle as human Review Sheets (see ALS-RP1-00017-REQ §1). Distinguished from a human Review Sheet in that it carries no disposition vote and its Comments receive a binary Owner response (Accepted or Rejected). Not included in the human Review Package. See ALS-RP1-00017-REQ §2.5. |
| **HITL** | Human-in-the-Loop. The non-negotiable principle that all AI-proposed actions require explicit human approval before execution. |
| **Initiator** | The human actor who directly creates an Artifact. For AI-authored Artifacts, there is no Initiator persona; the AI Teammate that produced the content is recorded via the `author_id` field with `author_type='ai_teammate'`. See ALS-RP1-00016-REQ §3.1. |
| **Owner** | The human actor accountable for the full lifecycle progression of an Artifact. See ALS-RP1-00016-REQ. |
| **Reviewer** | A User or Department Lead designated to evaluate an Artifact and submit a Review Sheet. See ALS-RP1-00016-REQ. |
| **Department Lead** | A human holding elevated Artifact operation privileges within one or more designated Departments. See ALS-RP1-00016-REQ. |

---

## 3. Artifact Creation Phase

This phase encompasses the creation of new Artifacts, establishment of metadata, assignment of ownership and governance, and configuration of sensitivity classification and access controls. An Artifact may be created either by a human user directly or by an AI Teammate through Workflow execution. Regardless of authorship, the Owner is responsible for shepherding the Artifact through all subsequent lifecycle phases.

### 3.1 Artifact Identity and Core Metadata

- **REQ-ART-001:** Every Artifact **shall** be uniquely identified by a system-generated UUID (`artifact_id`).
- **REQ-ART-002:** Every Artifact **shall** be associated with exactly one Tenant (`tenant_id`).
- **REQ-ART-003:** Every Artifact **shall** be associated with exactly one Department (`department_id`), representing the Department in which it was created.
- **REQ-ART-005:** Every Artifact **shall** record one or more Owner identities (`owner_ids`), representing the human actors accountable for the Artifact's lifecycle. At least one Owner **shall** be present at all times after creation.

**Owner Lifecycle Cross-Reference**: Owner responsibilities and permissions span multiple lifecycle phases and are specified across several sections. The following guide consolidates all owner-related requirements:
- **Ownership Accountability**: REQ-ART-005 (this section) establishes the Owner concept and accountability requirement.
- **Allowed Users List for Restricted Artifacts**: REQ-ART-031 through REQ-ART-031f (§3.5) specifies Owner control of access for Restricted sensitivity classification, including initialization, modification, and audit recording.
- **AI Pre-Review Cycle Decisions**: REQ-POL-003, POL-005, POL-010, POL-011 (§4) govern Owner disposition of AI Review Sheet Comments and decisions to proceed to review or return to Draft.
- **Review Initiation**: REQ-REV-002, REV-003, REV-004 (§5.1) specify Owner assignment of Reviewers and approval policy.
- **Reviewer Management**: REQ-ART-006b, REQ-ART-006c, REQ-TRN-018 (§3.4, §8.1) permit Owner to manage reviewer roster; REQ-TRN-021 requires audit recording.
- **Comment Disposition**: REQ-REV-009a, REV-009b (§5.3) govern Owner assignment of dispositions to Comments and triggering batch Artifact regeneration.
- **Access Control for Owner Operations**: REQ-ACC-004 (§9.2) specifies which Owner operations require Public/Internal sensitivity classification (e.g., Owners of Confidential/Restricted Artifacts must be Department Leads).
- **Owner Reassignment**: REQ-TRN-022, REQ-TRN-025, REQ-ART-031d (§8.1, §3.5) govern reassignment of the Owner persona; reassigned Owners are automatically added to allowed_users_list for Restricted Artifacts.
- **Approval and Overrides**: REQ-REV-009c (§5.3) specifies that only Owners or Department Leads may trigger lifecycle actions during review; REQ-AUD-003 requires audit recording of override actions.

- **REQ-ART-007:** Every Artifact **shall** be associated with exactly one Release Package (`release_package_id NOT NULL`). The Release Package association **shall** be set at creation time and **shall** be immutable thereafter — no actor may change `release_package_id` at any point after creation, regardless of lifecycle state. Artifact creation without a valid `release_package_id` referencing an existing Release Package in `Draft` or `In Progress` state **shall** be rejected.
- **REQ-ART-009:** An Artifact **shall** be associated with exactly one Artifact Template (`artifact_template_id`) that defines its structure and validation rules.

### 3.2 Artifact Authorship

- **REQ-ART-004:** Every Artifact **shall** record the identity and type of the entity that authored it via two fields: `author_id` (UUID) and `author_type` (enum). The `author_type` **shall** be one of: `'human_user'` (for human-authored Artifacts) or `'ai_teammate'` (for AI-authored Artifacts). The `author_id` **shall** be assigned either the `user_id` (UUID, for human authors) or the `ai_teammate_id` (UUID, for AI authors) of the respective entity.

- **REQ-ART-004a:** Exactly one authorship type **shall** apply to every Artifact. An Artifact creation request **shall** be rejected if `author_type` and `author_id` do not correspond to a valid authorship scenario: either `author_type='human_user'` with a valid `user_id`, or `author_type='ai_teammate'` with a valid `ai_teammate_id`.

- **REQ-ART-008:** Content authorship and Workflow triggering are distinct concepts that **shall not** be conflated. **Authorship** refers to the entity that creates/generates the artifact content (recorded in `author_id` and `author_type`). **Workflow triggering** refers to what initiates a Workflow execution (human, schedule, event, etc.). The Workflow trigger entity is not recorded in authorship fields; Workflow trigger information is tracked separately in Release Package execution metadata.

### 3.3 Artifact Content and Storage

- **REQ-ART-011:** Every Artifact **shall** have a title conforming to the format: `<PRODUCT_ID>-<RELEASE_PACKAGE_ID>-<ARTIFACT_ID>-<ARTIFACT_TYPE> - <ARTIFACT_TITLE>` where:
  - `PRODUCT_ID` — The tenant's product identifier (e.g., `ALS`)
  - `RELEASE_PACKAGE_ID` — The Release Package identifier (e.g., `RP1`)
  - `ARTIFACT_ID` — A five-digit zero-padded integer, unique per `ARTIFACT_TYPE` within the Release Package
  - `ARTIFACT_TYPE` — A short type code (e.g., `REQ`, `SDD`, `FEAT`)
  - `ARTIFACT_TITLE` — A human-readable descriptive name
  
  Example: `ALS-RP1-00015-REQ - Alongside Artifact Requirements`

- **REQ-ART-012:** Artifact titles **shall** be unique within a Release Package. Two Artifacts in different Release Packages **may** share the same title. The Artifact version number and `review_sequence` are not components of the uniqueness constraint.
- **REQ-ART-013:** An Artifact's full content **shall** be stored in MinIO object storage. The PostgreSQL metadata record **shall** hold only a reference to the object storage key (`content_object_key`), not the content itself.
- **REQ-ART-014:** An Artifact **should** maintain a short content preview (`content_preview`) of up to 500 characters in PostgreSQL metadata, suitable for display in list and search results without retrieving the full object from storage.

### 3.4 Artifact Review Lifecycle

- **REQ-ART-006:** Every Artifact **shall** maintain a list of designated Reviewer identities (`reviewer_ids`).
- **REQ-ART-006a:** The `reviewer_ids` list **shall** be empty while the Artifact is in `Draft` or `AI Pre-Review` state.
- **REQ-ART-006b:** The Owner **shall** populate the `reviewer_ids` list when the Artifact is submitted for human review (transitioning from `AI Pre-Review` to `Human Review`).
- **REQ-ART-006c:** While the Artifact is in `Human Review` state, the Owner **may** modify the `reviewer_ids` list to respond to Reviewer unavailability or other circumstances. Reviewer reassignment rules are specified in §5.2.

- **REQ-ART-010:** Every Artifact **shall** maintain two fields that track its review history and cycle progression: a reference to the most recently completed Review Package (`review_package_id`) and a review cycle counter (`review_sequence`). These fields enable tracking of all review cycles, detection of re-review requests, and unique identification of published artifacts.

- **REQ-ART-010a:** An Artifact **shall** record a reference to the Review Package (`review_package_id`) produced at the conclusion of its most recently completed review cycle. This field **shall** be null until the Artifact completes its first review cycle. Each subsequent completed review cycle **shall** replace this reference with the Review Package created for that cycle, ensuring the field always points to the latest review history.
- **REQ-ART-010b:** Every Artifact **shall** record a `review_sequence` counter, initialized to `0` at creation.
- **REQ-ART-010b-1:** The `review_sequence` **shall** be incremented by `1` each time an AI Pre-Review Cycle iteration completes while the Artifact is in `AI Pre-Review` state (the first completed cycle advances from `0` to `1`; see REQ-POL-011).
- **REQ-ART-010b-2:** The `review_sequence` **shall** be incremented by `1` on every `AI Pre-Review → Human Review` transition, including initial submission and each re-submission following restoration from `Archived`.
- **REQ-ART-010b-3:** The `review_sequence` **shall** be incremented by `1` each time a `Request Re-Review` outcome concludes a review cycle and a new review cycle commences on the same Artifact version while the Artifact remains in `Human Review` state (see REQ-REV-014).
- **REQ-ART-010b-4:** The `review_sequence` **shall not** be reset when an Artifact is restored from `Archived` to `Draft`; the counter continues from its current value to preserve global uniqueness of the (`artifact_id`, `artifact_version`, `review_sequence`) tuple.
- **REQ-ART-010b-5:** The `review_sequence` **shall** be reset to `0` only when a new Artifact version is created by an Owner-initiated content modification in `Draft` state.
- **REQ-ART-010b-6:** The combination of (`artifact_id`, `artifact_version`, `review_sequence`) uniquely identifies a specific review cycle: for AI Pre-Review Cycles, it identifies the AI Review Sheet; for human review, it identifies the Review Package.

### 3.5 Artifact Sensitivity Classification and Access Control

- **REQ-ART-015:** Every Artifact **shall** carry a sensitivity classification from one of the following values: `Public`, `Internal`, `Confidential`, `Restricted`, with the following access semantics:

  | Classification | Access Scope |
  |---|---|
  | `Public` | All authenticated members of the Tenant, regardless of Department membership. |
  | `Internal` | Members of the originating Department, all its sub-departments (recursively), and all direct ancestor Departments up to the Tenant level. Lateral branches of the hierarchy are excluded. See REQ-ART-018. |
  | `Confidential` | Members of the originating Department and all direct ancestor Departments up to the Tenant level. Sub-departments are excluded. See REQ-ART-019. |
  | `Restricted` | A minimal, explicitly named set of individuals granted access by a Department Lead. |

- **REQ-ART-016:** Sensitivity classification is set at creation time using a priority cascade that stops at the first applicable source.
- **REQ-ART-016a:** If the Initiator or system specifies a sensitivity classification at artifact creation time, that value is used (highest priority).
- **REQ-ART-016b:** If no explicit classification is specified and the Artifact is produced by a Release Package step, the sensitivity classification specified as an operating parameter when the Release Package was instantiated from its blueprint **shall** be applied. This parameter is specified per Release Package instance and per blueprint step; different instantiations may specify different sensitivities (see ALS-RP1-00019-REQ REQ-SENS-005).
- **REQ-ART-016c:** If neither explicit specification nor Release Package parameter applies, the `default_sensitivity_classification` defined on the Artifact Template **shall** be applied (see ALS-RP1-00019-REQ §2.2).
- **REQ-ART-016d:** If none of the above sources yield a classification, `Internal` **shall** apply as the platform default (see ALS-RP1-00019-REQ REQ-SENS-004).
- **REQ-ART-017:** The sensitivity classification **shall** be scoped to the originating Department and **shall** be preserved for the full lifetime of the Artifact, including when it is included in a Release Package.
- **REQ-ART-018:** `Internal` Artifacts are accessible to all members of the artifact's originating Department and recursively to all its sub-departments.
- **REQ-ART-018a:** `Internal` Artifacts are also accessible to all direct ancestor Departments in the hierarchy up to and including the Tenant level.
- **REQ-ART-018b:** `Internal` Artifacts are NOT accessible to Departments that are siblings of an ancestor (sharing a parent but not on the direct path from originating Department to Tenant).

- **REQ-ART-019:** `Confidential` Artifacts are accessible only via a vertical upward path in the Department hierarchy.
- **REQ-ART-019a:** `Confidential` Artifacts are accessible to all members of the Artifact's originating Department.
- **REQ-ART-019b:** `Confidential` Artifacts are accessible to all members of its direct ancestor Departments up to and including the Tenant level.
- **REQ-ART-019c:** `Confidential` Artifacts are NOT accessible to sub-departments of the originating Department or to sub-departments of any ancestor Department outside the direct upward lineage.
- **REQ-ART-020:** `Restricted` Artifacts **shall** be accessible only to actors whose `user_id` is present on the Artifact's `allowed_users_list` at the time of the access request (see REQ-ART-031). The `allowed_users_list` is the sole access control mechanism for `Restricted` Artifacts and covers all lifecycle states and all interaction roles. Every access decision **shall** be evaluated against the current list; there is no separate grant record or reauthorization interval.
- **REQ-ART-021:** Modifying an Artifact's sensitivity classification **shall** only be permitted for a Department Lead of the Department to which the Artifact belongs. Modifications **shall** be recorded in the audit log.
- **REQ-ART-022:** Downgrading an Artifact's sensitivity classification (e.g., from `Confidential` to `Internal`) **shall** require a Department Lead of the Artifact's Department and **shall** be recorded in the audit log with a mandatory justification.
- **REQ-ART-031:** Every `Restricted` Artifact **shall** maintain an `allowed_users_list` — an ordered set of `user_id` values representing every actor permitted to access the Artifact. This is the sole access control mechanism for `Restricted` Artifacts.

- **REQ-ART-031a:** `allowed_users_list` applies exclusively to `Restricted` Artifacts. For all other sensitivity classifications, `allowed_users_list` **shall** be `null` and **shall not** be settable. When an Artifact's sensitivity classification is changed to `Restricted`, the system **shall** initialize `allowed_users_list` with the current Owner's `user_id`. When changed away from `Restricted`, `allowed_users_list` **shall** be cleared to `null`.

- **REQ-ART-031b:** `allowed_users_list` **shall** be initialized at Artifact creation time (when `sensitivity_classification = 'Restricted'`) with the Owner's `user_id` as the first and required entry. Artifact creation requests for `Restricted` Artifacts that do not resolve to a valid Owner **shall** be rejected. The list **shall** never be null or empty while the Artifact carries `Restricted` classification.

- **REQ-ART-031c:** The Owner **may** add or remove individual `user_id` entries at any time and in any lifecycle state (Draft, AI Pre-Review, Human Review, AI Post-Review, Approved, Archived). No other actor **shall** modify `allowed_users_list`. Changes take effect immediately: added actors gain access, removed actors lose access instantaneously.

- **REQ-ART-031d:** The Owner **shall not** remove their own `user_id` from `allowed_users_list` while holding the Owner persona; the system **shall** reject such operations. When the Owner is reassigned, the incoming Owner's `user_id` **shall** be added to `allowed_users_list` before or at reassignment time (automatically if not explicitly added). The outgoing Owner's `user_id` **may** be retained or removed at the new Owner's discretion.

- **REQ-ART-031e:** Before initiating review, the Owner **shall** ensure that every designated Reviewer's `user_id` is present on `allowed_users_list`; the Owner **may** add Reviewers at any time and lifecycle state. The system **shall** validate at review initiation that all designated Reviewers are on the list and **shall** reject the review request with error code `REVIEWER_NOT_IN_ALLOWED_USERS` if any are absent (see REQ-REV-005a).

- **REQ-ART-031f:** Every add or remove operation on `allowed_users_list` **shall** be recorded in the audit log with: `artifact_id`, `owner_id`, `operation` (`user_added` or `user_removed`), `target_user_id`, `lifecycle_state_at_change`, `timestamp`.

### 3.6 Artifact Dependencies

- **REQ-ART-028:** The system **shall** support the declaration of dependencies between Artifacts, with dependency types: `Input`, `Output`, `Reference`, and `Derived`.
- **REQ-ART-029:** Artifact dependencies **should** be resolved and validated at the time of Workflow execution to detect missing or incompatible inputs.
- **REQ-ART-030:** Circular Artifact dependencies **shall** be detected and rejected.

### 3.7 Artifact Timestamps

- **REQ-ART-023:** Every Artifact **shall** record its creation timestamp (`created_date`) and last modification timestamp (`updated_date`).
- **REQ-ART-024:** The `submitted_for_review_date` **shall** record the timestamp at which the most recent human review cycle was initiated for the Artifact. It **shall** be updated on each of the following occasions:
  - **(a) Initial submission** — when the Artifact first transitions from `AI Pre-Review` to `Human Review`.
  - **(b) Re-review following Reviewer request** — when a `Request Re-Review` outcome concludes and a new review cycle commences on the same Artifact version, incrementing `review_sequence` while the Artifact remains in `Human Review` state.
  - **(c) Re-review following Release Package AI Post-Review correction** — when a prior Artifact Owner resolves a Consistency Report finding by restoring and correcting the prior Artifact, and the corrected prior Artifact re-enters `Human Review` state following a new AI Pre-Review Cycle (see ALS-RP1-00021-REQ REQ-RPCK-005).

  The field **shall** be null only when the Artifact has never entered `Human Review` state (i.e., has never been submitted for human review). AI Pre-Review Cycle completions increment `review_sequence` but do **not** update this field. In all other cases — including when the Artifact is in `AI Pre-Review` state, restored from `Archived` to `Draft`, or has completed one or more AI Pre-Review Cycles — `submitted_for_review_date` **shall** retain its last recorded value and will be updated to the new submission timestamp the next time one of the occasions above occurs.
- **REQ-ART-025:** The timestamp at which an Artifact was approved **shall** be recorded (`approved_date`) and **shall** be non-null only when the Artifact is in Approved or Archived state.
- **REQ-ART-026:** The timestamp at which an Artifact was archived **shall** be recorded (`archived_date`) and **shall** be non-null only when the Artifact is in Archived state.
- **REQ-ART-027:** The system **shall** enforce lifecycle timestamp consistency at the database constraint level, rejecting any state-timestamp combination that violates the lifecycle rules.

---

## 4. AI Pre-Review Phase

This phase encompasses the Owner's engagement with an AI Teammate to evaluate and improve the Artifact before submitting it for human review. The AI Pre-Review Cycle is mandatory — at least one complete cycle must be executed in every Artifact's lifecycle before human review may begin. The Owner reviews AI-generated quality improvement suggestions and decides whether to accept them, and may iterate through multiple cycles as needed.

### 4.1 AI Pre-Review Cycle Overview

Before submitting an Artifact for human review, the Owner and AI Teammate engage in one or more AI Pre-Review Cycles. The first cycle is initiated from `Draft` state, which immediately transitions the Artifact to `AI Pre-Review` state. All subsequent cycles run within `AI Pre-Review` state without further state changes.

An **AI Pre-Review Cycle is complete** when: (1) the AI Teammate has submitted an AI Review Sheet; (2) the Owner has recorded an `Accepted` or `Rejected` response on every Comment in that Review Sheet; and (3) if one or more Comments were `Accepted`, the AI Teammate has produced a revised Artifact incorporating all accepted Comments. A Review Sheet with zero Comments satisfies conditions (1) and (2) trivially — the cycle is complete as soon as the Owner acknowledges the empty sheet.

### 4.2 AI Review Sheet and Comment Management

- **REQ-POL-002:** During each AI Pre-Review Cycle iteration, the designated AI Teammate(s) **shall** evaluate the current Draft Artifact content and record zero or more quality improvement Comments on an AI Review Sheet. Each Comment **shall** include a descriptive text body and an optional location reference within the Artifact. The AI Teammate **shall** submit the AI Review Sheet upon completion of its evaluation.
- **REQ-POL-003:** Upon submission of an AI Review Sheet, its Comments **shall** become immutable. For each Comment on the submitted AI Review Sheet, the Owner **shall** record a binary response: `Accepted` or `Rejected`. No Comment Discussion mechanism is required for AI Review Sheet Comments; the Owner's decision is final.
- **REQ-POL-006:** AI Review Sheets **shall not** carry a Reviewer disposition vote (`Approved`, `Request Re-Review`, or `Rejected`). Their sole purpose is to convey quality improvement suggestions. They are not subject to the approval aggregation policy.
- **REQ-POL-007:** AI Review Sheets **shall not** be included in the Review Package created at the conclusion of the human review cycle. They are internal working documents and do not form part of the formal review record.
- **REQ-POL-008:** An AI Teammate **shall not** accept or reject its own AI Review Sheet Comments. The Owner is the sole decision-maker for Comment acceptance in the AI Pre-Review Cycle (see REQ-TRN-015 and ALS-RP1-00016-REQ REQ-ACT-002).
- **REQ-POL-009:** All AI Pre-Review Cycle activity — AI Review Sheet creation, Comment submission, Owner Accept/Reject decisions, and Artifact revision — **shall** be recorded in the audit log (see §10).

### 4.3 Owner Decisions and Cycle Progression

- **REQ-POL-001:** The system **shall** block the `AI Pre-Review → Human Review` transition until at least one AI Pre-Review Cycle has been completed during the current `AI Pre-Review` instance. No upper limit on the number of AI Pre-Review Cycles per Artifact is imposed.
- **REQ-POL-004:** If one or more AI Review Sheet Comments are `Accepted` by the Owner, the AI Teammate **shall** produce a revised version of the Draft Artifact incorporating all Accepted Comments. The revised version becomes the new current Draft Artifact.
- **REQ-POL-005:** After processing all AI Review Sheet Comments for a given cycle, the Owner **shall** decide one of three paths: (a) **Initiate another cycle** — the Artifact remains in `AI Pre-Review` state and a new AI Pre-Review Cycle begins immediately; (b) **Return to Draft** — the system transitions the Artifact from `AI Pre-Review` to `Draft` state, permitting direct content edits; the Owner must re-initiate the Pre-Review Cycle from `Draft` to re-enter `AI Pre-Review`; or (c) **Submit for human review** — available only after at least one complete cycle has been executed; the Owner assigns Reviewers and the system transitions the Artifact from `AI Pre-Review` to `Human Review`. The system **shall** present these options explicitly after every cycle completion.
- **REQ-POL-010:** For `Restricted` Artifacts, the system **shall** additionally validate at the `AI Pre-Review → Human Review` transition that every designated Reviewer is present on the `allowed_users_list` (see REQ-ART-031(e) and REQ-REV-005a). Because the `allowed_users_list` is initialized with the Owner's `user_id` at Artifact creation and may never be empty (REQ-ART-031(b)), this gate is solely a reviewer-presence check — not an emptiness check. This gate is evaluated in addition to the completed-cycle gate in REQ-POL-001; both conditions **shall** be satisfied before the transition is permitted. If any designated Reviewer is absent from the list, the system **shall** return `HTTP 422 Unprocessable Entity` with error code `REVIEWER_NOT_IN_ALLOWED_USERS`, identifying each absent Reviewer. Because the `allowed_users_list` is modifiable at any time without a state transition, the Owner may add absent Reviewers to the list and immediately re-attempt the transition. See REQ-ART-031 and ALS-RP1-00016-REQ REQ-PERS-009a.
- **REQ-POL-011:** Upon completion of each AI Pre-Review Cycle iteration, the system **shall** increment `review_sequence` by `1` and associate the just-completed AI Review Sheet with the resulting `review_sequence` value. This increment **shall** occur atomically with the recording of the Owner's final Comment disposition for that cycle (i.e., at the moment the cycle is considered complete per the definition in §4.1). The `review_sequence` value serves as the durable identifier for the AI Review Sheet within the Artifact version's history. AI Pre-Review Cycle increments to `review_sequence` **shall** be recorded in the audit log capturing: `artifact_id`, `artifact_version`, `review_sequence_previous`, `review_sequence_new`, `ai_teammate_id`, `ai_review_sheet_id`, `timestamp`.

---

## 5. Human Review Phase

This phase encompasses the Owner's assignment of human Reviewers, collection of their structured feedback via Review Sheets, management of Comments and dispositions, and determination of approval or re-review decisions. The human review cycle is a multi-reviewer, concurrent feedback process that may span one or more cycles if re-review is requested.

### 5.1 Review Initiation and Setup

Review Sheet behavior — including Comment structure, disposition vote, immutability rules, and Comment Disposition management — is specified in **ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements**. The requirements in this section govern the orchestration of the review process at the Artifact level.

- **REQ-REV-001:** Each time an Artifact enters `Human Review` state, the system **shall** create a distinct review instance (identified by a unique `review_id`) that groups together the Artifact version under review, the designated Reviewers, the approval policy, and all resulting Review Sheets for that cycle. This allows the system to track and distinguish multiple successive review cycles on the same Artifact.
- **REQ-REV-002:** The Review **shall** be initiated by the Owner, who assigns the designated Reviewers and configures the approval policy.
- **REQ-REV-003:** The Review **shall** record the Initiator identity, the Owner identity, and the list of designated Reviewer identities and actor categories.
- **REQ-REV-004:** Designated Reviewers **shall** be specified at the time of review initiation. For the initial review cycle of an Artifact, the Owner assigns the Reviewer list. For re-review cycles initiated by a `Request Re-Review` outcome, the system **shall** automatically assign as designated Reviewers only the Reviewers who submitted a `Request Re-Review` disposition in the preceding cycle. In both cases, the Owner **may** add, remove, or replace designated Reviewers at any time while the Artifact remains in `Human Review` state, as specified in §5.2.
- **REQ-REV-005:** At least one designated Reviewer **shall** be required to initiate a review. A review with zero Reviewers **shall** be rejected.
- **REQ-REV-005a:** For `Restricted` Artifacts, the system **shall** additionally validate at review initiation that every designated Reviewer is present in the Artifact's `allowed_users_list` (see REQ-ART-031). If any designated Reviewer is absent from the list, the review initiation request **shall** be rejected with `HTTP 422 Unprocessable Entity`, error code `REVIEWER_NOT_IN_ALLOWED_USERS`, identifying each ineligible Reviewer by identity. Because the `allowed_users_list` is modifiable at any time and in any lifecycle state, the Owner **shall** add the absent actor(s) to the list — no state transition is required — or remove them from the designated Reviewer set before re-attempting the review initiation request.
- **REQ-REV-006:** AI Teammates **shall not** be designated as Reviewers.

### 5.2 Reviewer Reassignment

- **REQ-TRN-018:** The Owner **shall** be permitted to add, remove, or replace designated Reviewers at any time while the Artifact is in `Human Review` state. A Department Lead of the Artifact's Department **shall** also be permitted to add, remove, or replace designated Reviewers while the Artifact is in `Human Review` state. Both actors may act to respond to Reviewer unavailability or to remove a Reviewer acting in bad faith. All Reviewer reassignment actions are subject to the audit requirements of REQ-TRN-021.
- **REQ-TRN-019:** Any feedback already submitted by a removed Reviewer **shall** be retained in the audit log but **shall** be excluded from the active vote tally and feedback aggregation from the moment of removal.
- **REQ-TRN-020:** Adding a new Reviewer while a review is in progress **shall** reset the approval threshold evaluation to include the new Reviewer's pending vote. The new Reviewer **shall** be notified immediately upon assignment.
- **REQ-TRN-021:** All Reviewer reassignment actions **shall** be recorded in the audit log, capturing: the acting Owner's identity, the identity of the added or removed Reviewer, the reason for reassignment, and the timestamp.

### 5.3 Concurrent Feedback via Review Sheet

- **REQ-REV-007:** The system **shall** collect Review Sheet submissions from all designated Reviewers concurrently (in parallel), not sequentially.
- **REQ-REV-008:** Each designated Reviewer **shall** independently complete and submit their Review Sheet, recording zero or more Comments and a mandatory disposition vote.
- **REQ-REV-008a:** The disposition vote **shall** be one of three values: `Approved`, `Request Re-Review`, or `Rejected`.
- **REQ-REV-008b:** `Approved` disposition means the Reviewer accepts the Artifact. Non-blocking feedback **may** be included as Comments; the Owner remains responsible for dispositing every Comment before publication.
- **REQ-REV-008c:** `Request Re-Review` disposition means the Reviewer requires the Artifact to be revised and re-reviewed. At least one Comment explaining the basis is mandatory.
- **REQ-REV-008d:** `Rejected` disposition means the Reviewer believes the Artifact does not fulfill its stated purpose and should not be approved, even if all review Comments were incorporated. At least one Comment explaining the basis is mandatory.

### 5.4 Comment Disposition and Artifact Regeneration

- **REQ-REV-009:** An Artifact in `Human Review` state **shall** be immutable with respect to direct content edits throughout the review cycle. Only metadata operations (Comment Disposition recording) and a final batch Artifact regeneration are permitted.

**REQ-REV-009a — Comment Disposition Recording:**
- **REQ-REV-009a:** The Owner **may** assign a disposition (`Accepted`, `Modified`, or `Refused`) to each Comment on a submitted Review Sheet without waiting for all Reviewers to submit.
- **REQ-REV-009a-1:** Comment Disposition recording is a metadata operation only; it does not immediately generate a new Artifact document.
- **REQ-REV-009a-2:** An `Accepted` or `Modified` disposition schedules that Comment for the next batch Artifact document regeneration.
- **REQ-REV-009a-3:** The Artifact document remains unchanged at the moment of recording a Comment Disposition.

**REQ-REV-009b — Artifact Document Regeneration:**
- **REQ-REV-009b:** Artifact document regeneration is a single batch operation triggered by the Owner after all designated Reviewers have submitted their Review Sheets and all Comments have been assigned a final disposition.
- **REQ-REV-009b-1:** The regeneration generates a new Artifact document incorporating every `Accepted` and `Modified` disposition in one pass. Comments with a `Refused` disposition **shall not** be incorporated.
- **REQ-REV-009b-2:** The newly-generated Artifact document maintains the same `artifact_version` and the same (or incremented per REQ-VER-002) `review_sequence`, creating a unique (`artifact_id`, `artifact_version`, `review_sequence`) identifier within the Release Package.
- **REQ-REV-009b-3:** This is the only permitted content modification event during a review cycle.

- **REQ-REV-009c:** Only the Owner or a Department Lead of the Artifact's Department **may** take lifecycle action during review (proceed to AI Post-Review, initiate re-review, archive, or override).

- **REQ-REV-010:** Review Sheet content **should** be structured (JSONB format) so that Comments can be directly consumed by an AI Teammate to assist the Owner in incorporating accepted changes after a review cycle concludes.
- **REQ-REV-013:** The system **should** enable parallel Comment Disposition recording by notifying the Owner as each Reviewer submits their Review Sheet, allowing early disposition assignment without waiting for all Reviewers.
- **REQ-REV-013a:** The Owner is not required to wait for all designated Reviewers to submit before recording Comment Dispositions; disposition recording for each Review Sheet's Comments **may** proceed in parallel with ongoing Reviewer submissions.
- **REQ-REV-013b:** The system **should** notify the Owner when the final outstanding Review Sheet has been submitted, marking the point at which all dispositions may be finalized and the batch regeneration triggered.
- **REQ-REV-013c:** Artifact regeneration is triggered once, after all designated Reviewers have submitted their Review Sheets and all Comments across all Review Sheets have been assigned a final disposition.

### 5.5 Approval Decision Paths

- **REQ-REV-012:** The Artifact **shall** enter `AI Post-Review` when the approval score meets the configured threshold (REQ-REV-020) and no `Request Re-Review` disposition is present among the submitted Review Sheets.
- **REQ-REV-012a:** This approval condition applies to both Unanimous-policy (all Reviewers submitted `Approved`) and Majority-policy (majority submitted `Approved` or `Approved`/`Rejected` mix reaching threshold).
- **REQ-REV-012b:** The system **shall** automatically initiate the AI Post-Review gate once approval conditions are met (see ALS-RP1-00021-REQ §7).

**Path 1: Approval without content changes**
- **REQ-REV-012-Path1:** If no content changes are required, the Owner **shall** confirm publication of the Artifact as-is.
- **REQ-REV-012-Path1a:** The version under review and all Review Sheets **shall** be packaged into a Review Package and archived.
- **REQ-REV-012-Path1b:** The Artifact then enters `AI Post-Review` and is published to `Approved` once the check completes with no findings or all findings have a recorded resolution.

**Path 2: Approval with content changes**
- **REQ-REV-012-Path2:** If one or more Comments carry an `Accepted` or `Modified` disposition, the Owner **shall** trigger batch Artifact document regeneration after all Review Sheets have been submitted and all Comments dispositioned.
- **REQ-REV-012-Path2a:** A Review Package **shall** be created and archived first, capturing a snapshot of the Artifact content as submitted for review and the current `review_sequence`.
- **REQ-REV-012-Path2b:** The AI Teammate **shall** then regenerate the Artifact document in a single pass, incorporating all `Accepted` and `Modified` Comment Dispositions. Comments with `Refused` disposition **shall not** be incorporated.
- **REQ-REV-012-Path2c:** The newly-generated Artifact document maintains the same `artifact_version` and `review_sequence`, creating a unique (`artifact_id`, `artifact_version`, `review_sequence`) published artifact identifier. No new Artifact version record is created.
- **REQ-REV-012-Path2d:** The Artifact then enters `AI Post-Review` and is published to `Approved` once the check completes with no findings or all findings have a recorded resolution.

### 5.6 Re-Review Decision

- **REQ-REV-014:** The review cycle **shall** be restarted on the same Artifact version when the approval threshold is met and at least one Reviewer submitted a `Request Re-Review` disposition.

**Trigger Conditions:**
- **REQ-REV-014a:** Under the Unanimous aggregation policy: all designated Reviewers submitted a disposition of `Approved` or `Request Re-Review`, with at least one `Request Re-Review`.
- **REQ-REV-014b:** Under the Majority aggregation policy: more than 50% of designated Reviewers submitted a disposition of `Approved` or `Request Re-Review`, with at least one `Request Re-Review`.

**Re-Review Process:**
- **REQ-REV-014c:** A Review Package **shall** be created and archived first, capturing a snapshot of the Artifact content as submitted for review and the current `review_sequence`.
- **REQ-REV-014d:** The Owner **shall** trigger batch Artifact document regeneration, incorporating all `Accepted` and `Modified` Comment Dispositions recorded across all Review Sheets. Comments with `Refused` disposition **shall not** be incorporated.
- **REQ-REV-014e:** The `review_sequence` **shall** be incremented by `1`.
- **REQ-REV-014f:** A new Artifact document is generated at the new (`artifact_id`, `artifact_version`, `review_sequence`) location, creating a distinct unique published artifact identifier within the Release Package. No new Artifact version record is created.

**New Review Cycle Setup:**
- **REQ-REV-014g:** The Artifact **shall** enter a fresh review cycle with the same Artifact version and incremented `review_sequence`.
- **REQ-REV-014h:** The same Owner **shall** continue as responsible for the re-review cycle.
- **REQ-REV-014i:** Only the Reviewers who submitted a `Request Re-Review` disposition **shall** be designated Reviewers for the new cycle.

### 5.7 Rejection Decision

- **REQ-REV-015:** An Artifact **shall** be rejected when the rejection threshold is met, as defined in this requirement.

**Rejection Threshold Conditions:**
- **REQ-REV-015a:** Under the Unanimous aggregation policy: all designated Reviewers submitted a `Rejected` disposition.
- **REQ-REV-015b:** Under the Majority aggregation policy: more than 50% of designated Reviewers submitted a `Rejected` disposition.

**Automatic Rejection Actions:**
- **REQ-REV-015c:** Upon rejection, the version under review and all Review Sheets **shall** be packaged into a Review Package and archived.
- **REQ-REV-015d:** The system **shall** automatically transition the Artifact to `Archived` state. No separate manual archival action is required from the Owner.
- **REQ-REV-015e:** The Artifact's content is already preserved in the archived Review Package and remains permanently accessible for audit and history.

**Rejection Constraints:**
- **REQ-REV-015f:** Publication of this Artifact version is not permitted after rejection.
- **REQ-REV-015g:** Re-review of this Artifact version is not permitted after rejection.
- **REQ-REV-015h:** A Department Lead of the Artifact's Department **may** override this rejection outcome using the standard override mechanism (see §5.9).

### 5.8 Review Cycle Impasse

- **REQ-REV-016:** A review cycle impasse occurs when, after applying the priority-ordered evaluation defined in REQ-REV-020a, neither the rejection threshold nor the approval threshold is satisfied (e.g., under the Majority policy, a vote tally where more than 50% did not submit `Rejected` and the approval score does not exceed 50% of designated Reviewers). An impasse may arise regardless of whether `Request Re-Review` dispositions are present — `Request Re-Review` votes contribute to the approval score but do not independently constitute an outcome when the approval threshold is not met. When an impasse is detected, the system **shall** notify the Owner and flag the review cycle as blocked.
- **REQ-REV-016a:** The Owner **shall** first attempt to resolve the impasse by initiating a discussion with the Reviewers whose dispositions are contributing to the deadlock, with the objective of reaching a disposition change that satisfies one of the three decision thresholds.
- **REQ-REV-016b:** If the Owner is unable to resolve the impasse through discussion, the Owner **shall** escalate to a Department Lead of the Artifact's Department. The Department Lead **shall** make a binding decision on the outcome of the review cycle using the override mechanism defined in §5.9.

### 5.9 Department Lead Override — Human Review Cycle

- **REQ-REV-017:** A Department Lead of the Artifact's Department **shall** have the authority to override the review outcome while the Artifact is in `Human Review` state, bypassing both the standard Reviewer disposition threshold and the Comment Disposition gate. This authority applies exclusively to the human review cycle and does **not** extend to the `AI Post-Review` state. Department Lead overrides of the review cycle are restricted to approval or rejection decisions; they do not create AI Post-Review Override Records. The AI Post-Review gate is reserved exclusively for the Release Package Owner (see ALS-RP1-00021-REQ REQ-RPCK-010).
- **REQ-REV-018:** All Department Lead overrides of the human review cycle **shall** require a mandatory written justification and **shall** be flagged as overrides in the audit log with elevated priority.
- **REQ-REV-019:** Override authority during the human review cycle **shall** be restricted to Department Leads designated for the Artifact's Department or any direct ancestor Department in the hierarchy. A Department Lead from a Department outside their designated scope **shall not** override a review.
- **REQ-TRN-006:** A Department Lead of the Artifact's Department **shall** have the authority to override the human review cycle outcome at any point while the Artifact is in `Human Review` state, regardless of the current Reviewer vote tally. This authority is limited to the human review cycle (REQ-REV-017); Department Lead overrides do **not** apply to the `AI Post-Review` state. The `AI Post-Review` gate is reserved exclusively for the Release Package Owner (see ALS-RP1-00021-REQ REQ-RPCK-010).
- **REQ-TRN-007:** All Department Lead override actions during the human review cycle **shall** require a mandatory written justification and **shall** generate an elevated-priority audit event.
- **REQ-TRN-008:** Department Lead overrides during the human review cycle **shall** be enforced with Department scope validation — a Department Lead **shall not** override review decisions on Artifacts belonging to Departments outside their designated scope.
- **REQ-TRN-009:** A Department Lead of the Artifact's Department **shall** have the authority to reassign or add an Owner of an Artifact while the Artifact is in `Human Review` state. Owner reassignment is considered a restricted override operation and is subject to the scope, justification, and audit requirements of this section. Detailed Owner reassignment rules are specified in §5.10.

### 5.10 Owner Reassignment During Review

- **REQ-TRN-022:** A Department Lead of the Artifact's Department **shall** be permitted to reassign or add an Owner of an Artifact only while the Artifact is in `Human Review` state. This allows the Department Lead to respond to Owner unavailability or to replace an Owner acting in bad faith during an active review cycle.
- **REQ-TRN-023:** The incoming Owner **shall** inherit all pending responsibilities of the outgoing Owner, including any in-progress review decisions.
- **REQ-TRN-024:** Reassigning the Owner **shall not** alter the Artifact's lifecycle state, content, or version history.
- **REQ-TRN-025:** All Owner reassignment actions **shall** be recorded in the audit log, capturing: the acting Department Lead's identity, the outgoing Owner's identity, the incoming Owner's identity, the reason for reassignment, and the timestamp.

### 5.11 Approval Aggregation Policy

**Overview:** The Approval Aggregation Policy determines how individual Reviewer disposition votes (`Approved`, `Rejected`, or `Request Re-Review`) are aggregated to reach an overall review cycle outcome: approval (transition to AI Post-Review), rejection (transition to Archived), re-review (remain in Human Review with new cycle), or impasse (review blocked, awaiting Owner or Department Lead decision). The aggregation is based on an **approval score** (count of Reviewers voting `Approved` or `Request Re-Review`) compared against configurable approval/rejection thresholds. The aggregation algorithm applies three priority-ordered checks, evaluated in strict sequence: (1) **Rejection check (highest priority):** If the rejection threshold is met, the Artifact is immediately rejected regardless of other votes; (2) **Approval check:** If rejection threshold is not met and approval score meets threshold, the outcome is determined by presence of `Request Re-Review` votes (approval without re-review, or re-review with additional cycle); (3) **Impasse:** If neither threshold is met, the review cycle is blocked and Owner intervention (or Department Lead escalation) is required.

The system supports two configurable approval policies (**Unanimous** and **Majority**). The policy is set per Release Package instance at the time the Release Package is instantiated from a Process Blueprint. If no policy is explicitly configured at instantiation time, the default policy of **Unanimous** applies to that Release Package. Each Release Package instance may carry a different approval policy; the policy configured for a Release Package applies to all Artifacts produced within that instance. Section 5.11 documents sensitivity-classification-specific approval rules.

**Related Documents:** Comment Disposition process (how individual Comments are processed by Owner) is documented in **ALS-RP1-00017-REQ § 3 (Comment Disposition)**. See that document for the distinction between Comment Disposition (`Accepted`, `Modified`, or `Refused` on individual Comments) and Reviewer Disposition (`Approved`, `Request Re-Review`, or `Rejected` on the overall Artifact).

**Detailed Requirements:**

- **REQ-REV-019a:** The **approval score** for a review cycle **shall** be defined as the count of designated Reviewers who submitted a disposition of `Approved` (with or without Comments) or `Request Re-Review`. The approval score **shall** be compared against the approval threshold (REQ-REV-020) to determine the artifact disposition path.
- **REQ-REV-020:** The system **shall** support two approval aggregation policies, configurable per Release Package instance at the time of Release Package instantiation from a Process Blueprint:
  - **Unanimous:** The approval score must equal the total number of designated Reviewers (i.e., all Reviewers contributed to the approval score).
  - **Majority:** The approval score must exceed 50% of the total number of designated Reviewers.

  The selected policy applies to all Artifacts produced within that Release Package instance.
- **REQ-REV-020a:** When all designated Reviewers have submitted their Review Sheets, the system **shall** evaluate the review cycle outcome using the following priority-ordered checks, applied in sequence and stopping at the first satisfied condition:
  1. **Rejection check (first):** If the rejection threshold is met — all Reviewers submitted `Rejected` under the Unanimous policy, or more than 50% of designated Reviewers submitted `Rejected` under the Majority policy — the rejection path (§5.7) applies immediately. The presence of any `Request Re-Review` dispositions does not prevent rejection; the rejection threshold takes precedence over all other checks.
  2. **Approval check (second):** If the rejection threshold is not met and the approval score meets the configured threshold (REQ-REV-020), the sub-outcome is determined by the presence of `Request Re-Review` dispositions: if no `Request Re-Review` disposition is present, the approval path (§5.5) applies; if at least one `Request Re-Review` disposition is present, the re-review path (§5.6) applies. `Request Re-Review` dispositions contribute to the approval score and can cause the approval threshold to be met, but they do not constitute a standalone disposition outcome — they only determine which sub-path applies once the approval threshold is confirmed.
  3. **Impasse (neither threshold met):** If neither the rejection threshold nor the approval threshold is satisfied, the review cycle is blocked (§5.8). An impasse may occur regardless of whether `Request Re-Review` dispositions are present.
- **REQ-REV-021:** The default approval policy **shall** be `Unanimous` at Release Package instantiation. If the actor instantiating a Release Package does not explicitly configure an approval policy, the system **shall** apply the `Unanimous` policy to that Release Package instance.
- **REQ-REV-022:** When the approval score meets the configured threshold and no `Request Re-Review` disposition is present, the system **shall** notify the Owner that the approval threshold has been reached and that Comment Disposition management may begin. The notification **shall** indicate whether the outcome was unanimous (all Reviewers submitted `Approved`) or a majority approval (approval threshold met with one or more `Rejected` dissenting votes).
- **REQ-REV-023:** When the approval score meets the threshold and at least one Reviewer submitted `Request Re-Review`, the system **shall** notify the Owner. The Owner's decision for this outcome is governed by REQ-REV-014.
- **REQ-REV-024:** When the rejection threshold is reached (all Reviewers submitted `Rejected` under the Unanimous policy, or more than 50% submitted `Rejected` under the Majority policy), the system **shall** notify the Owner immediately. The Owner's decision for this outcome is governed by REQ-REV-015.

### 5.12 Approval Rules by Sensitivity Classification

- **REQ-REV-025:** Artifacts with `Public` or `Internal` classification **shall** require the Owner to be a User or Department Lead of the Artifact's Department.
- **REQ-REV-027:** Owner eligibility requirements for `Confidential` Artifacts are governed by **ALS-RP1-00016-REQ REQ-PERS-008** (authoritative source). The system **shall** validate that the assigned Owner meets the eligibility requirements specified there at review initiation time (see REQ-REV-029).
- **REQ-REV-028:** Owner eligibility requirements for `Restricted` Artifacts are governed by **ALS-RP1-00016-REQ REQ-PERS-009** (authoritative source). The system **shall** validate that the assigned Owner meets the eligibility requirements specified there at review initiation time (see REQ-REV-029). The Owner **shall** resolve all Comments before the Artifact may enter `AI Post-Review` (standard Comment Disposition gate; no second approver is required).
- **REQ-REV-029:** The system **shall** validate that the Owner and designated Reviewers hold the required actor category and Department scope for the Artifact's sensitivity classification at review initiation time. Actors who do not meet the eligibility requirements **shall** be rejected from their assigned role for that Artifact.

### 5.13 Approval Event Recording

- **REQ-REV-030:** Every approval, rejection, or override action — by a Reviewer (via Review Sheet disposition), Owner, or Department Lead — **shall** be recorded as an immutable Approval Event, capturing: actor identity, actor category, persona role, whether the action was a standard action or a Department Lead override, Artifact version at time of the action, decision, justification, and timestamp.
- **REQ-REV-031:** Approval justification **should** be required for rejection decisions and **could** be optional for approval decisions. Justification **shall** be mandatory for all Department Lead override decisions and for all `Refused` Comment Dispositions.
- **REQ-REV-032:** Artifacts whose Review Sheets contain no Comments (disposition votes only) **should** not trigger AI Teammate content regeneration, to avoid unnecessary LLM cost.

---

## 6. Release Package AI Post-Review Phase

This phase begins after the approval threshold has been met in human review. An AI Teammate analyzes the newly-approved Artifact for inconsistencies with all previously-approved Artifacts in the same Release Package. If no inconsistencies are found, the Artifact automatically transitions to `Approved`. If inconsistencies are found, Artifact Owners of affected prior Artifacts are engaged to resolve them. If findings cannot be resolved, the Release Package Owner makes final governance decisions.

### 6.1 AI Post-Review Overview and Activation

The `AI Post-Review` state is entered by an Artifact when the approval threshold has been met. The Artifact is immutable. An AI Teammate analyzes all other Approved Artifacts in the same Release Package for inconsistencies. The Artifact proceeds to `Approved` automatically when no findings are identified, when all findings have been resolved by Artifact Owners of affected prior Artifacts, or when all escalated findings are resolved through Release Package Owner-directed resolution. If unresolvable inconsistencies remain after the RP Owner has made a good-faith effort to direct resolution, the RP Owner may explicitly approve the Artifact as a last resort.

### 6.2 Consistency Check Process

This subsection refers to ALS-RP1-00021-REQ for complete AI Post-Review governance including consistency check execution, finding identification, Artifact Owner engagement, and Release Package Owner override mechanisms.

See ALS-RP1-00021-REQ §7 for complete specification including:
- Consistency Report generation and finding identification
- Artifact Owner resolution status recording
- Release Package Owner direction mechanisms
- AI Post-Review Override Records
- Automatic approval paths

### 6.3 Artifact Owner Resolution

This subsection refers to ALS-RP1-00021-REQ REQ-RPCK-007 for requirements governing when an Artifact Owner records `owner_resolution_status` on a consistency finding.

### 6.4 Release Package Owner Governance

This subsection refers to ALS-RP1-00021-REQ §4 for requirements governing the Release Package Owner role and authority during AI Post-Review.

### 6.5 Automatic Approval Paths

- An Artifact in `AI Post-Review` **shall** proceed to `Approved` automatically when: (a) no inconsistencies are found; (b) all identified inconsistencies have been resolved by the Artifact Owners of the affected prior Artifacts; or (c) all escalated inconsistencies have been resolved through Release Package Owner-directed resolution (see ALS-RP1-00021-REQ §7).

### 6.6 RP Owner Explicit Approval

- The Release Package Owner **may** explicitly approve an Artifact with mandatory written justification when one or more findings remain unresolvable after directed resolution efforts (see ALS-RP1-00021-REQ REQ-RPCK-010). This approval creates a AI Post-Review Override Record documenting the decision and rationale.

---

## 7. Artifact Final Disposition Phase

This phase encompasses the publication of approved Artifacts, their visibility to Consumers, RAG indexing for search/retrieval, and the archival of retired Artifacts. Once an Artifact transitions to `Approved`, it becomes available for publication and Consumer access. Artifacts may eventually be archived at the end of their useful lifecycle.

### 7.1 Approved State and Publication

- An Artifact transitions to `Approved` state upon successful conclusion of the AI Post-Review phase, with no remaining unresolved findings or with Release Package Owner explicit approval of remaining findings.
- The Artifact becomes eligible for RAG indexing, making it searchable and accessible to Consumers.
- All prior Review Packages and version history are retained and accessible for audit and historical reference.

### 7.2 RAG Indexing and Visibility

- **REQ-TRN-010:** Only Artifacts in the `Approved` state **shall** be eligible for RAG indexing, making them accessible to Consumers via search and RAG queries.
- **REQ-TRN-011:** Artifacts in `Draft`, `AI Pre-Review`, `Human Review`, or `AI Post-Review` state **shall** never be indexed in the vector store and **shall** never be retrievable by Consumers via RAG queries.
- **REQ-TRN-013:** RAG index updates triggered by Owner approval **should** complete within 30 seconds for Artifacts up to 50 pages in length (P95).
- **REQ-TRN-014:** Sensitivity classification **shall** be re-evaluated at RAG query time and **shall** never be cached to prevent stale access control decisions.

### 7.3 Archival and Restoration

- **REQ-TRN-002b:** When an Artifact is restored from `Archived` to `Draft` state by a Department Lead, the lifecycle timestamps and counters shall be reset according to the following rules.

**Timestamps — Reset to Null:**
- **REQ-TRN-002b-Timestamps-Null:** `approved_date` and `archived_date` **shall** be set to null upon restoration.
- **REQ-TRN-002b-Updated:** `updated_date` **shall** be set to the restoration timestamp.

**Timestamps — Preserved (NOT reset):**
- **REQ-TRN-002b-SubmittedDate:** `submitted_for_review_date` **shall** retain its last recorded value; it is not reset on restoration.
- **REQ-TRN-002b-SubmittedDate-Future:** `submitted_for_review_date` will be updated to the new submission timestamp when the Artifact is next submitted for human review (see REQ-ART-024).

**Counters and History — Preserved:**
- **REQ-TRN-002b-Sequence:** The `review_sequence` **shall NOT** be reset; it retains its current value so that any subsequent review cycle receives a new, unique sequence number.
- **REQ-TRN-002b-VersionHistory:** The Artifact's version history **shall** be preserved in full.

**AI Pre-Review Cycle Requirement:**
- **REQ-TRN-002b-PreReview:** The Owner **shall** initiate at least one AI Pre-Review Cycle from `Draft` (transitioning to `AI Pre-Review`) and complete it before the Artifact may be resubmitted for human review.

**Review Packages and History:**
- **REQ-TRN-002b-Archives:** All prior Review Packages remain archived and accessible as part of the Artifact's complete history.

- A Department Lead of the Artifact's Department **may** archive an `Approved` Artifact or an `Human Review` Artifact in exceptional circumstances.
- A Department Lead of the Artifact's Department **may** restore an `Archived` Artifact to `Draft` state for revision with all lifecycle timestamps reset.

### 7.4 Archived State Management

- **REQ-TRN-012:** Artifacts transitioning to `Archived` **shall** be removed from the RAG index and **shall** not be discoverable or retrievable via RAG queries. Archived Artifacts **may** however be accessed directly by actors who hold the required privileges, when reached through an explicit artifact history link (e.g., a Review Package reference in an Artifact's metadata, or a version history entry). Such direct access is subject to the actor's sensitivity classification permissions and Department scope; it is never surfaced through RAG search.
- Archived Artifacts remain fully queryable for audit, compliance, and history purposes.
- The complete audit trail and all Review Packages associated with an Archived Artifact are permanently retained.

---

## 8. Artifact Metadata and Versioning

This section consolidates requirements for artifact state machine definitions, version management, storage architecture, and lifecycle timestamps that span multiple phases.

### 8.1 Artifact State Lifecycle

#### 8.1.1 Lifecycle States

An Artifact **shall** exist in exactly one of the following states at any point in time:

| State | Description | Phase |
|---|---|---|
| **Draft** | Artifact is being created or revised by the Owner. AI Pre-Review Cycles are executed in this state. Not visible to Consumers. Not RAG-indexed. | Creation / Pre-Review |
| **AI Pre-Review** | The Owner has initiated the first AI Pre-Review Cycle. All AI Pre-Review Cycles execute within this state. The AI Teammate evaluates the Artifact, the Owner reviews Comments, and further cycles may be run without leaving this state. Direct content edits by the Owner require transitioning back to `Draft`. Human reviewer assignment and review submission are only permitted once at least one complete cycle has been executed. Not visible to Consumers. Not RAG-indexed. | Pre-Review |
| **Human Review** | The Artifact version is under active human review. The Artifact may remain in this state across successive review cycles (each identified by an incremented `review_sequence`) when one or more Reviewers request a re-review: the prior cycle concludes (Review Package archived, `review_sequence` +1) and a new cycle commences without a state change. Content is immutable while Reviewer submissions are in progress; the Owner may apply Comment Dispositions in-place only after the cycle's Review Package has been archived. Each cycle concludes with a transition to `AI Post-Review` (approval), `Archived` (rejection or DL archive), or a new `Human Review` cycle (re-review). Not visible to Consumers. Not RAG-indexed. | Human Review |
| **AI Post-Review** | The approval threshold has been met. The Artifact is immutable. An AI Teammate analyzes all other Approved Artifacts in the same Release Package for inconsistencies. The Artifact proceeds to `Approved` automatically when no findings are identified, when all findings have been resolved by Artifact Owners of affected prior Artifacts, or when all escalated findings are resolved through Release Package Owner-directed resolution. If unresolvable inconsistencies remain after the RP Owner has made a good-faith effort to direct resolution, the RP Owner may explicitly approve the Artifact as a last resort. Not visible to Consumers. Not RAG-indexed. | AI Post-Review |
| **Approved** | Artifact has been approved by the Owner following successful review and AI Post-Review. Eligible for RAG indexing and visible to Consumers. | Final Disposition |
| **Archived** | Artifact has been retired from active use. Excluded from RAG indexing. Not accessible to Consumers. | Final Disposition |

#### 8.1.2 Permitted Transitions

- **REQ-TRN-001:** The system **shall** enforce the following permitted state transitions and **shall** reject all others:

| From | Trigger | Artifact New State | Review Sequence |
|---|---|---|---|
| Draft | Owner initiates the first AI Pre-Review Cycle — system transitions the Artifact to `AI Pre-Review` state; all subsequent Pre-Review Cycles run within this state | AI Pre-Review | Unchanged |
| AI Pre-Review | AI Pre-Review Cycle iteration completes (no state change) — AI Teammate has submitted the AI Review Sheet and Owner has dispositioned all Comments; `review_sequence` incremented; AI Review Sheet associated with the new `review_sequence` value | AI Pre-Review | +1 on every completed cycle |
| AI Pre-Review | Owner requires direct content edits before continuing — Artifact returns to `Draft`; Owner must re-initiate the Pre-Review Cycle from `Draft` to re-enter `AI Pre-Review` | Draft | Unchanged |
| AI Pre-Review | At least one AI Pre-Review Cycle has been completed; Owner assigns designated Reviewers and submits Artifact for human review | Human Review | +1 on every submission (continues incrementing from the current value accumulated across all prior AI Pre-Review Cycles and any previous human review submissions) |
| Human Review | **Approval threshold met — no changes:** Approval score meets threshold (REQ-REV-020) and no `Request Re-Review` disposition is present; no content changes required; all Reviewer dispositions recorded; Review Package created, populated with complete disposition data including all Comments and decisions, and archived before state transition; Artifact enters `AI Post-Review` with disposition data available for RP Owner decisions (see REQ-TRN-002a). | AI Post-Review | Unchanged |
| Human Review | **Approval threshold met — with changes:** Approval score meets threshold (REQ-REV-020) and no `Request Re-Review` disposition is present; all Reviewer and Comment Dispositions recorded; Review Package created, populated with pre-change content snapshot and complete disposition data, and archived before regeneration; Owner triggers batch Artifact regeneration incorporating `Accepted` and `Modified` dispositions; Artifact enters `AI Post-Review` with disposition data available for RP Owner decisions (see REQ-TRN-002a). | AI Post-Review | Unchanged |
| Human Review | **Request Re-Review:** Re-review threshold met; all Comments dispositioned by Owner; Review Package created and archived capturing the pre-change content and current `review_sequence`; Owner triggers single batch Artifact regeneration incorporating all `Accepted` and `Modified` dispositions; `review_sequence` incremented; Artifact enters a fresh review cycle with the same Owner and only the `Request Re-Review` Reviewers | Human Review | +1 |
| Human Review | **Rejected:** Rejection threshold met (REQ-REV-020a); all Reviewer dispositions and Comment Dispositions recorded; Review Package created, populated with complete disposition data, and archived before Artifact state transition; Artifact automatically transitioned to `Archived` by the system; no re-review permitted on this Artifact version. Disposition data is durable and available for audit, recovery, and downstream workflow phases (see REQ-TRN-002a). | Archived | — |
| Human Review | Department Lead overrides review outcome (approval or rejection) during human review cycle | AI Post-Review | Unchanged |
| Human Review | Department Lead archives Artifact in exceptional circumstances | Archived | — |
| AI Post-Review | **No findings:** AI Teammate finds no inconsistencies among prior Approved Artifacts in the Release Package; Artifact transitions to `Approved` automatically; RP Owner is not notified and takes no action | Approved | Unchanged |
| AI Post-Review | **All findings resolved by Artifact Owners:** All `consistency_report_finding` records have `owner_resolution_status = 'Resolved'`; Artifact transitions to `Approved` automatically; RP Owner is not notified and takes no action | Approved | Unchanged |
| AI Post-Review | **All escalated findings resolved after RP Owner direction:** One or more findings were escalated to the RP Owner (`owner_resolution_status = 'Cannot Resolve'`); the RP Owner directed resolution and all findings are now `Resolved`; Artifact transitions to `Approved` automatically; no explicit RP Owner approval action required | Approved | Unchanged |
| AI Post-Review | **RP Owner approval after unresolvable findings:** After making a documented, good-faith effort to direct resolution, the RP Owner determines that one or more findings cannot be eliminated; the RP Owner explicitly approves the Artifact with mandatory written justification for each remaining unresolved finding | Approved | Unchanged |
| Approved | Department Lead archives the Artifact | Archived | — |
| Archived | Department Lead restores Artifact for revision; all lifecycle timestamps reset (see REQ-TRN-002b) | Draft | Unchanged — preserved to maintain uniqueness of (`artifact_version`, `review_sequence`) |

> **Table column note:** "Artifact New State" is the lifecycle state of the Artifact after the transition. "Review Sequence" shows the effect on the `review_sequence` counter: "Unchanged" means the same review cycle continues; "+1" means a new review cycle is initiated on the same Artifact version with the counter incremented; "Reset to `0`" means the counter is cleared and will be set to `1` when the Artifact version is next submitted for review. Review cycle transitions that include changes (Approved-with-changes and Request Re-Review) trigger a single batch Artifact document regeneration after all Comments are dispositioned, generating a new Artifact document with a unique (`artifact_id`, `artifact_version`, `review_sequence`) identifier, and do **not** create a new Artifact version record.
>
> **Department Lead Authority Boundary:** Department Lead override authority is strictly limited to the `Human Review` state (human review cycle). Department Leads **shall not** perform any approval action while an Artifact is in `AI Post-Review` state. The `AI Post-Review` gate is reserved exclusively for the Release Package Owner, who may approve an Artifact when one or more findings remain unresolvable after directed resolution efforts (see ALS-RP1-00021-REQ REQ-RPCK-010). This boundary ensures Release Package coherence decisions remain with the owner accountable for the package as a whole.

- **REQ-TRN-002:** No Artifact **shall** skip lifecycle states. The standard forward progression is Draft → AI Pre-Review → Human Review → AI Post-Review → Approved → Archived.
- **REQ-TRN-002-Docs:** The Artifact content as submitted for each review cycle is captured immutably in the corresponding Review Package. When content changes are applied during review cycles via Artifact document regeneration, a new Artifact document is generated on the same `artifact_version` and does not produce a new Artifact version record.
#### 8.1.2 Approval Outcome Paths

The review cycle conclusion is determined by three conditions: (a) whether the approval score meets the threshold; (b) whether any Reviewer requested re-review; and (c) whether the rejection threshold is met. These conditions drive one of four mutually exclusive outcomes: Approval without changes, Approval with changes, Re-review required, or Rejection. Each outcome has distinct state progression rules and content handling requirements, specified below.

- **REQ-TRN-002-Outcomes:** Exactly four review cycle outcomes are defined, each with distinct state progression and content handling rules (see REQ-TRN-002-Path-A, B, C, D).

**Outcome A: Approval without changes** (Condition: approval ≥ threshold AND no Request Re-Review)
- **REQ-TRN-002-Path-A:** When approval score meets threshold and no `Request Re-Review` disposition is present, no Artifact content changes are applied. A Review Package is created capturing the current content snapshot and `review_sequence`. The Artifact transitions `Human Review → AI Post-Review → Approved` (once consistency check completes with no findings or all findings resolved).

**Outcome B: Approval with changes** (Condition: approval ≥ threshold AND no Request Re-Review AND ≥1 comment with Accepted/Modified disposition)
- **REQ-TRN-002-Path-B:** When approval score meets threshold, no `Request Re-Review` disposition is present, and one or more Comments carry `Accepted` or `Modified` disposition: (1) A Review Package is created BEFORE regeneration, capturing a snapshot of the content as submitted for review and current `review_sequence`. (2) Owner triggers batch Artifact document regeneration after all Comments are dispositioned. (3) A new Artifact document is generated maintaining the same `artifact_version` and incremented `review_sequence` (per step 2 of REQ-TRN-002a-3), creating a unique (`artifact_id`, `artifact_version`, `review_sequence`) published artifact identifier with no new Artifact version record. (4) Artifact transitions `Human Review → AI Post-Review → Approved`.

**Outcome C: Re-review required** (Condition: approval ≥ threshold AND ≥1 Request Re-Review disposition)
- **REQ-TRN-002-Path-C:** When re-review threshold is met (at least one Reviewer submitted `Request Re-Review`) and approval score meets threshold: (1) A Review Package is created capturing the pre-change content snapshot and current `review_sequence`. (2) Owner triggers batch Artifact document regeneration incorporating all `Accepted` and `Modified` Comment Dispositions. (3) The `review_sequence` is incremented by 1. (4) A new Artifact document is generated at the incremented `review_sequence`, creating a distinct unique (`artifact_id`, `artifact_version`, `review_sequence`) published artifact identifier. (5) Artifact remains in `Human Review` state and enters a fresh review cycle with the same Owner and only the `Request Re-Review` Reviewers; no new Artifact version record is created.

**Outcome D: Rejection** (Condition: rejection threshold ≥ threshold per REQ-REV-020a)
- **REQ-TRN-002-Path-D:** When rejection threshold is met: (1) The reviewed version is packaged into a Review Package and archived. (2) Artifact is automatically transitioned to `Archived` state by the system as part of the rejection conclusion without requiring separate Owner action. (3) No re-review is permitted on this Artifact version.

**Archive Restoration**
- **REQ-TRN-002-Restore:** A Department Lead may restore an Archived Artifact to `Draft` state for revision, with all lifecycle timestamps reset (see REQ-TRN-002b).
- **REQ-TRN-002a:** At the conclusion of every review cycle, regardless of review outcome, the system **shall** execute the following three-step sequence atomically, in order, with Review Package creation preceding all other operations.

**Step 1: Review Package Creation & Archival**
- **REQ-TRN-002a-1:** Create a Review Package containing:
  - A snapshot of the Artifact content as submitted for that review cycle (identified by `artifact_version` and `review_sequence`)
  - All Review Sheets produced by designated Reviewers, including each Reviewer's disposition vote (`Approved`, `Request Re-Review`, or `Rejected`)
  - All Comment Discussions and Owner Comment Dispositions recorded for that cycle
  - The aggregate review disposition data: approval score, outcome threshold met (rejection, approval, or re-review), and decision path determined by REQ-REV-020a

- **REQ-TRN-002a-1a:** The Review Package **shall** be archived immediately upon creation, becoming immutable and permanent.
- **REQ-TRN-002a-1b:** This archived Review Package serves as the durable source of truth for all review cycle disposition data and is available for downstream workflow phases (Release Package Owner decisions, AI Post-Review, audit systems, workflow recovery, error handling).

**Step 2: Artifact State Transition**
- **REQ-TRN-002a-2:** After Review Package is archived, record the Artifact's state transition based on disposition data captured in the Review Package.
- **REQ-TRN-002a-2-Reject:** If rejection threshold is met: Artifact transitions `Human Review → Archived`. Disposition data determines this outcome and drives the state machine.
- **REQ-TRN-002a-2-Approve:** If approval threshold is met with no Request Re-Review: Artifact transitions `Human Review → AI Post-Review`. Disposition data is available to AI Post-Review phase.
- **REQ-TRN-002a-2-ReReview:** If approval threshold is met with Request Re-Review present: Artifact remains `Human Review` with `review_sequence` incremented. Disposition data drives setup of new review cycle with re-review Reviewers.

**Step 3: Content Changes (if applicable)**
- **REQ-TRN-002a-3:** Only AFTER Review Package is archived AND state transition is recorded, apply any content changes.
- **REQ-TRN-002a-3-Approved:** For "Approval with changes" path: Generate new Artifact document via batch regeneration incorporating all `Accepted` and `Modified` Comment Dispositions. Document maintains same `artifact_version` and `review_sequence`.
- **REQ-TRN-002a-3-ReReview:** For "Re-review" path: Generate new Artifact document via batch regeneration incorporating all `Accepted` and `Modified` Comment Dispositions at the incremented `review_sequence` before new review cycle begins.
- **REQ-TRN-002a-3-None:** For "Rejection" or "Approval without changes" paths: No content changes are applied.

**Critical Invariant**
- **REQ-TRN-002a-Invariant:** Review Package MUST be created and archived before any state transition or content changes occur. This ensures the immutable disposition record exists and is durable for all downstream workflow phases, regardless of outcome.

**Special Case: Rejected Outcome**
- **REQ-TRN-002a-Special:** When outcome is `Rejected` (rejection threshold met per REQ-REV-020a), system shall automatically transition Artifact to `Archived` state as part of rejection conclusion. No separate Owner action is required.
- **REQ-TRN-002a-Special-Index:** The rejected Artifact shall never have been RAG-indexed and shall not be indexed upon archival.
- **REQ-TRN-002a-Special-Records:** Complete rejection disposition and all supporting Review Sheet data are fully captured in the archived Review Package. No additional written justification is required from Owner for the automatic archival transition itself.
- **REQ-TRN-002a-1:** The Reviewer disposition votes and Comment Dispositions recorded in the Review Package **shall** be the source of truth for all downstream workflow decisions. These decisions include, but are not limited to: (a) Release Package Owner decisions during AI Post-Review (ALS-RP1-00021-REQ REQ-RPCK-007, REQ-RPCK-010); (b) Artifact history and version tracking queries; (c) audit and compliance reporting; and (d) error recovery and retry logic. No state transition or workflow decision **shall** be based on in-memory Reviewer vote tallies or transient disposition data; all decisions **shall** reference the durable disposition data recorded in the archived Review Package. When any system component requires access to review disposition data for any downstream phase or decision, that component **shall** retrieve the data from the archived Review Package in object storage, not from transient review state.
- **REQ-TRN-003:** All state transitions **shall** be gated by actor category, persona, and Department scope verification prior to execution.
- **REQ-TRN-004:** Every state transition **shall** be recorded as an immutable lifecycle event, capturing: previous state, new state, triggering actor identity, actor category, persona role, whether the transition was a standard action or a Department Lead override, timestamp, and an optional reason.
- **REQ-TRN-005:** State transitions **shall** be idempotent — submitting the same transition request for an Artifact already in the target state **shall** return success without creating duplicate lifecycle events.

#### 8.1.3 Human-in-the-Loop Enforcement

- **REQ-TRN-015:** No Artifact **shall** transition to the `Approved` state as the result of an approval decision by any actor other than a human Owner or Department Lead. AI-initiated or identity-less approvals are prohibited. System-automated `AI Post-Review → Approved` transitions (ALS-RP1-00021-REQ REQ-RPCK-006, REQ-RPCK-008) are permitted because they are state machine progressions triggered by the completion of all required human conditions, not new approval decisions.
- **REQ-TRN-016:** The prohibition on non-human approval **shall** be enforced at the database layer by verifying that the actor category of the approving actor is `User` or `Department Lead` before committing any approval state transition. This check covers all approval paths: Owner approval, Department Lead override, and RP Owner approval. An approval attempt by any actor whose category is `AI_Teammate`, or any request that carries no identified human actor, **shall** cause the transaction to be rolled back in full and an elevated-priority audit event to be generated capturing: `artifact_id`, `actor_id`, `actor_category`, `attempted_operation`, `denial_reason`, `timestamp`.
- **REQ-TRN-017:** The Workflow engine **shall** verify that the actor invoking any approval action is a human actor (category `User` or `Department Lead`) before executing the state transition. If the invoking actor does not meet this requirement, the Workflow step **shall** fail immediately, the state transition **shall** not be attempted, and the failure **shall** be recorded in the audit log. No Workflow step definition or Blueprint Step configuration **shall** carry any mechanism that causes an approval state transition to occur without an identified human actor.

### 8.2 Version Creation and Management

#### 8.2.1 Version Creation and Tracking

- **REQ-STR-001:** All Artifact **metadata** (identity, ownership, lifecycle state, sensitivity classification, timestamps, references, and all other structured attributes) **shall** be stored in PostgreSQL 16 as the system of record. Artifact content is not stored in PostgreSQL; only the object storage key reference is held there.
- **REQ-STR-002:** Artifact metadata **shall** be partitioned by `tenant_id` using list partitioning to enforce tenant isolation at the storage level.
- **REQ-STR-003:** All Artifact metadata queries **shall** include a `tenant_id` predicate enforced by row-level security policies. Cross-tenant data access **shall** be impossible at the database layer.

### 8.3 Version History and Tracking

This subsection specifies the complete, immutable version history that every Artifact maintains, including version creation semantics, version tracking identifiers, and retrieval mechanisms.

#### 8.3.1 Version Creation

- **REQ-VER-001:** The system **shall** maintain a complete, immutable history for every Artifact, recording two categories of events in chronological order: (a) **Version events** — each time the Owner creates a new Artifact Version by modifying content in `Draft` state; and (b) **Review Sequence events** — each time the `review_sequence` is incremented on the same Artifact version (covering the initial submission to human review and each subsequent re-review cycle).
- **REQ-VER-002:** A new Artifact Version **shall** be created when the Owner modifies Artifact content while the Artifact is in `Draft` state. Content modifications applied when incorporating review Comments during a review cycle (Approved-with-changes and Request Re-Review paths) do **not** create a new Artifact Version; instead, a new Artifact document is generated with the same `artifact_version` and the same (or incremented, as specified in §8.2) `review_sequence`. The Artifact document submitted for each review cycle is preserved immutably in the corresponding Review Package for that (`artifact_version`, `review_sequence`) cycle, ensuring a permanent record of every reviewed state. The published Artifact document is uniquely identified within the Release Package by its (`artifact_id`, `artifact_version`, `review_sequence`) tuple at the moment of approval.
- **REQ-VER-003:** Each Artifact Version **shall** store a complete snapshot of the Artifact's content at the time the version was created. Diffs alone are insufficient.
- **REQ-VER-004:** Each Artifact Version **shall** record: version number, content snapshot, creation timestamp, the identity, actor category, and persona role of the actor who created it, and an optional human-readable change summary.
- **REQ-VER-005:** Version numbers **shall** be monotonically increasing integers, starting at 1. Gaps in version numbers are not permitted.
- **REQ-VER-006:** Artifact Version records **shall** be immutable once created — version number, creation timestamp, and actor attribution **shall not** change after creation. When review Comments are incorporated during a review cycle (Approved-with-changes and Request Re-Review paths), a new Artifact document is generated with the same `artifact_version` and (`artifact_id`, `artifact_version`, `review_sequence`) unique identifier as specified in REQ-VER-002. The Artifact document as submitted for each review cycle is preserved immutably in the corresponding Review Package, ensuring a permanent record of every reviewed state. The newly-generated Artifact document becomes the current published document for that version.
- **REQ-VER-007:** Textual Artifacts (as defined in ALS-RP1-00001-TERM — any Artifact whose content is intended to be read and understood by humans, including plain text, markup, word processor, rich text, and presentation formats) **shall** include an embedded version history table within the Artifact content itself. The version history table **shall** record Version events, AI Pre-Review Cycle events, and Human Review events in chronological order, with each row containing the following fields:

  | Field | Version event | AI Pre-Review Cycle event | Human Review event |
  |---|---|---|---|
  | `artifact_version` | New version number | Current version number (unchanged) | Current version number (unchanged) |
  | `review_sequence` | `0` (reset on new version) | New `review_sequence` value (post-cycle increment) | New `review_sequence` value (post-submission increment) |
  | `event_type` | `Version Created` | `AI Pre-Review Cycle` | `Initial Review` or `Re-Review` |
  | `event_date` | Version creation timestamp | Cycle completion timestamp | Review submission timestamp |
  | `actor` | Owner who created the version | AI Teammate (cycle) + Owner (dispositions) | Owner who submitted for review |
  | `summary` | One-line description of content changes | One-line description of AI-suggested changes and Owner decisions | One-line description of the review cycle context (e.g., reason for re-review) |
- **REQ-VER-008:** The embedded version history table **shall** be automatically updated by the system upon each of the following events: (a) **Version event** — when the Owner creates a new Artifact Version in `Draft` state; (b) **AI Pre-Review Cycle event** — when an AI Pre-Review Cycle iteration completes and `review_sequence` is incremented (see REQ-POL-011); (c) **Human Review event** — when the `review_sequence` is incremented on an `AI Pre-Review → Human Review` transition. For Version events, the Owner **may** provide a change summary. If not provided, the system **shall** automatically generate a one-line change summary by comparing the new version content against the previous version. For AI Pre-Review Cycle events and Human Review events, the system **shall** automatically populate the event type and actor fields. The Owner **may** provide a one-line summary of the cycle or review context.
- **REQ-VER-009:** The embedded version history table **shall** be positioned at a standard location within the Artifact (e.g., at the end of the document), as defined by the Artifact Template. Its presence and position **shall** be enforced at version creation time.

#### 8.3.2 Current Version Tracking

- **REQ-VER-010:** The system **shall** maintain an explicit indicator of the current published version (`is_current`) on the Artifact Version record to enable efficient retrieval without scanning the full version history. The `is_current` flag **shall** be updated exclusively when the Artifact transitions from `AI Post-Review` to `Approved` (publication): at that moment, `is_current` **shall** be set to `true` on the newly published version record and `false` on all prior version records. Creating a new Artifact Version in `Draft` state does **not** alter the `is_current` flag — the previously published version remains marked as current while the new version progresses through `Draft`, `Human Review`, and `AI Post-Review`. Artifact document regeneration during review cycles (Approved-with-changes and Request Re-Review paths) does not create new Artifact Version records and does not alter the `is_current` flag. For the first version of an Artifact that has never been published, `is_current` **shall** be set to `true` on the sole existing version record at creation time and remains `true` until superseded by publication of a subsequent version.
- **REQ-VER-011:** Exactly one version **shall** be marked as current at any point in time for a given Artifact. This **shall** be enforced by a partial unique index.

#### 8.3.3 Version Access and Retrieval

- **REQ-VER-012:** The system **shall** support retrieval of any specific historical version of an Artifact by version number.
- **REQ-VER-013:** The system **should** support side-by-side comparison of any two versions of the same Artifact, highlighting additions, removals, and modifications.
- **REQ-VER-014:** Version history **shall** be accessible to the Initiator, Owner, and Department Leads of the Artifact's Department. Reviewers **shall** have read-only access to the version submitted for their review. Consumers **shall not** access version history.
- **REQ-VER-015:** The system **shall** support retrieval of all Artifacts assigned to a given Release Package (`release_package_id`). The result **shall** include only the current active version of each Artifact and **shall** be filtered to the Artifacts for which the requesting actor has access rights.
- **REQ-VER-016:** When retrieving Artifacts by Release Package, the system **shall** return Artifacts in any lifecycle state that have the matching `release_package_id`. The response **shall** indicate the lifecycle state of each Artifact so that consumers can distinguish Approved Artifacts from those still in Draft or Human Review.
- **REQ-VER-017:** The system **shall** support retrieval of the complete, approved contents of a Release Package — defined as all Artifacts assigned to the Release Package that are in `Approved` state. This query **shall** be available to any actor with Consumer-level access or above on each included Artifact.
- **REQ-VER-018:** A Release Package retrieval query **shall** be scoped to the requesting actor's access rights. Artifacts within the Release Package that the actor does not have access to (due to sensitivity classification or explicit grant restrictions) **shall** be silently excluded from the result set; the actor **shall not** receive an indication that excluded Artifacts exist.

### 8.4 Vector Storage

- **REQ-STR-004:** Approved Artifact content **shall** be embedded and stored in the pgvector extension within the `alongside` PostgreSQL database for RAG retrieval by Consumers.
- **REQ-STR-005:** Vector embeddings **shall** be partitioned by `tenant_id` to prevent cross-tenant RAG retrieval.
- **REQ-STR-006:** The embedding dimension **should** be configured to match the primary LLM's output embedding dimension (1536 for Claude Embeddings; configurable).

### 8.5 Object Storage

- **REQ-STR-007:** All Artifact **content** — including all versions of an Artifact's body, binary attachments, and document exports — **shall** be stored in MinIO object storage. PostgreSQL holds only the corresponding object storage key (`content_object_key`) as a reference.
- **REQ-STR-008:** Object storage keys **shall** follow the path structures below to enforce tenant and artifact isolation and prevent content collision across review cycles. Each Artifact document is uniquely identified within the Release Package by its (`artifact_id`, `artifact_version`, `review_sequence`) tuple (see REQ-VER-002):
  - **Published Artifact document:** `/{tenant_id}/{artifact_id}/{version}/{review_sequence}/{filename}` — stores the current published Artifact document for a specific (`artifact_version`, `review_sequence`) combination. When an Artifact is approved, this path identifies the unique published artifact within the Release Package. This object is generated when an Artifact progresses through review cycles; when review Comments are incorporated (Approved-with-changes and Request Re-Review paths), a new Artifact document is generated at this location with the corresponding `review_sequence`. This object **shall** be written once at the time the Artifact enters or passes through review/regeneration with a final `review_sequence` value and **shall** never be overwritten.
  - **Review Package content snapshot:** `/{tenant_id}/{artifact_id}/{version}/{review_sequence}/snapshot_{timestamp}/{filename}` — stores the immutable snapshot of the Artifact content as it existed at the moment of submission for a specific review cycle. The snapshot is captured at the moment a Review Package is created (before any comment-incorporation regeneration occurs). This object **shall** be written once at Review Package creation time and **shall** never be overwritten. By including both `review_sequence` and `timestamp` in the path, successive snapshots on the same Artifact version occupy distinct, non-colliding locations.
  - **AI Post-Review Override Record:** `/{tenant_id}/{artifact_id}/consistency_override/{override_timestamp}/{filename}` — stores the immutable record produced when a AI Post-Review gate is bypassed, either by a Department Lead override (see ALS-RP1-00019-REQ REQ-DL-008) or by an RP Owner explicit approval with unresolvable findings remaining (see ALS-RP1-00021-REQ REQ-RPCK-010). Written once at override time and **shall** never be overwritten or deleted. Access is governed by the same pre-signed URL and access-right validation mechanism that applies to all Artifact content objects (see REQ-STR-009 and REQ-STR-010).
- **REQ-STR-009:** Object storage objects **shall** be accessible only through the application layer using pre-signed, time-limited URLs issued to authenticated and authorized actors. Direct public URL access **shall** be prohibited.
- **REQ-STR-010:** The application layer **shall** validate the requesting actor's access rights against the Artifact metadata in PostgreSQL before issuing a pre-signed URL for any content retrieval.

### 8.6 Indexing

- **REQ-STR-011:** The following database indexes **shall** be maintained on the Artifact metadata table to meet query performance targets:
  - `(department_id)` — Department-scoped queries
  - `(lifecycle_state)` — State-filtered queries
  - `(created_date)` — Time-range queries
  - `(tenant_id, lifecycle_state)` — Compound tenant + state queries
  - `(artifact_template_id)` — Template-grouped queries
  - `(owner_user_id)` — Owner workload and accountability queries
  - `(author_id)` — Author (human or AI) activity queries
  - `(release_package_id)` — Release Package membership queries

### 8.7 Data Volume Targets

| Phase | Artifact Count | PostgreSQL Metadata | MinIO Object Storage |
|---|---|---|---|
| MVP (5 tenants, 500 users) | 2,000 – 5,000 | ~0.5 GB | ~2.7 GB |
| Year 1 (5,000 tenants, 25,000 users) | 500,000 – 2,000,000 | 2 – 4 GB | 13 – 16 GB |
| Year 3 (500,000+ users) | Millions | 10 – 20 GB | 130 – 180 GB |

- **REQ-STR-012:** The storage architecture **shall** support Year 1 data volumes without schema changes.
- **REQ-STR-013:** An archival strategy **should** be defined and implemented before Year 1 scale is reached, transitioning object storage content for Archived Artifacts to a cold storage tier while retaining metadata in PostgreSQL to preserve queryability and audit trail integrity.

---

## 9. Access Control Requirements

Artifact access control is governed by two complementary mechanisms: (1) **Sensitivity Classification** — defines Department-scoped and role-based access by classification level (Public, Internal, Confidential, Restricted), specified in §3.5; and (2) **RBAC and Operational Permissions** — defines actor-category and operation-specific permissions, specified below.

### 9.1 Sensitivity Classification Access Control

The access control rules for each sensitivity classification level are comprehensively specified in §3.5 (Artifact Sensitivity Classification and Access Control). These rules govern all actor access to Artifacts at every lifecycle state. Implementers **shall** refer to REQ-ART-015 through REQ-ART-032 for the complete specification of sensitivity classification semantics, Department hierarchy rules, and the Allowed Users List mechanism for Restricted Artifacts.

### 9.2 Role-Based Access Control and Operational Permissions

- **REQ-ACC-001:** Artifact access **shall** be governed by actor category, persona assignment, and Department scope verification, in accordance with the sensitivity classification rules specified in §3.5.
- **REQ-ACC-002:** Restricted-access operations — including sensitivity classification changes, archival, restoration, and approval overrides — **shall** only be permitted for Department Leads designated for the Artifact's Department or sub-department. These operations are further constrained by the rules in §3.5 (e.g., sensitivity classification changes require Department Lead of the owning Department per REQ-ART-021).
- **REQ-ACC-003:** RBAC privilege assignment (granting or revoking actor roles and Department Lead designations) **shall** be restricted exclusively to Administrators.

- **REQ-ACC-004:** The following operational permissions **shall** apply per actor category, independent of and in addition to the sensitivity classification rules in §3.5:

| Operation | AI Teammate | User | Department Lead | Administrator |
|---|---|---|---|---|
| Trigger Workflow (as Initiator) | — | Yes | Yes | — |
| Evaluate Draft Artifact and submit AI Review Sheet (AI Pre-Review Cycle) | Yes (as designated AI Teammate) | — | — | — |
| Revise Draft Artifact incorporating Accepted AI Comments | Yes (as designated AI Teammate) | — | — | — |
| Review and Accept/Reject AI Pre-Review Cycle Comments (Owner) | — | If Owner (Public/Internal only) | Yes (same dept) | — |
| Initiate AI Pre-Review Cycle from Draft (Owner — triggers Draft → AI Pre-Review transition) | — | If Owner (Public/Internal only) | Yes (same dept) | — |
| Initiate another AI Pre-Review Cycle or return to Draft (Owner decision in AI Pre-Review state) | — | If Owner (Public/Internal only) | Yes (same dept) | — |
| Submit Artifact for human review from AI Pre-Review state (Owner assigns Reviewers; gate: at least one cycle completed) | — | Yes (Public/Internal only) | Yes (same dept) | — |
| View Artifact (Draft / AI Pre-Review / Human Review) | — | If Owner or Reviewer | Yes (same dept) | — |
| Complete and submit Review Sheet | — | If designated Reviewer | If designated Reviewer | — |
| View submitted Review Sheets | — | If Reviewer (own) or Owner | Yes (same dept) | — |
| Manage Comment Dispositions (Owner) | — | If Owner (Public/Internal only) | Yes (same dept) | — |
| Approve Artifact (final, as Owner) | — | Yes (Public/Internal only) | Yes (same dept) | — |
| Override review decision | — | — | Yes (same dept) | — |
| Restore from Archived to Draft | — | — | Yes (same dept) | — |
| View Approved Artifact | — | Yes | Yes | Yes |
| Archive Artifact | — | — | Yes (same dept) | — |
| Restore from Archive | — | — | Yes (same dept) | — |
| View version history | — | If Owner | Yes (same dept) | — |
| Modify sensitivity classification | — | — | Yes (same dept) | — |
| Reassign Owner | — | — | Yes (same dept) | — |
| Assign / revoke RBAC privileges | — | — | — | Yes |

> **Note:** AI Teammates generate and revise Artifact content within Workflow step execution and during the AI Pre-Review Cycle. Pre-Review Cycle operations are governed by the rows above. All other AI Teammate Artifact interactions are governed by Workflow execution permissions. AI Teammates operate on Artifacts in `AI Pre-Review` state (as the designated Pre-Review Cycle AI Teammate) and in `AI Post-Review` state (as the designated Consistency Check AI Teammate). AI Teammates have no access to Artifacts in `Human Review`, `Approved`, or `Archived` state except as the designated Consistency Check AI Teammate.

### 9.3 Access Auditing and Monitoring

- **REQ-ACC-005:** Every Artifact access event (View, Edit, Download, Share) **shall** be recorded, capturing: actor identity, actor category, persona role, action type, timestamp, IP address, and access result (Success or Denied).
- **REQ-ACC-006:** Denied access attempts **shall** be logged and **should** trigger an alert after a configurable threshold of consecutive failures from a single actor identity.

---

## 10. Audit and Compliance Requirements

Every action taken on or in relation to an Artifact — whether a state transition, a content change, a persona assignment, a review activity, an access attempt, or an administrative operation — **shall** produce an immutable audit record. There are no silent operations. The requirements below define the mechanism, structure, retention, and complete scope of auditable events.

- **REQ-AUD-001:** All Artifact lifecycle state transitions **shall** be immutably recorded in the Audit & Compliance service via the Outbox Pattern, co-committed with the state change in the same database transaction.
- **REQ-AUD-002:** Audit records **shall** capture the actor category (AI Teammate, User, Department Lead, or Administrator) and the persona role (Initiator, Reviewer, Owner, Consumer) of the acting entity, in addition to their identity.
- **REQ-AUD-003:** Department Lead override actions **shall** be recorded as a distinct event type in the audit log with elevated severity, including the mandatory justification text.
- **REQ-AUD-004:** Audit records **shall** be append-only. Modification or deletion of audit records **shall** be technically impossible at the storage layer.
- **REQ-AUD-005:** Audit records for Artifacts **shall** be retained for a minimum of 7 years to meet compliance obligations.
- **REQ-AUD-006:** The audit trail for an Artifact **shall** provide a complete reconstruction of every state transition, content version, Reviewer action, Owner decision, Department Lead override, and access event from creation to present.
- **REQ-AUD-007:** Audit records **shall** include tamper detection via hash chaining, enabling detection of any modification to the audit log sequence.
- **REQ-AUD-008:** Audit records **should** be exportable in machine-readable format (JSON) to support SOC 2 and HIPAA compliance reporting.
- **REQ-AUD-009:** The system **shall** produce an audit record for every occurrence of the event types specified in REQ-AUD-009a through REQ-AUD-009h, with no exceptions. All audit records **shall** capture at minimum: `artifact_id`, `tenant_id`, `actor_id`, `actor_category`, `persona_role`, `event_type`, and `timestamp`. Event-specific additional fields are defined in each focused requirement below.

#### REQ-AUD-009a: AI Pre-Review Cycle Audit Events

The system **shall** produce audit records for the following AI Pre-Review Cycle events with the specified additional fields:

| Event Type | Key Additional Fields |
|---|---|
| AI Review Sheet created | `ai_review_sheet_id`, `ai_teammate_id`, `artifact_version` |
| AI Review Sheet submitted | `ai_review_sheet_id`, `ai_teammate_id`, `comment_count` |
| Owner AI Comment disposition recorded | `ai_review_sheet_id`, `comment_id`, `disposition` (`Accepted` or `Rejected`), `owner_id` |
| Artifact revised (AI Pre-Review Cycle) | `new_version_number`, `ai_teammate_id`, `accepted_comment_count` |
| AI Pre-Review Cycle completed — `review_sequence` incremented | `artifact_version`, `review_sequence_previous`, `review_sequence_new`, `ai_teammate_id`, `ai_review_sheet_id` |

#### REQ-AUD-009b: Lifecycle Audit Events

The system **shall** produce audit records for the following Artifact lifecycle events with the specified additional fields:

| Event Type | Key Additional Fields |
|---|---|
| Artifact created | `author_id`, `author_type`, `workflow_id`, `artifact_template_id`, `sensitivity_classification` |
| State transition (any) | `from_state`, `to_state`, `justification` (mandatory for Human Review→Archived) |
| Artifact archived | `from_state`, `justification` |
| Artifact restored from archive | `restored_by`, `justification` |

#### REQ-AUD-009c: Content Audit Events

The system **shall** produce audit records for the following content modification events with the specified additional fields:

| Event Type | Key Additional Fields |
|---|---|
| New version created | `version_number`, `previous_version_number`, `change_summary` |
| Sensitivity classification changed | `from_classification`, `to_classification`, `justification` (mandatory for downgrade) |
| Allowed Users list entry added (`Restricted` only) | `owner_id`, `target_user_id`, `lifecycle_state_at_change` |
| Allowed Users list entry removed (`Restricted` only) | `owner_id`, `target_user_id`, `lifecycle_state_at_change` |
| Release Package association set at creation | `release_package_id` |

#### REQ-AUD-009d: Ownership Audit Events

The system **shall** produce audit records for the following ownership events with the specified additional fields:

| Event Type | Key Additional Fields |
|---|---|
| Owner assigned | `owner_id` |
| Owner reassigned | `outgoing_owner_id`, `incoming_owner_id`, `reassigned_by`, `justification` |

#### REQ-AUD-009e: Review Audit Events

The system **shall** produce audit records for the following review-related events with the specified additional fields:

| Event Type | Key Additional Fields |
|---|---|
| Review initiated | `review_id`, `reviewer_ids`, `approval_policy` |
| Reviewer added | `reviewer_id`, `added_by`, `justification` |
| Reviewer removed | `reviewer_id`, `removed_by`, `justification` |
| Review Sheet submitted | `review_sheet_id`, `reviewer_id`, `disposition_vote`, `comment_count` |
| Comment Disposition recorded | `comment_id`, `review_sheet_id`, `disposition`, `justification` (mandatory for Refused), `modification_description` (mandatory for Modified) |
| Artifact approved (published) | `approved_by`, `review_id` |
| Review sequence incremented (re-review on same version) | `review_sequence_new`, `review_sequence_previous`, `source_review_package_id`, `new_review_id` |
| Review Package created and archived | `review_package_id`, `artifact_version`, `review_id`, `review_sheet_count` |

#### REQ-AUD-009f: AI Post-Review Audit Events

The system **shall** produce audit records for the following AI Post-Review phase events with the specified additional fields:

| Event Type | Key Additional Fields |
|---|---|
| Artifact entered AI Post-Review state | `release_package_id`, `triggered_by_approval_of` |
| Consistency Check started (AI invoked) | `consistency_report_id`, `release_package_id`, `ai_teammate_id`, `prior_artifact_count` |
| Consistency Report generated | `consistency_report_id`, `release_package_id`, `finding_count`, `ai_teammate_id` |
| No inconsistencies found — Artifact proceeds to Approved | `consistency_report_id`, `release_package_id` |
| Artifact Owner resolution status recorded | `consistency_report_finding_id`, `owner_id`, `owner_resolution_status` (`Resolved` \| `Cannot Resolve`), `affected_artifact_id` |
| Finding escalated to RP Owner (Cannot Resolve) | `consistency_report_finding_id`, `release_package_id`, `rp_owner_id`, `escalating_owner_id`, `affected_artifact_id` |
| All findings resolved by Artifact Owners — Artifact proceeds to Approved | `consistency_report_id`, `release_package_id` |
| RP Owner directed resolution of escalated finding | `consistency_report_finding_id`, `rp_owner_id`, `direction_text`, `release_package_id` |
| Escalated finding resolved after RP Owner direction | `consistency_report_finding_id`, `rp_owner_id`, `affected_artifact_id` |
| All escalated findings resolved after RP Owner direction — Artifact proceeds to Approved | `consistency_report_id`, `release_package_id` |
| RP Owner explicitly approved Artifact with unresolvable findings | `consistency_report_id`, `release_package_id`, `rp_owner_id`, `unresolved_finding_ids[]`, `justification`, `consistency_override_record_key` — elevated audit priority |

#### REQ-AUD-009g: Override Audit Events

The system **shall** produce audit records for the following override event with the specified additional fields:

| Event Type | Key Additional Fields |
|---|---|
| Department Lead review override | `review_id`, `outcome`, `justification` |

#### REQ-AUD-009h: Access Audit Events

The system **shall** produce audit records for the following access events with the specified additional fields:

| Event Type | Key Additional Fields |
|---|---|
| Artifact viewed or downloaded | `artifact_version`, `access_result` (`Success` or `Denied`) |
| Pre-signed URL issued | `artifact_version`, `expiry_timestamp` |
| Access denied | `attempted_operation`, `denial_reason` |

---

## 11. Performance Requirements

| Requirement | Target |
|---|---|
| **REQ-PERF-001** Artifact creation response time | P95 ≤ 500ms |
| **REQ-PERF-002** Artifact state transition response time | P95 ≤ 500ms |
| **REQ-PERF-003** Artifact list query (100 results, tenant-scoped) | P95 ≤ 1,000ms |
| **REQ-PERF-004** Version history retrieval (last 10 versions) | P95 ≤ 500ms |
| **REQ-PERF-005** Review queue load (Owner dashboard) | P95 ≤ 1,000ms, P99 ≤ 2,000ms |
| **REQ-PERF-006** Reviewer feedback aggregation completion | P95 ≤ 5,000ms |
| **REQ-PERF-007** Concurrent review sessions | ≥ 10 simultaneous without blocking |
| **REQ-PERF-008** RAG indexing after Owner approval | P95 ≤ 30 seconds for artifacts ≤ 50 pages |

---

## Note on Release Package Requirements

Release Package lifecycle, state management, consistency check governance, and related requirements have been moved to a dedicated requirements document: **ALS-RP1-00021-REQ — Release Package Requirements**. This separation establishes Release Package as a first-class entity with complete governance specifications independent of Artifact requirements.

The Artifact `AI Post-Review` state (defined in §2) and related processes remain specified in this document (see §4.1 and REQ-TRN-001 transition rules). For complete Release Package governance including consistency check escalation, RP Owner engagement triggers, and Release Package state transitions, see ALS-RP1-00021-REQ §7.

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
