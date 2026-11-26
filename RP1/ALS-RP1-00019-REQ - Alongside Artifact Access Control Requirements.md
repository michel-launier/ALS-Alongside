# Alongside Artifact Access Control Requirements

**Document ID:** ALS-RP1-00019-REQ  
**Version:** 1.16.0  
**Status:** Draft  
**Date:** 2026-04-26  
**Audience:** Engineering, Architecture, Product Leadership

**Latest Update:** v1.16.0 — Simplified Department Lead cascade authority language: Cascade authority is now explicitly unconditional and automatic to all sub-departments to any depth without exception (REQ-OWN-001, REQ-OWN-005, REQ-OWN-006, REQ-DL-009). Updated all references to remove redundant qualifications and align with authoritative specification in ALS-RP1-00018-REQ REQ-LEAD-003. Simplified Department Lead Definitions entry.

**Related Documents:**
- ALS-RP1-00001-TERM — Alongside Terminology
- ALS-RP1-00005-DATA — Alongside Data Model
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements
- ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements
- ALS-RP1-00018-REQ — Alongside Department Structure Requirements

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Sensitivity Classification](#2-sensitivity-classification)
   - 2.1 Classification Levels
   - 2.2 Default Classification
   - 2.3 Classification Changes
3. [Artifact Ownership Constraints](#3-artifact-ownership-constraints)
4. [Artifact Lifecycle Persona Constraints](#4-artifact-lifecycle-persona-constraints)
   - 4.1 Initiator
   - 4.2 Owner
   - 4.3 Reviewer
   - 4.4 Consumer
5. [Consumer Access Rules](#5-consumer-access-rules)
6. [Restricted Artifact Access Grants](#6-restricted-artifact-access-grants)
7. [Department Lead Elevated Artifact Operations](#7-department-lead-elevated-artifact-operations)
8. [Release Package Process Blueprint Access Control](#8-release-package-template-access-control)
9. [Audit Requirements](#9-audit-requirements)
10. [Performance Requirements](#10-performance-requirements)
11. [Definitions](#11-definitions)

---

## 1. Purpose & Scope

This document specifies the access control requirements governing **Artifacts** within the Alongside platform. It defines who may access Artifacts, under what conditions, and with what permissions — based on the Artifact's sensitivity classification, the actor's Department membership, and the actor's platform role.

The requirements herein govern:
- The four sensitivity classification levels and their meanings
- The default sensitivity classification applied to Artifacts produced within a Release Package workflow
- The rules for changing an Artifact's sensitivity classification
- The eligibility constraints for each Artifact lifecycle persona (Initiator, Owner, Reviewer, Consumer) as a function of sensitivity classification and Department membership
- The Consumer access scope for each sensitivity level
- The explicit access grant mechanism for `Restricted` Artifacts
- The elevated Artifact operations reserved for Department Leads
- The access control mechanism governing Release Package Process Blueprint instantiation rights (`rp_blueprint_access`)

The Artifact lifecycle state machine, versioning, review orchestration, and approval aggregation are specified in **ALS-RP1-00015-REQ — Alongside Artifact Requirements**. Actor category definitions and platform-wide privilege boundaries are specified in **ALS-RP1-00016-REQ — Alongside Product Actor Requirements**. Department structure, hierarchy, and membership are specified in **ALS-RP1-00018-REQ — Alongside Department Structure Requirements**.

- **REQ-SCOPE-001:** Each Artifact **shall** belong to the Department that produced it. The producing Department serves as: (a) the reference anchor for sensitivity classification-based access scope resolution — `Internal` and `Confidential` access rules are evaluated by traversing the Department hierarchy relative to the originating Department (see §2.1 and §5); (b) the organizational scope for audit attribution; and (c) the scope boundary for Department Lead authority over the Artifact's lifecycle. Access to an Artifact is not restricted to members of the producing Department; it is governed solely by the Artifact's sensitivity classification and the requesting actor's position in the Department hierarchy (see §2 and §5). Department membership is not a prerequisite for Artifact access. This document defines all access rights that govern who may interact with an Artifact and under what conditions.

### Requirement Terminology

| Term | Meaning |
|---|---|
| **shall** | Mandatory requirement. Non-compliance constitutes a defect. |
| **should** | Recommended requirement. Deviation requires documented justification. |
| **could** | Optional capability. Desirable but not required for MVP. |

---

## 2. Sensitivity Classification

### 2.1 Classification Levels

- **REQ-SENS-001:** Every Artifact **shall** carry exactly one sensitivity classification at all times. The four permitted classification levels are, in ascending order of restriction:
  1. `Public` — Content intended for broad access across the entire Tenant. Accessible to all authenticated members of the Tenant, regardless of Department membership.
  2. `Internal` — Content intended for controlled access within the Department hierarchy. Accessible to: (a) all members of the originating Department; (b) all members of its sub-departments, recursively; and (c) all members of the direct ancestor Departments in the hierarchy up to and including the Tenant Department. Members of lateral sibling Departments (sharing a parent with an ancestor but not in the direct upward path) **shall not** have access.
  3. `Confidential` — Sensitive content requiring restricted distribution. Accessible to members of the originating Department and members of all Departments in the direct upward lineage up to and including the Tenant Department.
  4. `Restricted` — Highly sensitive content subject to the strictest access controls. Accessible only to actors holding an explicit access grant authorized by a Department Lead of the originating Department.

- **REQ-SENS-002:** An Artifact's sensitivity classification **shall** be assigned at creation time, either explicitly by the Initiator or by inheriting the default classification defined in the Artifact Template (see §2.2).

- **REQ-SENS-003:** The sensitivity classification of an Artifact **shall** be modifiable exclusively by a Department Lead of the Artifact's Department, regardless of the Artifact's lifecycle state. No other actor — including the Artifact Owner — may modify the sensitivity classification at any point after the Artifact has been created. This restriction is complementary to the initial classification assignment at creation time (REQ-SENS-002), which is set by the priority cascade defined in REQ-SENS-004 and is not considered a modification.

### 2.2 Default Classification

- **REQ-SENS-004:** The sensitivity classification applied to a newly created Artifact **shall** be resolved by the following priority cascade, stopping at the first applicable source:
  1. **Explicit per-Artifact specification** — if the Initiator or system specifies a sensitivity classification at creation time, that value is used.
  2. **Release Package instantiation parameter** — if the Artifact is produced by a Release Package step, the sensitivity classification specified as an operating parameter when the Release Package was instantiated from its Release Package Process Blueprint **shall** be applied. Each step in a Release Package instance has an associated sensitivity parameter specified at instantiation time; this parameter governs all artifacts produced by that step in that Release Package instance.
  3. **Artifact Template default** — the `default_sensitivity_classification` configured on the Artifact Template (`artifact_template`) from which the Artifact was created **shall** be applied.
  4. **Platform default** — if none of the above sources yield a classification, `Internal` **shall** be applied.

- **REQ-SENS-005:** When a Department Lead instantiates a Release Package Process Blueprint to create a Release Package, they **shall** specify operating parameters for the Release Package. These parameters include the artifact sensitivity classification for each step that produces artifacts. For each `blueprint_step` in the Release Package Process Blueprint, the instantiating Department Lead **shall** specify a `sensitivity_classification` parameter (`Public` | `Internal` | `Confidential` | `Restricted`). This parameter is stored on the Release Package instance (not the blueprint) and applies to all artifacts produced by that step in that Release Package. Different instantiations of the same blueprint may specify different sensitivities for the same step. If an instantiation parameter is not explicitly specified for a step, the system **shall** apply the Artifact Template default (see cascade in REQ-SENS-004). Artifact Templates **shall** also define a `default_sensitivity_classification` attribute and **shall** have a non-null value at all times (defaulting to `Internal` if not explicitly configured).

- **REQ-SENS-006:** A change to Release Package instantiation parameters (including sensitivity classification) **shall not** affect the sensitivity classification of Artifacts already created from that Release Package. The instantiation parameters apply only to Artifacts created after the change. Changes to Release Package parameters **shall** be recorded in the audit log.

### 2.3 Classification Changes

- **REQ-SENS-007:** Changing an Artifact's sensitivity classification — whether upgrading (to a more restrictive level) or downgrading (to a less restrictive level) — **shall** be a restricted operation performable exclusively by a Department Lead of the Artifact's Department (see §7, REQ-DL-001).

- **REQ-SENS-008:** A sensitivity classification downgrade **shall** require a mandatory additional written justification beyond the standard justification required for all Department Lead elevated operations. The additional justification **shall** record the business rationale for reducing the access restriction.

- **REQ-SENS-009:** When an Artifact's sensitivity classification is changed, the system **shall** immediately re-evaluate all existing Consumer access and active access grants against the new classification. Any access that no longer qualifies under the new classification **shall** be revoked and the affected actors notified.

---

## 3. Artifact Ownership Constraints

- **REQ-OWN-001:** The Owner of an Artifact **shall** be a human actor (User or Department Lead) who is either: (a) a direct member of the Department to which the Artifact belongs at the time of Owner assignment, or (b) a Department Lead designated at the Artifact's Department or any ancestor Department (whose automatic cascade authority includes the Artifact's Department; see ALS-RP1-00018-REQ REQ-LEAD-003) — subject to the sensitivity-classification eligibility constraints in REQ-OWN-002 through REQ-OWN-004 (see also ALS-RP1-00016-REQ REQ-PERS-007).

- **REQ-OWN-002:** For `Public` and `Internal` Artifacts, any User or Department Lead who is a member of the Artifact's Department **may** be designated as Owner.

- **REQ-OWN-003:** Owner eligibility requirements for `Confidential` Artifacts are governed by **ALS-RP1-00016-REQ REQ-PERS-008** (authoritative source). The system **shall** enforce this constraint at the time of Owner assignment and throughout the Artifact's `In Review` and approval lifecycle.

- **REQ-OWN-004:** Owner eligibility requirements for `Restricted` Artifacts are governed by **ALS-RP1-00016-REQ REQ-PERS-009** (authoritative source). The system **shall** enforce this constraint at the time of Owner assignment and throughout the Artifact's `In Review` and approval lifecycle. No second approver is required.

- **REQ-OWN-005:** When a Department Lead designation is revoked and the actor is the designated Owner of one or more `Confidential` or `Restricted` Artifacts within the designated Department or any of its sub-departments (where cascade authority applied; see ALS-RP1-00018-REQ REQ-LEAD-003), the system **shall** flag all such Artifacts for Owner reassignment and notify the Administrator. Those Artifacts **shall not** be approved until a new Owner holding Department Lead authority over the relevant Department is assigned. This applies regardless of the Artifact's current lifecycle state (`Draft`, `AI Polishing`, or `In Review`).

- **REQ-OWN-006:** Department Lead elevated Artifact operations are governed solely by designation scope. A Department Lead designated at any level holds automatic cascade authority over that Department and all of its sub-departments (see ALS-RP1-00018-REQ REQ-LEAD-003). All elevated operations within the cascade scope are permitted without distinction between direct and cascaded authority.

  - **REQ-OWN-006a:** Consumer access scope rules (REQ-CACC-001 through REQ-CACC-003) **shall not** gate Department Lead elevated Artifact operations. Those rules apply exclusively to Consumer-role read access to Approved Artifacts and **shall not** restrict a Department Lead's ability to perform elevated operations within their designation scope.

  - **REQ-OWN-006b:** Department Lead elevated operation access **shall** be governed solely by designation scope — automatic cascade authority over the Department and all its sub-departments (ALS-RP1-00018-REQ REQ-LEAD-003) — regardless of whether the Department Lead holds a direct designation at that specific Department or inherits authority from an ancestor Department.

  - **REQ-OWN-006c:** For `Restricted` Artifacts, a Department Lead serving as Owner **shall** ensure their `user_id` is present on the Artifact's `allowed_users_list` (see ALS-RP1-00015-REQ REQ-ART-031). When Owner reassignment occurs, the incoming Owner's `user_id` **shall** be added automatically if not already present.

  - **REQ-OWN-006d:** A Department Lead designated at any level is automatically eligible to serve as Owner of `Confidential` and `Restricted` Artifacts within their cascade authority scope (see ALS-RP1-00018-REQ REQ-LEAD-003). The system **shall** enforce ownership eligibility constraints at the time of Owner assignment and throughout the Artifact's `In Review` and approval lifecycle for all Artifacts within the cascade scope.

---

## 4. Artifact Lifecycle Persona Constraints

All Artifact lifecycle persona constraints — eligibility rules, responsibilities, and behavioral restrictions for the Initiator, Reviewer, Owner, and Consumer personas — are specified in **ALS-RP1-00016-REQ — Alongside Product Actor Requirements §3**, which is the single authoritative source for all persona requirements. The requirements previously defined in this section have been consolidated into ALS-RP1-00016-REQ to eliminate duplicate IDs across documents.

### 4.1 Initiator

All Initiator persona constraints are specified in **ALS-RP1-00016-REQ §3.1**:
- REQ-PERS-002 — Initiator shall be a human actor and member of the Artifact's Department
- REQ-PERS-003 — Initiator may designate themselves as Owner

### 4.2 Owner

All Owner persona constraints are specified in **ALS-RP1-00016-REQ §3.3**:
- REQ-PERS-007 — Owner shall be a human actor
- REQ-PERS-008 — Department Lead required for Confidential Artifacts
- REQ-PERS-009 — Department Lead Owner required for Restricted Artifacts (same scope rules as Confidential)
- REQ-PERS-009a — Allowed Users list must be defined before review initiation for Restricted Artifacts
- REQ-PERS-009b — Actor may hold Owner persona on multiple Artifacts simultaneously
- REQ-PERS-010 — Comment Discussion required before Modified/Refused disposition
- REQ-PERS-011 — Clarification required before dispositioning ambiguous Comments

Owner eligibility by sensitivity classification is governed by REQ-OWN-002 through REQ-OWN-004 in §3 of this document.

### 4.3 Reviewer

All Reviewer persona constraints are specified in **ALS-RP1-00016-REQ §3.2**:
- REQ-PERS-004 — Reviewer shall not modify Artifact content directly
- REQ-PERS-005 — Reviewer assignments not modifiable except by DL or original Owner
- REQ-PERS-006 — AI Teammate shall not be assigned as Reviewer
- REQ-PERS-006a — Reviewer eligibility: Department member or cross-departmental selection by Owner

### 4.4 Consumer

All Consumer persona constraints are specified in **ALS-RP1-00016-REQ §3.4**:
- REQ-PERS-012 — Consumers shall only access Approved Artifacts
- REQ-PERS-013 — No access to Draft/In Review unless also Initiator, Owner, or Reviewer
- REQ-PERS-014 — Confidential Artifact access scope
- REQ-PERS-015 — Restricted Artifact access requires explicit scope grant
- REQ-PERS-015a — Consumer eligibility governed by sensitivity classification (see §5 of this document)
- REQ-PERS-015b — Actor may simultaneously hold different lifecycle personas on different Artifacts

---

## 5. Consumer Access Rules

The following rules define which actors may access an Approved Artifact as a Consumer based on its sensitivity classification. All access rules **shall** be evaluated at the time of each access request.

- **REQ-CACC-001:** `Public` Artifacts **shall** be accessible to all authenticated members of the Tenant, regardless of Department membership. `Internal` Artifacts **shall** be accessible to: (a) all members of the Artifact's originating Department; (b) all members of its sub-departments, recursively; and (c) all members of the direct ancestor Departments in the hierarchy up to and including the Tenant Department (see ALS-RP1-00015-REQ REQ-ART-018). Members of lateral sibling Departments **shall not** have access.

- **REQ-CACC-002:** `Confidential` Artifacts **shall** be accessible to:
  - (a) All members of the Artifact's originating Department, and
  - (b) Members of all Departments in the direct upward lineage from the originating Department up to and including the Tenant Department.

  Sub-departments of the originating Department and any Department not in the direct upward lineage **shall not** have access under this rule (see ALS-RP1-00015-REQ REQ-ART-019 and ALS-RP1-00016-REQ REQ-PERS-014).

- **REQ-CACC-003:** `Restricted` Artifacts **shall** be accessible only to actors whose `user_id` is present on the Artifact's `allowed_users_list` at the time of the access request (see ALS-RP1-00015-REQ REQ-ART-031 and ALS-RP1-00016-REQ REQ-PERS-015). Access is re-evaluated against the current list on every request; there is no separate grant record or reauthorization interval.

- **REQ-CACC-004:** Consumer access rules **shall** be enforced at the database layer via row-level security predicates. Application-layer enforcement **shall** be treated as a complementary control, not the primary enforcement mechanism.

- **REQ-CACC-005:** Review Sheets and Comment Discussions **shall** never be accessible to Consumers, regardless of the Artifact's sensitivity classification. Review Sheet access is governed exclusively by ALS-RP1-00017-REQ §2.3.

---

## 6. Restricted Artifact Access — `allowed_users_list`

Access to `Restricted` Artifacts is governed exclusively by the `allowed_users_list` maintained on each Artifact (see ALS-RP1-00015-REQ REQ-ART-031). There is no separate grant record, expiry interval, or reauthorization workflow. The Owner — who must be a Department Lead for `Restricted` Artifacts (see ALS-RP1-00016-REQ REQ-PERS-009) — manages the list directly and may add or remove actors at any time and in any lifecycle state. Changes take effect immediately.

The following summarizes the access model:

- **REQ-GRANT-001:** Access to a `Restricted` Artifact **shall** require the requesting actor's `user_id` to be present on the Artifact's `allowed_users_list` at the time of the request. No other credential, role, or grant record confers access to a `Restricted` Artifact.

- **REQ-GRANT-002:** The Owner **shall** add any actor who requires access — including Reviewers, collaborators, and Consumers — to the `allowed_users_list` before that actor attempts access. The Owner **shall** remove actors from the list when their access is no longer required. Both operations are effective immediately and are recorded in the audit log (see ALS-RP1-00015-REQ REQ-ART-031(f)).

- **REQ-GRANT-003:** When the Owner persona is reassigned, the incoming Owner's `user_id` **shall** be added to the `allowed_users_list` at the time of reassignment (see ALS-RP1-00015-REQ REQ-ART-031(d)). The outgoing Owner's `user_id` **may** be retained or removed at the discretion of the new Owner.

---

## 7. Department Lead Elevated Artifact Operations

Within their designated Department and its sub-departments, a Department Lead **shall** be the sole actor authorized to perform the following restricted Artifact operations. All such operations **shall** require a mandatory written justification, which **shall** be captured immutably in the audit record at the time of the operation. Department Lead authority for these operations is strictly scoped to the Department(s) for which the actor holds the Department Lead designation and their sub-departments (see ALS-RP1-00016-REQ REQ-ACT-007 and ALS-RP1-00018-REQ REQ-HIER-006).

- **REQ-DL-001:** Change the sensitivity classification of an Artifact (`upgrade` or `downgrade`), subject to REQ-SENS-007 and REQ-SENS-008.

- **REQ-DL-002:** Archive an `Approved` Artifact, or archive an `In Review` Artifact in exceptional circumstances (see ALS-RP1-00015-REQ).

- **REQ-DL-003:** Restore an `Archived` Artifact to `Draft` state. All lifecycle timestamps for the new Draft cycle **shall** be reset upon restoration (see ALS-RP1-00015-REQ).

- **REQ-DL-004:** Override a review outcome — approve an Artifact despite a rejection threshold being met, or bypass an incomplete review cycle to proceed to approval — when business circumstances require it (see ALS-RP1-00015-REQ REQ-REV-016).

- **REQ-DL-005:** Reassign the Owner of an Artifact while it is in `In Review` state (see ALS-RP1-00015-REQ REQ-TRN-022).

- **REQ-DL-006:** Add, remove, or replace Reviewers of an Artifact while it is in `In Review` state (see ALS-RP1-00015-REQ REQ-TRN-018).

- **REQ-DL-007:** Authorize access grants for `Restricted` Artifacts to actors who would not otherwise qualify under the standard Consumer access rules (see §6).

- **REQ-DL-008:** Override a review outcome during the human review cycle — approve or reject an Artifact while it is in `In Review` state, bypassing the standard Reviewer disposition thresholds and Comment Disposition gate. This override **shall** require a mandatory written justification and **shall** be recorded as an elevated-priority audit event. A Department Lead **shall not** override decisions during `Consistency Review` state; the `Consistency Review` gate is reserved exclusively for the Release Package Owner when unresolvable findings remain (see ALS-RP1-00015-REQ REQ-RPCK-010). Department Lead authority is strictly limited to the `In Review` state and the human review cycle phase (see ALS-RP1-00015-REQ REQ-REV-017).

- **REQ-DL-009:** Serve as Owner of `Confidential` or `Restricted` Artifacts within their designation scope, including all sub-departments where cascade authority applies automatically (see ALS-RP1-00018-REQ REQ-LEAD-003, ALS-RP1-00016-REQ REQ-PERS-008 and REQ-PERS-009). When a Department Lead assumes the Owner persona, they shall comply with all Owner constraints, responsibilities, and decision-making requirements defined in ALS-RP1-00016-REQ § 3.3 (`Owner` persona) and § 4.1 (`Release Package Owner` if applicable). For `Restricted` Artifacts, the Department Lead Owner **shall** ensure their `user_id` is on the Artifact's `allowed_users_list` (see ALS-RP1-00015-REQ REQ-ART-031).

---

## 8. Release Package Process Blueprint Access Control

Release Package Process Blueprint instantiation is a privileged operation governed by a per-Department-Lead, per-template access control record (`rp_blueprint_access`). This section specifies the requirements for granting, revoking, and enforcing these access rights.

- **REQ-RPTA-001:** The right to instantiate a Release Package Process Blueprint **shall** be granted exclusively by an Administrator. No other actor category — including Department Leads — **shall** grant instantiation access on their own authority.

- **REQ-RPTA-002:** Each `rp_blueprint_access` record **shall** bind exactly one Release Package Process Blueprint to exactly one Department Lead user. Instantiation rights are not role-wide — a Department Lead designation does not automatically confer the right to instantiate any template. The right **shall** be explicitly granted per-template, per-Department-Lead.

- **REQ-RPTA-003:** An `rp_blueprint_access` record is considered active when its `revoked_date` is `NULL`. A Department Lead **shall** only instantiate a Release Package Process Blueprint for which they hold at least one active `rp_blueprint_access` record. Instantiation attempts without an active record **shall** be rejected with a `403` error.

- **REQ-RPTA-004:** Only actors holding the Department Lead designation for the target Department **may** receive an `rp_blueprint_access` record. Granting instantiation access to a User who does not hold the Department Lead designation **shall** be rejected.

- **REQ-RPTA-005:** An Administrator **may** revoke an active `rp_blueprint_access` record at any time. Revocation **shall** take effect immediately — the affected Department Lead **shall** lose instantiation rights for that template at the moment `revoked_date` is set. Revocation does not affect Release Packages already instantiated from the template by that Department Lead; those packages and their artifacts are unaffected.

- **REQ-RPTA-006:** If a Department Lead's designation is revoked, all active `rp_blueprint_access` records for that actor **shall** be automatically revoked at the same time by the system (cascaded revocation). The Administrator **shall** be notified of the cascaded revocations.

- **REQ-RPTA-007:** The `rp_blueprint_access` table **shall** maintain a full historical record of all grants and revocations for a given template-user pair. A new grant for an actor whose prior access was revoked **shall** create a new record (not update the revoked record), preserving the complete grant history.

---

## 9. Audit Requirements

Every Artifact access control event **shall** produce an immutable audit record co-committed with the triggering action via the Outbox Pattern. There are no silent operations on Artifact access control.

- **REQ-ACCAUD-001:** Artifact sensitivity classification changed — **shall** capture: `artifact_id`, `department_lead_id`, `old_classification`, `new_classification`, `justification`, `tenant_id`, `timestamp`. Downgrade events **shall** be flagged as elevated priority in the audit log.

- **REQ-ACCAUD-002:** Artifact Template `default_sensitivity_classification` changed — **shall** capture: `artifact_template_id`, `actor_id`, `old_default`, `new_default`, `justification`, `timestamp`.

- **REQ-ACCAUD-003:** `Restricted` Artifact `allowed_users_list` entry added — **shall** capture: `artifact_id`, `owner_id`, `target_user_id`, `lifecycle_state_at_change`, `tenant_id`, `timestamp`. (See ALS-RP1-00015-REQ REQ-ART-031(f); this event is co-produced with the entry in the Artifact audit log.)

- **REQ-ACCAUD-004:** `Restricted` Artifact `allowed_users_list` entry removed — **shall** capture: `artifact_id`, `owner_id`, `target_user_id`, `lifecycle_state_at_change`, `tenant_id`, `timestamp`. (See ALS-RP1-00015-REQ REQ-ART-031(f); this event is co-produced with the entry in the Artifact audit log.)

- **REQ-ACCAUD-005:** `Restricted` Artifact access denied (actor not on `allowed_users_list`) — **shall** capture: `artifact_id`, `actor_id`, `attempted_operation`, `tenant_id`, `timestamp`. This record **shall** trigger an alert to the Artifact Owner and the affected Department Lead after a configurable threshold of consecutive failures from a single actor identity.

- **REQ-ACCAUD-006:** Department Lead elevated Artifact operation performed — **shall** capture: `artifact_id`, `department_lead_id`, `operation_type`, `justification`, `tenant_id`, `timestamp`. This record **shall** be assigned elevated priority in the audit log and **shall** be surfaced in compliance reports.

- **REQ-ACCAUD-007:** Unauthorized Artifact access attempt detected — **shall** capture: `artifact_id`, `actor_id`, `attempted_operation`, `denial_reason`, `tenant_id`, `timestamp`. This record **shall** trigger an alert to the affected Department Lead and Administrator.

- **REQ-ACCAUD-008:** RP Process Blueprint access grant created — **shall** capture: `access_id`, `blueprint_id`, `user_id` (grantee), `granted_by_user_id` (Administrator), `granted_date`, `tenant_id`, `timestamp`. Elevated audit priority.

- **REQ-ACCAUD-009:** RP Process Blueprint access grant revoked (manual) — **shall** capture: `access_id`, `blueprint_id`, `user_id`, `revoked_by_user_id`, `revoked_date`, `tenant_id`, `timestamp`.

- **REQ-ACCAUD-010:** RP Process Blueprint access cascaded revocation (DL designation revoked) — **shall** capture: `user_id`, `revoked_access_ids[]`, `triggered_by_operation` (`department_lead_designation_revoked`), `tenant_id`, `timestamp`.

- **REQ-ACCAUD-011:** Unauthorized RP Process Blueprint instantiation attempt — **shall** capture: `blueprint_id`, `actor_id`, `denial_reason` (`no_active_rp_blueprint_access`), `tenant_id`, `timestamp`.

- **REQ-ACCAUD-012:** Department Lead Consistency Review override — **shall** capture: `artifact_id`, `department_lead_id`, `outstanding_finding_ids[]`, `justification`, `consistency_override_record_key`, `tenant_id`, `timestamp`. Elevated audit priority.

---

## 10. Performance Requirements

| Requirement | Target |
|---|---|
| **REQ-ACA-PERF-001** Sensitivity classification check for a single Artifact access request | P95 ≤ 20ms |
| **REQ-ACA-PERF-002** `Confidential` Artifact access scope evaluation (ancestor lineage traversal) | P95 ≤ 50ms |
| **REQ-ACA-PERF-003** `Restricted` Artifact `allowed_users_list` lookup (access check) | P95 ≤ 20ms |
| **REQ-ACA-PERF-004** Sensitivity classification change, including downstream access re-evaluation | P95 ≤ 500ms |
| **REQ-ACA-PERF-005** `allowed_users_list` entry add or remove, including immediate access effect | P95 ≤ 500ms |
| **REQ-ACA-PERF-006** `Restricted` Artifact access denied — alert dispatch after threshold | P95 ≤ 500ms |

---

## 11. Definitions

| Term | Definition |
|---|---|
| **Sensitivity Classification** | The access control tier assigned to an Artifact, indicating the breadth of its permitted audience. Four levels in ascending order of restriction: `Public`, `Internal`, `Confidential`, `Restricted`. |
| **Public** | The least restrictive sensitivity level. Content accessible to all authenticated members of the Tenant, regardless of Department membership. |
| **Internal** | Content accessible to all members of the originating Department, all its sub-departments recursively, and all direct ancestor Departments in the hierarchy up to and including the Tenant Department. Members of lateral sibling Departments are excluded. |
| **Confidential** | Sensitive content accessible to members of the originating Department and members of all Departments in the direct upward lineage up to and including the Tenant Department. Sub-departments of the originating Department do not qualify under this rule. |
| **Restricted** | Highly sensitive content accessible only to actors whose `user_id` is present on the Artifact's `allowed_users_list` at the time of access. The list is maintained by the Owner and may be updated at any time. |
| **Default Sensitivity Classification** | The sensitivity classification (`Public` | `Internal` | `Confidential` | `Restricted`) defined on an Artifact Template and applied to Artifacts created from that Template when no explicit per-Artifact classification is specified at creation time. Platform default: `Internal`. |
| **Allowed Users List** | The ordered set of `user_id` values that governs all access to a `Restricted` Artifact across every lifecycle state. Initialized with the Owner's `user_id` at Artifact creation. Maintained by the Owner; modifiable at any time. See ALS-RP1-00015-REQ REQ-ART-031 for the full specification. |
| **Consumer Access Scope** | The set of actors eligible to access an Approved Artifact in a read-only Consumer capacity, determined by the Artifact's sensitivity classification and the actor's Department membership. |
| **Sensitivity Upgrade** | A change in an Artifact's sensitivity classification to a more restrictive level (e.g., `Internal` → `Confidential`). Requires Department Lead authorization. |
| **Sensitivity Downgrade** | A change in an Artifact's sensitivity classification to a less restrictive level (e.g., `Confidential` → `Internal`). Requires Department Lead authorization and a mandatory additional written justification. |
| **Restricted Artifact Approval** | The approval mechanism for `Restricted` Artifacts. Performed solely by the Owner, who must be a Department Lead whose designation scope encompasses the Artifact's Department (direct designation or cascade authority from an ancestor Department). No second approver is required; the standard Comment Disposition gate applies. |
| **Department Lead Elevated Artifact Operation** | A restricted operation on an Artifact that may only be performed by a Department Lead whose designation scope encompasses the Artifact's Department (including automatic cascade authority to all sub-departments; see ALS-RP1-00018-REQ REQ-LEAD-003). Includes: sensitivity classification change, Artifact archival and restoration, review outcome override, Owner reassignment, Reviewer reassignment, `Restricted` access grant authorization, and Consistency Review override. |
| **Release Package Process Blueprint** | A marketplace item defining the complete set of blueprint steps required to produce a Release Package. Instantiated by Department Leads who hold an active `rp_blueprint_access` record for the template. |
| **RP Process Blueprint Access Grant** | An explicit, revocable grant (`rp_blueprint_access` record) authorizing a specific Department Lead to instantiate a specific Release Package Process Blueprint. Granted by an Administrator. Active when `revoked_date IS NULL`. Revoked immediately upon Administrator action or cascaded revocation when the DL designation is withdrawn. |
| **Release Package Owner** | See ALS-RP1-00016-REQ §4.1 and §5 for the authoritative definition. |
| **Default Sensitivity Classification (Blueprint Step)** | The `default_sensitivity_classification` attribute on a Release Package Process Blueprint step (`blueprint_step` record). Applied to Artifacts produced by that step when no explicit classification is specified at creation time; takes precedence over the Artifact Template default. |
| **Consistency Review** | A lifecycle state entered by an Artifact when the approval threshold is met, prior to final `Approved` transition. See ALS-RP1-00015-REQ §2 and §12 for the authoritative definition and requirements. A Department Lead may override this gate via REQ-DL-008. |
| **HITL** | Human-in-the-Loop. See ALS-RP1-00016-REQ §5 for the authoritative definition. |
| **RBAC** | Role-Based Access Control. See ALS-RP1-00016-REQ §5 for the authoritative definition. |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
