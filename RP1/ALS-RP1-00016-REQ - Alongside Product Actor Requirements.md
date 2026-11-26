# Alongside Product Actor Requirements

**Document ID:** ALS-RP1-00016-REQ  
**Version:** 1.22.0  
**Status:** Draft  
**Date:** 2026-04-26  
**Audience:** Engineering, Architecture, Product Leadership

**Latest Update:** v1.22.0 — Simplified Department Lead cascade authority language: Cascade authority is now explicitly unconditional and automatic to all sub-departments to any depth without exception (REQ-ACT-007, REQ-ACT-008, REQ-PERS-008, REQ-PERS-009, REQ-PERS-016e). Updated all references to remove redundant qualifications and align with authoritative specification in ALS-RP1-00018-REQ REQ-LEAD-003.

**Related Documents:**
- ALS-RP1-00001-TERM — Alongside Terminology
- ALS-RP1-00003-FEAT — Alongside Feature Description
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements
- ALS-RP1-00019-REQ — Alongside Artifact Access Control Requirements

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Actor Categories](#2-actor-categories)
3. [Artifact Lifecycle Personas](#3-artifact-lifecycle-personas)
4. [Release Package Persona](#4-release-package-persona)
5. [Definitions](#5-definitions)

---

## 1. Purpose & Scope

This document specifies the requirements governing the four **Platform Actor Categories**, the four **Artifact Lifecycle Personas**, and the **Release Package Owner** role within the Alongside platform.

**Platform Actor Categories** define the type of principal an entity is — a platform-wide identity carrying fixed privilege boundaries that apply regardless of any specific Artifact or Release Package context.

**Artifact Lifecycle Personas** define the contextual role an actor assumes within the lifecycle of a specific Artifact. A single actor may hold different personas on different Artifacts simultaneously. Persona assignments are always scoped to a specific Artifact and Department.

**Release Package Owner** is a Release Package-scoped role held by the Department Lead who instantiated the Release Package from a Release Package Process Blueprint. The RP Owner governs the Release Package lifecycle and receives Consistency Report findings for all Artifacts within the package. This role is distinct from the Artifact Owner persona.

Together, actor categories, artifact lifecycle personas, and the Release Package Owner role govern access rights, restrictions, and responsibilities wherever an actor interacts with Artifacts, Release Packages, Reviews, or administrative functions on the Alongside platform.

### Requirement Terminology

| Term | Meaning |
|---|---|
| **shall** | Mandatory requirement. Non-compliance constitutes a defect. |
| **should** | Recommended requirement. Deviation requires documented justification. |
| **could** | Optional capability. Desirable but not required for MVP. |

---

## 2. Actor Categories

This section defines the four categories of actors that exist in the Alongside platform. Actor categories represent the *type* of principal an entity is, carrying platform-wide identity and privilege boundaries. They are distinct from Artifact Lifecycle Personas (Section 3), which represent the role an actor plays within a specific Artifact's lifecycle.

### 2.1 AI Teammate

An **AI Teammate** is an AI agent instantiated from a Teammate Role blueprint and executing within a Workflow under human delegation. AI Teammates execute Workflow steps and generate Artifact content, but cannot hold any Artifact lifecycle persona (Initiator, Owner, Reviewer) or elevated platform roles (Department Lead, Administrator).

**Platform capabilities:**
- Execute Workflow steps and generate Artifact content as directed by the Workflow definition.
- Evaluate Artifact content and record quality improvement Comments on an AI Review Sheet during the AI Polish Cycle while the Artifact is in `AI Polishing` state (see ALS-RP1-00015-REQ §7).
- Revise Artifact content in `AI Polishing` state to incorporate Owner-accepted Comments from an AI Review Sheet (AI Polish Cycle).
- Revise Artifact content in response to Owner instructions, incorporating accepted and modified Review Sheet Comments from the human review cycle.

**Platform restrictions:**
- **REQ-ACT-001:** An AI Teammate **shall not** serve as Initiator, Owner, Reviewer, Department Lead, or Administrator.
- **REQ-ACT-002:** An AI Teammate **shall not** approve, reject, or override any Artifact decision.
- **REQ-ACT-003:** All AI Teammate content generation and revision actions **shall** be traceable to the human actor (Initiator or Owner) who authorized the Workflow or revision.
- **REQ-ACT-003a:** All AI Polish Cycle activity performed by an AI Teammate — AI Review Sheet creation, Comment submission, and Artifact revision — **shall** be recorded in the audit log via the Outbox Pattern (see ALS-RP1-00015-REQ REQ-POL-009 and ALS-RP1-00017-REQ §5.2 REQ-RS-AUD-004 through REQ-RS-AUD-008).

### 2.2 User

A **User** is a regular human platform member with standard access privileges. Users participate in Artifact workflows as Initiators or Reviewers and consume Approved Artifacts. Users cannot perform restricted Artifact operations unless also designated as a Department Lead.

**Platform capabilities:**
- Trigger Workflows and act as Initiator.
- Act as a Reviewer for Artifacts within Departments they are assigned to.
- Act as Owner for Artifacts with `Public` or `Internal` sensitivity classification.
- Read and search Approved Artifacts within their permitted scope.

**Platform restrictions:**
- **REQ-ACT-004:** A User **shall not** perform restricted Artifact operations (sensitivity classification changes, archival, restoration, approval overrides) unless also designated as a Department Lead for the Artifact's Department.
- **REQ-ACT-005:** A User **shall not** act as Owner for `Confidential` or `Restricted` Artifacts.
- **REQ-ACT-006:** A User **shall not** assign or revoke RBAC privileges.

### 2.3 Department Lead

A **Department Lead** is a human employee of the Tenant designated as the lead authority for one or more specific Departments. Department Lead designation automatically confers authority over all sub-departments to any depth via cascade authority (see ALS-RP1-00018-REQ REQ-LEAD-003). Department Leads hold elevated privileges within their designation scope, including the ability to perform restricted Artifact operations, override review decisions, and manage Artifact lifecycle boundaries.

**Platform capabilities:**
- All capabilities of a User.
- Act as Owner for Artifacts of any sensitivity classification within their designated Departments.
- Access all Artifacts in any lifecycle state (`Draft`, `In Review`, `Consistency Review`, `Approved`, `Archived`) within their designated Departments and sub-departments, for the purpose of performing sensitive operations (Owner reassignment, Reviewer reassignment, sensitivity classification changes, etc.).
- Perform restricted Artifact operations: modify sensitivity classification, archive, restore, and override review decisions.
- Override a review outcome (approve or reject) even when Reviewer vote thresholds have not been met, within their designated Departments.
- Reassign or add an Owner of an Artifact while it is in `In Review` state within their designated Departments and sub-departments (see ALS-RP1-00015-REQ REQ-TRN-022).
- Add, remove, or replace designated Reviewers of an Artifact while it is in `In Review` state within their designated Departments and sub-departments (see ALS-RP1-00015-REQ REQ-TRN-018).
- Instantiate a Release Package from a Release Package Process Blueprint, provided an active `rp_blueprint_access` record exists for this Department Lead and the target template. Upon instantiation, the Department Lead becomes the Release Package Owner (see §4).
- Manage the lifecycle of any Release Package they own (Draft → In Progress → Complete → Archived).
- Assign and revoke RBAC roles and Department Lead designations for any actor **within their designated Department(s) and sub-departments**. This includes granting or revoking User, Department Lead, and Administrator designations to actors within their scope.

**Platform restrictions:**
- **REQ-ACT-007:** Department Lead authority for restricted Artifact operations **shall** be scoped to the Department(s) and all sub-departments for which the actor holds a Department Lead designation (including all descendants to any depth via automatic cascade authority per ALS-RP1-00018-REQ REQ-LEAD-003). A Department Lead **shall not** perform restricted operations on Artifacts belonging to Departments outside their designation scope.
- **REQ-ACT-008:** A Department Lead **shall** have authority to assign or revoke RBAC privileges (including User, Department Lead, and Administrator roles) **scoped to their designated Department(s) and all sub-departments** (automatically including all descendants to any depth via cascade authority per ALS-RP1-00018-REQ REQ-LEAD-003). Tenant-level RBAC authority (applying to actors across all Departments or at the Tenant level) remains exclusively with the Administrator role. A Department Lead **shall not** modify RBAC for actors or Departments outside their designation scope.
- **REQ-ACT-009:** A Department Lead **shall** have read access to all Artifacts in any lifecycle state within their designated Departments and all sub-departments (automatically including all descendants via cascade authority), regardless of the Artifact's current state or sensitivity classification, to enable the performance of restricted operations.
- **REQ-ACT-012:** A Department Lead **shall not** instantiate a Release Package Process Blueprint for which they do not hold an active `rp_blueprint_access` record (i.e., `revoked_date IS NULL`). Template instantiation rights are granted per-Department-Lead by an Administrator and are independent of the Department Lead's general RBAC role.

### 2.4 Administrator

An **Administrator** is responsible for assigning and revoking RBAC privileges for all actor types across the platform. The Administrator role confers no Artifact operation privileges beyond those of a standard User. An Administrator who is also designated as a Department Lead for a given Department holds both sets of privileges within that Department.

**Platform capabilities:**
- Assign and revoke RBAC roles and Department Lead designations for any actor.
- Access platform-wide audit and compliance reports.

**Platform restrictions:**
- **REQ-ACT-010:** The Administrator role alone **shall not** grant the ability to perform restricted Artifact operations (sensitivity changes, archival, restoration, override). Those operations require a Department Lead designation for the relevant Department.
- **REQ-ACT-011:** An Administrator **shall not** create, edit, or approve Artifacts in their capacity as Administrator. Such actions require an explicit assignment as User, Reviewer, Initiator, or Owner within a Department.

### 2.5 Actor-to-Persona Mapping

The following table defines which actor categories may fulfill each Artifact lifecycle persona. Persona assignments are always scoped to a specific Artifact and Department.

| Persona | Eligible Actor Categories | Scope |
|---|---|---|
| **Initiator** | User, Department Lead | Per Artifact, per Department |
| **Reviewer** | User, Department Lead | Per Artifact, per Department |
| **Owner** (Public / Internal Artifacts) | User, Department Lead | Per Artifact, per Department |
| **Owner** (Confidential / Restricted Artifacts) | Department Lead only | Per Artifact, per Department |
| **Consumer** (Approved Artifact access) | User, Department Lead, Administrator | Per Department (access-controlled) |
| **Release Package Owner** | Department Lead only | Per Release Package, per Department |

---

## 3. Artifact Lifecycle Personas

This section defines the four personas that actors assume within the lifecycle of a specific Artifact. Each persona carries a distinct set of responsibilities and permissions scoped to the Department in which the Artifact resides.

### 3.1 Initiator

The **Initiator** is the human actor (User or Department Lead) who triggers or activates a Workflow that will produce one or more Artifacts, and who designates the Owner(s) for those Artifacts. The Initiator's responsibility ends once the Workflow is activated and Owner assignments are confirmed. Content authorship, review management, and lifecycle decisions are the Owner's domain.

**Responsibilities:**
- Trigger or activate a Workflow that will produce one or more Artifacts.
- Select and assign the Owner(s) for each Artifact the Workflow will produce.

**Constraints:**
- **REQ-PERS-002:** The Initiator **shall** be a human actor (User or Department Lead) and **shall** be a member of the Department in which the Artifact is being produced at the time the Workflow is triggered. An AI Teammate **shall not** serve as Initiator.
- **REQ-PERS-003:** The Initiator **may** designate themselves as the Owner of any Artifact produced by the triggered Workflow, regardless of the Artifact's sensitivity classification, subject to the Owner eligibility constraints defined in §3.3.

### 3.2 Reviewer

A **Reviewer** is a User or Department Lead who independently evaluates an Artifact's content and provides structured feedback during the review phase. Reviewers are assigned at review initiation time by the Owner. Multiple Reviewers may be assigned to a single Artifact and operate concurrently.

**Responsibilities:**
- Evaluate the Artifact's content against quality, correctness, completeness, and compliance criteria.
- Complete and submit a Review Sheet recording zero or more individual Comments (each with an optional location reference and description) and a mandatory overall disposition vote (`Approved`, `Request Re-Review`, or `Rejected`). A Reviewer who approves but has comments **should** submit a disposition of `Approved` with one or more Comments explaining the conditions; the Owner remains responsible for dispositing every Comment before the Artifact may be published. A Reviewer who submits a `Rejected` disposition believes the Artifact does not fulfill its stated purpose and should not be approved even with the incorporation of review Comments; at least one Comment explaining the basis is mandatory.

**Constraints:**
- **REQ-PERS-004:** A Reviewer **shall not** modify the Artifact's content directly while it is in review.
- **REQ-PERS-005:** Reviewer assignments **shall not** be modified by any actor other than the Department Lead of the Artifact's Department or the Owner who originally assigned the Reviewers, once the review is in progress. The Department Lead (see §2.3) or the Owner may reassign, add, or remove Reviewers at any time.
- **REQ-PERS-006:** An AI Teammate **shall not** be assigned as a Reviewer.
- **REQ-PERS-006a:** A Reviewer **shall** be either: (a) a member of the Department to which the Artifact belongs, or (b) a member of a different Department, explicitly selected by the Artifact Owner to enable cross-departmental validation. The Owner bears full responsibility for cross-departmental Reviewer selection. Cross-departmental Reviewers **shall** have read access to the Artifact and its `In Review` state only and hold no modification authority over the Artifact.

### 3.3 Owner

The **Owner** is the human actor accountable for the quality, integrity, and full lifecycle progression of the Artifact — from initial receipt through review management, revision, and final disposition. The Owner is the primary decision-maker: they initiate the review process, process all Reviewer Comments, produce the updated Artifact, and determine whether it is published or resubmitted for further review. For `Confidential` and `Restricted` Artifacts, the Owner **shall** be a Department Lead whose designation scope encompasses the Artifact's Department, including Department Leads designated at the Artifact's Department or at any ancestor Department (whose automatic cascade authority includes the Artifact's Department; see ALS-RP1-00018-REQ REQ-LEAD-003).

**Responsibilities:**
- Receive Artifacts produced by Workflow execution.
- **Shall** initiate the first AI Polish Cycle from `Draft` state — this triggers the `Draft → AI Polishing` transition. All AI Polish Cycles execute within `AI Polishing` state. During each cycle: review each AI-generated Comment, record a binary `Accepted` or `Rejected` decision for each Comment, then decide to run another cycle (stays in `AI Polishing`), return to `Draft` for direct content edits, or submit for human review (requires at least one completed cycle; see ALS-RP1-00015-REQ §7 REQ-POL-001).
- Initiate the human review process by assigning Reviewers and configuring the approval aggregation policy.
- Monitor review progress and ensure all designated Reviewers submit their Review Sheets.
- Collect all submitted Review Sheets and assign a Comment Disposition (`Accepted`, `Modified`, or `Refused`) to every Comment across all Review Sheets.
- For any Comment that is unclear or ambiguous, engage the relevant Reviewer in a clarification discussion to reach a shared understanding before recording a Comment Disposition.
- For any Comment the Owner intends to `Modify` or `Refuse`, initiate a Comment Discussion with the relevant Reviewer (see ALS-RP1-00017-REQ §3.2) and reach a documented consensus before recording the final disposition.
- Produce an updated version of the Artifact that incorporates all Accepted and Modified Comments.
- Determine the final outcome based on the Reviewer disposition votes and the configured approval aggregation policy (see ALS-RP1-00015-REQ §8.8):
  - **Approval path:** If the approval score meets the configured threshold (REQ-REV-020) and no `Request Re-Review` disposition is present — under Unanimous this means all Reviewers submitted `Approved`; under Majority this means the approval score exceeds 50% of Reviewers with no `Request Re-Review` (dissenting `Rejected` votes are permitted up to the minority) — and all Comments across all Review Sheets have been assigned a Comment Disposition: approve and publish the Artifact (see ALS-RP1-00015-REQ REQ-REV-012).
  - **Re-review path:** If the re-review threshold is met (all Reviewers submitted `Approved` or `Request Re-Review` with at least one `Request Re-Review` under Unanimous policy, or more than 50% submitted `Approved` or `Request Re-Review` with at least one `Request Re-Review` under Majority policy): resubmit the updated Artifact for re-review, targeting only the Reviewers who submitted a `Request Re-Review` disposition (see ALS-RP1-00015-REQ REQ-REV-014).
  - **Rejection path:** If the rejection threshold is met (all Reviewers submitted `Rejected` under Unanimous policy, or more than 50% submitted `Rejected` under Majority policy): the Owner **shall not** proceed to approval. The Artifact **shall** be archived. If future revision is needed, a Department Lead may restore the Artifact from `Archived` to `Draft` state. A Department Lead override is required to bypass a `Rejected` outcome and proceed to approval without archival (see ALS-RP1-00015-REQ REQ-REV-015).
- Archive Artifacts at the end of their active lifecycle.

**Constraints:**
- **REQ-PERS-007:** The Owner **shall** be a human actor (User or Department Lead). An AI Teammate **shall not** serve as Owner.
- **REQ-PERS-008:** For `Confidential` Artifacts, the Owner **shall** be a Department Lead whose designation scope encompasses the Artifact's Department — either a Department Lead designated directly for the Artifact's Department, or a Department Lead designated at any ancestor Department (whose automatic cascade authority extends to include the Artifact's Department; see ALS-RP1-00018-REQ REQ-LEAD-003). This constraint applies at the time of Owner assignment and **shall** remain in force throughout the Artifact's `In Review` and approval lifecycle.
- **REQ-PERS-009:** For `Restricted` Artifacts, the Owner **shall** be a Department Lead whose designation scope encompasses the Artifact's Department, following the same cascade-authority rules that apply to `Confidential` Artifacts (see REQ-PERS-008). This constraint applies at the time of Owner assignment and **shall** remain in force throughout the Artifact's `In Review` and approval lifecycle. No second approver is required; approval is performed solely by the Owner, subject to the same Comment Disposition gate that applies to all Artifacts.
- **REQ-PERS-009a:** For `Restricted` Artifacts, the `allowed_users_list` is initialized at Artifact creation with the Owner's `user_id` (see ALS-RP1-00015-REQ REQ-ART-031(b)). Before initiating review, the Owner **shall** ensure that every designated Reviewer's `user_id` is present on the `allowed_users_list`. The Owner may add Reviewers to the list at any time and in any lifecycle state — no state transition is required — and may do so immediately prior to review initiation if needed. The system **shall** validate list membership at review initiation time and reject the review request with a specific error if any designated Reviewer is absent (see ALS-RP1-00015-REQ REQ-REV-005a).
- **REQ-PERS-009b:** An actor **may** hold the Owner persona on multiple Artifacts simultaneously. The Owner persona is always scoped to a specific Artifact, not to the Department as a whole.
- **REQ-PERS-010:** Before recording a `Modified` or `Refused` Comment Disposition, the Owner **shall** engage the relevant Reviewer in a documented negotiation via a Comment Discussion (see ALS-RP1-00017-REQ §3.2). The outcome of this negotiation **shall** be recorded in the Comment Discussion before the disposition is finalized.
- **REQ-PERS-011:** Before recording a Comment Disposition for any Comment the Owner considers unclear or ambiguous, the Owner **shall** seek clarification from the relevant Reviewer and **shall** base the disposition on the clarified intent of the Comment.

### 3.4 Consumer

A **Consumer** is any actor who accesses published (Approved) Artifacts in a read-only capacity without participating in their creation, review, or approval. Any actor category (User, Department Lead, Administrator) may act as a Consumer within their access scope.

**Responsibilities:**
- Read, search, and reference Approved Artifacts within their permitted scope.
- Provide optional consumption feedback (ratings, usage flags) where the platform supports it.

**Constraints:**
- **REQ-PERS-012:** Consumers **shall** only access Artifacts in the `Approved` state, subject to sensitivity classification restrictions.
- **REQ-PERS-013:** Consumers **shall not** access Draft or In Review Artifacts unless they are also assigned as Initiator, Reviewer, or Owner for that specific Artifact.
- **REQ-PERS-014:** Access to `Confidential` Artifacts **shall** be restricted to: (a) members of the Artifact's originating Department and (b) members of all direct ancestor Departments in the hierarchy up to and including the Tenant level. Sub-departments of the originating Department and any Department that is not in the direct upward lineage from the originating Department to the Tenant **shall not** have access (see ALS-RP1-00015-REQ REQ-ART-019).
- **REQ-PERS-015:** Access to `Restricted` Artifacts **shall** require the actor's `user_id` to be present on the Artifact's `allowed_users_list` (see ALS-RP1-00015-REQ REQ-ART-031). The `allowed_users_list` is maintained by the Owner — who must be a Department Lead for `Restricted` Artifacts — and may be updated at any time. There is no separate grant record or reauthorization interval.
- **REQ-PERS-015a:** Consumer eligibility for a given Artifact is determined by the Artifact's sensitivity classification. The rules governing Consumer access scope for each sensitivity level are specified in ALS-RP1-00019-REQ §5.
- **REQ-PERS-015b:** An actor **may** simultaneously hold different lifecycle personas on different Artifacts (e.g., Owner of one Artifact and Reviewer of another). Persona assignments are always scoped to a specific Artifact and do not affect the actor's persona assignments on any other Artifact.

---

## 4. Release Package Persona

This section defines the Release Package Owner role. Unlike the Artifact Lifecycle Personas in §3, which are scoped to individual Artifacts, the Release Package Owner is scoped to an entire Release Package and its lifecycle.

### 4.1 Release Package Owner

The **Release Package Owner** is the Department Lead who instantiated the Release Package from a Release Package Process Blueprint. The RP Owner holds governance authority over the Release Package as a whole: they manage the package lifecycle, receive Consistency Report findings for all Artifacts within the package, and are accountable for driving the package from Draft to Complete.

The RP Owner is the **authoritative entity for Release Package coherence**. When an Artifact Owner records `owner_resolution_status = 'Cannot Resolve'` for a consistency finding, the RP Owner holds final governance authority: they may accept the Artifact Owner's assessment or issue a mandatory correction directive that supersedes the Artifact Owner's discretion and requires correction of the affected prior Artifact (see ALS-RP1-00015-REQ REQ-RPCK-007).

The RP Owner persona is explicitly assigned at Release Package instantiation time to the Department Lead who instantiates the Release Package. The RP Owner designation is an active, non-indefinite assignment that may be changed at any time. When the designated Release Package Owner becomes unavailable for any reason — whether temporary (leave of absence, illness) or permanent (departure, role change) — the RP Owner role **shall** be immediately reassigned to another eligible Department Lead. During the period between unavailability and reassignment, all Release Package governance decisions **shall** be stalled; no alternate authority shall exercise RP Owner decisions in the interim (see REQ-PERS-016).

**Responsibilities:**
- Instantiate a Release Package from an approved Release Package Process Blueprint (subject to `rp_blueprint_access`).
- Manage the Release Package lifecycle transitions: `Draft → In Progress → Complete → Archived`.
- Trigger Release Package Executions within the package, or delegate triggering to designated Initiators.
- Serve as the governance authority for Release Package coherence and consistency. The Release Package Owner is accountable for the overall integrity and consistency of all Artifacts within the Release Package.
- When notified that one or more Consistency Report findings have been escalated (Artifact Owner recorded `owner_resolution_status = 'Cannot Resolve'`), engage with the affected Artifact Owner(s) in discussion and decision-making regarding each finding. The RP Owner shall exercise final authority over the treatment of each finding by either: (a) directing the Artifact Owner to resolve the finding (specifying the required correction approach), (b) reassigning the Artifact Owner to another eligible owner, or (c) explicitly accepting the inconsistency and proceeding to `Approved`.
- Conduct comment discussions with Artifact Owners regarding disputed or ambiguous findings, using the same discussion mechanism as human review (see ALS-RP1-00017-REQ § 3.2). The RP Owner **shall not** directly modify Artifact content; all corrections **shall** be performed by the accountable Artifact Owner.
- Make final decisions on all consistency findings and determine when the Release Package is sufficiently coherent to proceed to `Approved`. The RP Owner **shall** explicitly accept any unresolved findings by providing mandatory written justification, creating a durable record of the decision and rationale (see ALS-RP1-00015-REQ REQ-RPCK-010).
- When an Artifact Owner asserts that a consistency finding cannot be resolved and the RP Owner disagrees, the RP Owner may reassign the Artifact Owner to an alternative owner better positioned to resolve the inconsistency (see ALS-RP1-00015-REQ REQ-RPCK-013).
- Ensure that all required Blueprint Steps (those with `is_required = TRUE`) produce at least one Approved Artifact before the package is transitioned to `Complete`.

**Constraints:**
- **REQ-PERS-016:** The Release Package Owner designation is governed by the following requirements:

  - **REQ-PERS-016a (Designation Requirement):** The Release Package Owner **shall** be an explicitly designated Department Lead of the Release Package's Department at all times the Release Package is in `Draft` or `In Progress` state. No Release Package may exist without an active, designated RP Owner during these lifecycle states.

  - **REQ-PERS-016b (Designation Status):** The RP Owner designation is active and non-indefinite: it **may** be assigned, reassigned, or revoked at any time through proper authorization (see REQ-PERS-016d and REQ-PERS-016e below).

  - **REQ-PERS-016c (Assignment at Creation):** A Release Package **shall not** be created without explicitly assigning a Department Lead of the Release Package's Department as the initial RP Owner. This assignment **shall** occur atomically with Release Package creation. At the moment a Release Package is instantiated, the creating Department Lead becomes the initial RP Owner.

  - **REQ-PERS-016d (Reassignment Triggers):** The Release Package Owner role **shall** be reassigned when: (a) the designated RP Owner becomes unavailable for any reason, including (but not limited to) departure from the organization, revocation of Department Lead designation, extended absence, illness, emergency leave, or any other circumstance that prevents the RP Owner from performing their governance duties; or (b) an Administrator or authorized organizational authority determines that a change in RP Owner is necessary for any reason. The reason for reassignment **shall not** affect the obligation to perform it immediately.

  - **REQ-PERS-016e (Reassignment Authority):** The Release Package Owner role **shall** be reassigned by either: (a) an Administrator, or (b) a Department Lead of the Release Package's Department or any ancestor Department (whose automatic cascade authority includes the Release Package's Department; see ALS-RP1-00018-REQ REQ-LEAD-003). The reassigning authority **shall** designate another eligible Department Lead as the new Release Package Owner.

  - **REQ-PERS-016f (Reassignment Process):** The reassignment **shall** be completed and take effect immediately upon designation of the new RP Owner. The new RP Owner **shall** assume all authority and responsibility for the Release Package.

  - **REQ-PERS-016g (Decision Stalling During Transition):** During any gap between when the prior RP Owner becomes unavailable and when the new RP Owner is designated, all Release Package governance decisions **shall be stalled**. No alternate authority (Administrator, Department Lead, or other actor) **shall** exercise RP Owner governance authority (consistency finding approvals, artifact corrections, or lifecycle transitions) during this gap.

  - **REQ-PERS-016h (Notification and Handoff):** If the Release Package has Artifacts blocked in `Consistency Review` at the time of reassignment, the new RP Owner **shall** be notified immediately of all outstanding findings and **shall** proceed with governance decisions using the authority vested in the RP Owner role.

  - **REQ-PERS-016i (Access Revocation):** The prior RP Owner's access to Release Package governance functions **shall** be revoked immediately upon reassignment.
- **REQ-PERS-017:** An AI Teammate **shall not** serve as Release Package Owner.
- **REQ-PERS-018:** A Department Lead **shall not** instantiate a Release Package from a Release Package Process Blueprint for which they do not hold an active `rp_blueprint_access` record (consistent with REQ-ACT-012).
- **REQ-PERS-019:** The Release Package Owner **shall** be notified when one or more Consistency Report findings are escalated because an Artifact Owner records `owner_resolution_status = 'Cannot Resolve'` (see ALS-RP1-00015-REQ REQ-RPCK-007). The RP Owner **shall not** be notified when no inconsistencies are found or when all findings are resolved by Artifact Owners without escalation. The RP Owner **shall not** record `owner_resolution_status` on findings — that authority belongs exclusively to the Artifact Owner of each affected prior Artifact.
- **REQ-PERS-020:** The Release Package Owner **shall** ensure all Release Package completion gates are satisfied before initiating the `Complete` transition. The completion gates are defined in ALS-RP1-00021-REQ REQ-RPK-018a through REQ-RPK-018c:

  - **REQ-PERS-020a:** No Artifact within the Release Package **shall** be in `In Review` or `Consistency Review` state.

  - **REQ-PERS-020b:** No `consistency_report_finding` **shall** have `owner_resolution_status = 'Cannot Resolve'` unless the RP Owner has recorded a resolution decision (direction instruction or final approval decision).

  - **REQ-PERS-020c:** No RP Owner-directed correction cycle **shall** have an outstanding review that has not yet concluded with the affected prior Artifact re-approved.

  See ALS-RP1-00021-REQ §4.3 (REQ-RPK-018) for the authoritative Release Package completion gate specification.

- **REQ-PERS-021:** The Release Package Owner **shall** be the authoritative entity for Release Package coherence and governance. The RP Owner holds final authority over all Consistency Report findings and their treatment. The RP Owner **shall** exercise this authority through: (a) directing Artifact Owners to resolve specific inconsistencies (specifying the required correction approach), (b) engaging in comment discussions with Artifact Owners to resolve disputes or clarify resolution approaches, (c) reassigning Artifact Owners when an owner asserts a finding cannot be resolved and the RP Owner disagrees, and/or (d) explicitly accepting unresolved inconsistencies and proceeding to `Approved` with mandatory written justification. The Release Package Owner **shall not** directly modify Artifact content; all corrections **shall** be executed by the accountable Artifact Owner (whether original or reassigned). The RP Owner's governance decisions are final and binding. When the RP Owner explicitly accepts unresolved findings, a Consistency Review Override Record **shall** be created documenting the decision and rationale (see ALS-RP1-00015-REQ REQ-RPCK-010). The only other mechanism by which an Artifact in `Consistency Review` may be approved while findings remain unresolved is a Department Lead override via ALS-RP1-00019-REQ REQ-DL-008, which supersedes the RP Owner authority.

---

## 5. Definitions

| Term | Definition |
|---|---|
| **Actor** | Any principal operating within the Alongside platform. An actor belongs to exactly one actor category (AI Teammate, User, Department Lead, or Administrator). |
| **AI Teammate** | An AI agent instantiated from a Role blueprint, executing within a Workflow under human delegation. Cannot hold any Artifact lifecycle persona. |
| **User** | A regular human platform member with standard access privileges. |
| **Department Lead** | A human employee of the Tenant designated as the authority for one or more Departments and their sub-departments, holding elevated artifact operation privileges within that scope. |
| **Administrator** | A human responsible for assigning and revoking RBAC privileges across the platform. Confers no artifact operation privileges beyond those of a User. |
| **Artifact Lifecycle Persona** | The contextual role an actor assumes within the lifecycle of a specific Artifact (Initiator, Reviewer, Owner, Consumer). Distinct from actor category, which is a platform-wide identity. |
| **Initiator** | The human actor who triggers a Workflow and assigns Owners for the resulting Artifacts. Scope of responsibility ends at Workflow activation. |
| **Reviewer** | A User or Department Lead designated to evaluate an Artifact during the review phase and submit a Review Sheet with Comments and a disposition vote. |
| **Owner** | The human actor accountable for the full lifecycle progression of an Artifact: review initiation, Comment Disposition, content revision, and final approval or resubmission. |
| **Consumer** | Any actor accessing published (Approved) Artifacts in a read-only capacity. |
| **AI Polish Cycle** | A mandatory pre-human-review Artifact quality improvement cycle. See ALS-RP1-00015-REQ §2 and §7 for the authoritative definition and requirements (REQ-POL-001). |
| **Release Package** | The primary coherency scope for all Artifacts produced within it. See ALS-RP1-00015-REQ §2 for the authoritative definition. |
| **Release Package Process Blueprint** | A marketplace item defining the complete set of Blueprint Steps required to produce a Release Package. Sold via the Marketplace and instantiated by Department Leads with appropriate access rights. |
| **Release Package Owner** | The Department Lead who instantiated a Release Package from a template. Holds governance authority over the Release Package lifecycle and receives Consistency Report notifications when findings are escalated. Cannot be an AI Teammate or a User who does not hold the Department Lead designation. |
| **RP Process Blueprint Access** | A per-Department-Lead access record (`rp_blueprint_access`) granting instantiation rights for a specific Release Package Process Blueprint. Granted by an Administrator; revocable at any time. |
| **Consistency Report** | An AI-generated report produced when an Artifact within a Release Package is approved; identifies inconsistencies between the newly approved Artifact and previously approved Artifacts in the same package. |
| **HITL** | Human-in-the-Loop. The non-negotiable principle that all AI-proposed actions require explicit human approval before execution. |
| **RBAC** | Role-Based Access Control. The mechanism governing which actors may perform which operations on which resources within the Alongside platform. |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
