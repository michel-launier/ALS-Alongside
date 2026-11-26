# Alongside Department Structure Requirements

**Document ID:** ALS-RP1-00018-REQ  
**Version:** 1.14.0  
**Status:** Draft  
**Date:** 2026-04-26  
**Audience:** Engineering, Architecture, Product Leadership

**Latest Update:** v1.14.0 — Simplified Department Lead cascade authority specification (REQ-LEAD-001 and REQ-LEAD-003): Cascade authority is now explicitly unconditional and automatic to all sub-departments to any depth, without exception. Removed redundant language about "designated scope" variations. Consolidated cascade authority references across all related documents for clarity.

**Related Documents:**
- ALS-RP1-00001-TERM — Alongside Terminology
- ALS-RP1-00003-FEAT — Alongside Feature Description
- ALS-RP1-00004-SWAD — Alongside Service Architecture
- ALS-RP1-00005-DATA — Alongside Data Model
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements
- ALS-RP1-00019-REQ — Alongside Artifact Access Control Requirements

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Tenant Department as Hierarchy Root](#2-tenant-department-as-hierarchy-root)
3. [Department Hierarchy Requirements](#3-department-hierarchy-requirements)
   - 3.1 Department Entity
   - 3.2 Hierarchy Structure
   - 3.3 Naming Constraints
   - 3.4 Department Lifecycle
4. [Human Actor Membership Requirements](#4-human-actor-membership-requirements)
   - 4.1 User Membership
   - 4.2 Department Lead Designation
   - 4.3 Administrator Scope
5. [AI Teammate Assignment Requirements](#5-ai-teammate-assignment-requirements)
   - 5.1 Assignment Scope
   - 5.2 Assignment Management
6. [Actor-to-Department Binding](#6-actor-to-department-binding)
7. [Department Isolation and Access Control Requirements](#7-department-isolation-and-access-control-requirements)
8. [Audit Requirements](#8-audit-requirements)
9. [Performance Requirements](#9-performance-requirements)
10. [Definitions](#10-definitions)

---

## 1. Purpose & Scope

This document specifies the requirements governing the **Department** entity and the organizational hierarchy of the Alongside platform. The Department is the primary structural unit within a Tenant: it provides the boundary for Workflow execution, AI Teammate assignment, and organizational structure.

The requirements herein govern:
- The Tenant-rooted hierarchical structure of Departments
- The lifecycle of Department entities (creation, activation, archival, restoration)
- The membership of human actors (Users, Department Leads, Administrators) within Departments
- The designation of Department Leads and the scope of their elevated authority
- The assignment and data-access isolation of AI Teammates to Departments
- The roles that actors assume within the context of a Department

Actor category definitions and platform-wide privilege boundaries are specified in **ALS-RP1-00016-REQ — Alongside Product Actor Requirements**. All Artifact access rights — including sensitivity classification, ownership eligibility, Consumer access rules, and access grants — are specified in **ALS-RP1-00019-REQ — Alongside Artifact Access Control Requirements**.

### Requirement Terminology

| Term | Meaning |
|---|---|
| **shall** | Mandatory requirement. Non-compliance constitutes a defect. |
| **should** | Recommended requirement. Deviation requires documented justification. |
| **could** | Optional capability. Desirable but not required for MVP. |

---

## 2. Tenant Department as Hierarchy Root

The **Tenant** is the topmost organizational boundary of the Alongside platform. All Artifacts, Workflows, AI Teammates, and actors exist within exactly one Tenant. The Tenant is itself represented as a **Department** — the **Tenant Department** — which forms the single root of the Department hierarchy and represents the entire corporation. Every other Department in the hierarchy is a direct or indirect descendant of the Tenant Department.

The Tenant Department is the only Department with `parent_department_id = NULL`. There is exactly one Tenant Department per Tenant. It cannot be created or deleted through normal Department management operations; it is provisioned and deprovisioned as part of Tenant lifecycle management.

- **REQ-TENT-001:** Every Department **shall** belong to exactly one Tenant. Cross-tenant Department references **shall** be prohibited at all layers (database, application, and API).
- **REQ-TENT-002:** The Tenant **shall** be represented as a Department entity — the **Tenant Department** — which is the single root of the Department hierarchy. The Tenant Department **shall** have `parent_department_id = NULL`. It is the only Department within a Tenant for which this is true. All other Departments **shall** be descendants of the Tenant Department, either as direct children or through deeper nesting.
- **REQ-TENT-003:** The Tenant Department **shall** be provisioned automatically when a Tenant is created and **shall** be deprovisioned only when the Tenant subscription is terminated. No actor **shall** be permitted to create, delete, or re-parent the Tenant Department through standard Department management operations.
- **REQ-TENT-004:** Tenant-level scoping **shall** apply to all RBAC evaluations and Department Lead authority chain resolution. No resource belonging to one Tenant **shall** be accessible to actors authenticated under a different Tenant.
- **REQ-TENT-005:** The Tenant Department **shall** be the terminal ancestor in any Department lineage traversal. The lineage of any Department terminates at the Tenant Department. No traversal **shall** extend beyond it.

---

## 3. Department Hierarchy Requirements

### 3.1 Department Entity

- **REQ-DEPT-001:** The Department entity **shall** record the following attributes: `department_id` (unique platform-wide identifier), `tenant_id`, `parent_department_id` (nullable; `NULL` exclusively for the Tenant Department — all other Departments **shall** have a non-null `parent_department_id`), `is_tenant_root` (boolean; `true` only for the Tenant Department), `name`, `description` (optional free text), `status` (`Active` | `Inactive` | `Archived`), `created_at`, `updated_at`, and `archived_at` (nullable).
- **REQ-DEPT-002:** Each Department **shall** maintain a computed `depth` attribute representing its level in the hierarchy. The Tenant Department **shall** have `depth = 0`. Each level of nesting below the Tenant Department **shall** increment the depth by 1, so direct children of the Tenant Department have `depth = 1`.
- **REQ-DEPT-003:** Each Department **shall** maintain a computed `path` attribute representing the ordered chain of `department_id` values from the Tenant Department down to and including the Department itself. The Tenant Department's path contains only its own `department_id`. This path **shall** be used for: (a) Department Lead authority chain resolution; and (b) efficient subtree queries.

### 3.2 Hierarchy Structure

- **REQ-HIER-001:** The Department hierarchy **shall** form a strict tree. The Tenant Department is the single root of the tree (`parent_department_id = NULL`, `depth = 0`). All other Departments **shall** be descendants of the Tenant Department. Circular references — any configuration in which a Department is its own ancestor — **shall** be prohibited and enforced by a database-level constraint, not application logic alone.
- **REQ-HIER-002:** The maximum nesting depth of non-Tenant Departments **shall** be 10 levels below the Tenant Department (i.e., `depth` values 1 through 10 are permitted; `depth = 11` and beyond are prohibited). The platform **shall** reject any attempt to create or re-parent a Department that would result in any node within the affected subtree exceeding `depth = 10`.
- **REQ-HIER-003:** Every Department other than the Tenant Department **shall** reference exactly one parent Department via `parent_department_id`. The referenced parent **shall** belong to the same Tenant. Cross-tenant parent references **shall** be prohibited.
- **REQ-HIER-004:** The Tenant Department **shall not** be deleted under any circumstance. Non-Tenant Departments **shall not** be deleted either (see REQ-LC-008). Archival is the terminal operational state for any Department no longer in use. A non-Tenant Department **may** only be archived once it is `Inactive` and all of its descendant Departments are already `Archived` (see REQ-LC-007).
- **REQ-HIER-005:** An Administrator **may** re-parent a non-Tenant Department (reassign it to a different parent within the same Tenant), subject to the following conditions: (a) the resulting `depth` of every node in the re-parented subtree **shall** not exceed 10; (b) no circular reference **shall** be introduced; (c) the new parent **shall** belong to the same Tenant; and (d) the `path` and `depth` of all nodes in the affected subtree **shall** be updated atomically. The Tenant Department **shall not** be re-parented.
- **REQ-HIER-006:** Sub-departments of a given Department **shall** be considered descendants in the hierarchy. Department Lead authority scoped to a Department **shall** extend to all of its sub-departments without requiring a separate designation for each sub-department.

### 3.3 Naming Constraints

- **REQ-NAME-001:** The Tenant Department's name **shall** be the name of the corporation or organization it represents, set at Tenant provisioning time. There is exactly one Tenant Department per Tenant, so its name is unique within the Tenant by definition. All non-Tenant Departments **shall** have a name that is unique among siblings sharing the same `parent_department_id`, enforced case-insensitively.
- **REQ-NAME-002:** Department names **shall** support Unicode characters and **shall not** exceed 255 characters in length.
- **REQ-NAME-003:** The platform **shall** preserve the original casing of Department names for display purposes. Uniqueness **shall** be enforced case-insensitively within the same parent scope.

### 3.4 Department Lifecycle

- **REQ-LC-001:** A Department **shall** be in exactly one of three lifecycle states at any point in time: `Active`, `Inactive`, or `Archived`.
- **REQ-LC-002:** Only `Active` Departments **shall** permit the creation of new Artifacts, Workflows, or AI Teammate assignments. Actor membership assignments and Department Lead designations **may** be modified in `Active` Departments.
- **REQ-LC-003:** An `Inactive` Department **shall** prevent the creation of new Artifacts and Workflows, but **shall** preserve all existing Artifacts, Workflows, memberships, AI Teammate assignments, and audit records in a fully read-accessible state. Actor membership and Department Lead designations **may** still be modified while the Department is `Inactive`.
- **REQ-LC-004:** An `Archived` Department **shall** be fully read-only. No new Artifact creation, Workflow execution, membership changes, AI Teammate assignment changes, or Department Lead designation changes **shall** be permitted. All existing Artifacts, Workflows, audit records, and membership history **shall** be preserved and accessible for compliance and audit purposes.
- **REQ-LC-005:** The permitted lifecycle state transitions for a non-Tenant Department are as follows. No other transitions are valid, and the platform **shall** reject any attempt to perform a transition not listed here:
    - `Active` → `Inactive`: permitted, subject to REQ-LC-006. Requires an Administrator or a Department Lead of that Department. Mandatory written justification **shall** be captured in the audit record.
    - `Inactive` → `Active`: permitted. Requires an Administrator or a Department Lead of that Department. Mandatory written justification **shall** be captured in the audit record.
    - `Inactive` → `Archived`: permitted, subject to REQ-LC-007. Requires an Administrator or a Department Lead of that Department. Mandatory written justification **shall** be captured in the audit record.
    - `Active` → `Archived`: **prohibited**. A Department **shall not** be transitioned directly from `Active` to `Archived`. It **shall** first be set to `Inactive`, and then to `Archived`.
    - `Archived` → `Inactive`: permitted as the sole restoration path. Requires Administrator authorization. Mandatory written justification **shall** be captured in the audit record. Once restored to `Inactive`, the Department **may** subsequently be transitioned to `Active` following standard rules.
    - `Archived` → `Active`: **prohibited**. Restoration from `Archived` state **shall** always pass through `Inactive` first.
- **REQ-LC-006:** A parent Department **shall not** be transitioned to `Inactive` state if any of its sub-departments is in `Active` state. All sub-departments **shall** be in `Inactive` or `Archived` state before the parent Department may be set to `Inactive`. The platform **shall** reject an `Active` → `Inactive` transition request for a parent Department if any descendant Department is `Active` at the time of the request.
- **REQ-LC-007:** A Department **shall not** be transitioned to `Archived` state unless it is currently in `Inactive` state, and all of its sub-departments are already in `Archived` state. The platform **shall** reject an archival request if the Department is `Active` or if any descendant Department is `Active` or `Inactive` at the time of the request.
- **REQ-LC-008:** Departments **shall not** be deleted, regardless of lifecycle state or actor category. Archival is the terminal operational state for a Department no longer in use. Prohibiting deletion preserves all historical references to the Department from Artifacts, Workflows, Review Packages, audit records, and any other entity that records a `department_id`.
- **REQ-LC-009:** The Tenant Department's lifecycle status **shall** be governed exclusively by the Tenant subscription status. The Tenant Department **shall** remain `Active` for the duration of an active Tenant subscription. No actor **shall** be permitted to transition the Tenant Department to `Inactive` or `Archived` through standard Department lifecycle operations. The Tenant Department transitions to `Archived` only upon Tenant subscription termination, as part of the platform's Tenant offboarding process.

---

## 4. Human Actor Membership Requirements

### 4.1 User Membership

- **REQ-MEM-001:** A User **shall** be assigned to exactly one Department at any point in time. Department membership is explicit and managed by an Administrator or a Department Lead of the target Department. There is no implicit or inheritance-based membership: assignment to a Department does **not** grant access to its parent Department or any of its sub-departments.
- **REQ-MEM-002:** A User **shall** only operate on Workflows and AI Teammate configurations within the single Department to which they are assigned.
- **REQ-MEM-003:** A User **shall not** be a member of more than one Department simultaneously. To reassign a User to a different Department, the current Department membership **shall** first be revoked and the new one assigned. This operation **may** be performed by an Administrator or by the Department Lead of the relevant Department. Historical records of prior memberships **shall** be preserved in the audit log.
- **REQ-MEM-004:** Authority to assign and revoke Department membership and RBAC roles is governed by the following:

  - **REQ-MEM-004a:** A User's Department membership **shall** be assignable and revocable by either: (a) an Administrator, or (b) the Department Lead of the relevant Department.

  - **REQ-MEM-004b:** RBAC actor category roles (User, Department Lead, Administrator) **shall** be assignable and revocable by an Administrator only. No Department Lead **shall** assign or revoke RBAC actor category roles.

  - **REQ-MEM-004c:** Department Lead designations **shall** be assignable and revocable by: (a) an Administrator (at Tenant level, unrestricted), or (b) a Department Lead **within their designation scope, including all sub-departments via automatic cascade authority** (see ALS-RP1-00018-REQ REQ-LEAD-003 and ALS-RP1-00016-REQ REQ-ACT-008).

  - **REQ-MEM-004d:** A Department Lead **shall not** assign or revoke RBAC privileges or Department Lead designations outside their designated scope. Tenant-level RBAC authority remains exclusively with the Administrator.
- **REQ-MEM-005:** When a User's Department membership is revoked, the Department Lead of the affected Department (or the Administrator if no Department Lead is designated) **shall** be notified.
- **REQ-MEM-006:** A User account **shall** be soft-deleted on deactivation. Historical Department membership records, Artifact lifecycle contributions, and audit entries **shall** be retained and remain queryable for compliance purposes.

### 4.2 Department Lead Designation

- **REQ-LEAD-000:** Only a human employee of the Tenant — that is, an actor who holds an active User or Administrator account within the Tenant — **shall** be eligible to receive a Department Lead designation. An AI Teammate **shall not** be designated as a Department Lead. Contractors, external collaborators, or any other principals who do not hold an active Tenant account **shall not** receive a Department Lead designation (see ALS-RP1-00016-REQ §2.3).

- **REQ-LEAD-001:** Department Lead designation **shall** be granted per Department by the following authorities:

  - **REQ-LEAD-001a:** An Administrator **may** grant Department Lead designation for any Department within the Tenant (at Tenant level, unrestricted scope).

  - **REQ-LEAD-001b:** A Department Lead **may** grant Department Lead designation within the Department(s) for which they hold a designation and all of that Department's sub-departments (automatically including all descendants to any depth via cascade authority). This grant authority applies across the full cascade scope without requiring a separate cascade-authority credential.

  - **REQ-LEAD-001c:** Each Department Lead designation record **shall** be scoped to exactly one `(actor_id, department_id)` pair and **shall** be independently grantable and revocable.

- **REQ-LEAD-002:** A single actor **may** hold Department Lead designation for multiple Departments simultaneously. Each designation is a discrete, independently managed record.

- **REQ-LEAD-003:** **Cascade Authority — Automatic and Without Exception:** Department Lead designation for a Department **shall** automatically confer full Department Lead authority over that Department and **all of its sub-departments to any depth**, without exception and without requiring separate designations. A Department Lead designated at any level holds complete authority over all descendants. When a Department Lead designation is revoked, cascade authority over all descendants **shall** be revoked immediately and concurrently.
- **REQ-LEAD-004:** Revoking a Department Lead designation **shall not** affect the actor's underlying User membership in that Department. Upon revocation, the actor's privileges within the Department revert to those of a standard User.
- **REQ-LEAD-005:** An Administrator who is also designated as a Department Lead for a given Department **shall** hold both sets of privileges within that Department: RBAC management authority (as Administrator) and Department Lead authority. The two designations are independent and either may be revoked without affecting the other.

### 4.3 Administrator Scope

- **REQ-ADMIN-001:** The Administrator designation **shall** be granted at the Tenant level and **shall not** be scoped per Department. An Administrator's RBAC management authority applies across all Departments within the Tenant.
- **REQ-ADMIN-002:** There **shall** be at least one Administrator per Tenant at all times. The platform **shall** prevent the removal or downgrade of the last Administrator account within a Tenant.
- **REQ-ADMIN-003:** The Administrator designation alone **shall** grant no privileges within a Department beyond those of a standard User. Any elevated authority within a Department requires a separate Department Lead designation for that Department.
- **REQ-ADMIN-004:** An Administrator **shall** have read access to platform-wide audit and compliance reports regardless of Department membership. This access **shall not** grant access to Workflows or operational resources within Departments to which the Administrator is not a member.

---

## 5. AI Teammate Assignment Requirements

### 5.1 Assignment Scope

- **REQ-AI-001:** An AI Teammate **shall** belong to exactly one Department at any point in time. This assignment is explicit and **not** inherited from the AI Teammate's Role blueprint, from the Tenant level, or from any parent-child Department relationship.
- **REQ-AI-002:** An AI Teammate **shall** only operate on Workflows within the single Department to which it is assigned. Access to Workflows or other resources in any other Department **shall** be prohibited regardless of the AI Teammate's role, experience level, or the triggering Workflow's scope.
- **REQ-AI-003:** AI Teammate Department assignment **shall** be manageable by an Administrator or a Department Lead of the target Department.
- **REQ-AI-004:** An AI Teammate **shall not** be assigned to more than one Department simultaneously. To reassign an AI Teammate to a different Department, the current assignment **shall** first be revoked and the new one created. Historical records of prior assignments **shall** be preserved in the audit log.

### 5.2 Assignment Management

- **REQ-AI-005:** AI Teammate Department assignment **shall** be independent of the AI Teammate's experience level (Junior / Intermediate / Senior / Custom). Experience level governs execution cost and capability access; it does not affect or expand Department scope.
- **REQ-AI-006:** When an AI Teammate's assignment to a Department is removed, all in-progress Workflow executions involving that AI Teammate within that Department **shall** be paused. The Department Lead (or Administrator if none is designated) **shall** be notified. The affected Workflows **shall not** resume until either the AI Teammate assignment is restored or a replacement AI Teammate with an active assignment to that Department is designated.

---

## 6. Actor-to-Department Binding

- **REQ-ROLE-001:** Every action performed by an actor on a **Workflow** within a Department **shall** be evaluated against both (a) the actor's platform-wide actor category and (b) their Department membership and any Department Lead designation held for that specific Department. Every action performed by an actor on an **Artifact or Review Sheet** shall be evaluated against (a) the actor's platform-wide actor category and persona assignment for that Artifact, and (b) the Artifact's sensitivity classification and the actor's position in the Department hierarchy relative to the Artifact's originating Department (see ALS-RP1-00019-REQ §2, §3, and §5). Department membership is not a prerequisite for Artifact or Review Sheet access.
- **REQ-ROLE-002:** An actor **shall not** perform any Workflow operation within a Department to which they are not a member, regardless of their actor category. Exception: Administrator read access to compliance and audit reports per REQ-ADMIN-004.
- **REQ-ROLE-003:** Actor category assignments (User, Department Lead, Administrator) **shall** be managed exclusively by Administrators. Department Lead designations **shall** be managed by an Administrator, a Department Lead of the target Department, or a Department Lead of any ancestor Department in the hierarchy up to and including the Tenant Department (see REQ-LEAD-001). No actor other than an Administrator **shall** create, modify, or revoke actor category assignments.

---

## 7. Department Operational Isolation Requirements

- **REQ-ISO-001:** Departments **shall** enforce strict isolation for operational resources. An actor **shall not** access, execute, or modify Workflows or AI Teammate configurations within a Department to which they are not a member. Access to Artifacts, Review Sheets, and other content resources is not governed by Department membership; it is governed exclusively by the Artifact's sensitivity classification and the requesting actor's position in the Department hierarchy relative to the Artifact's originating Department (see ALS-RP1-00019-REQ §2 and §5).
- **REQ-ISO-002:** Tenant isolation **shall** be enforced at the database layer via row-level security predicates on `tenant_id`. Cross-tenant data access **shall** be technically impossible at the database layer regardless of any application-layer configuration. Artifact access control within a Tenant is governed by sensitivity classification-based predicates (see ALS-RP1-00019-REQ §2 and §5), not by `department_id` membership predicates. Application-layer enforcement of classification-based access control **shall** be treated as a complementary control; the `tenant_id` RLS predicate is the primary database-layer isolation mechanism.
- **REQ-ISO-003:** Departments **shall not** share Workflow definitions or AI Teammate configurations except through Marketplace-published templates, which are Tenant-scoped by definition.
- **REQ-ISO-004:** The platform **shall** run a daily automated isolation scan to detect: (a) any unauthorized cross-tenant data access that bypasses the `tenant_id` row-level security predicates; and (b) any access to Artifacts that violates the sensitivity classification-based access control rules defined in ALS-RP1-00019-REQ §5. Any detected violation **shall** trigger an elevated-priority audit event and **shall** generate an immediate notification to the affected Tenant's Administrator(s).

---

## 8. Audit Requirements

Every Department structural event and membership change **shall** produce an immutable audit record co-committed with the triggering action via the Outbox Pattern. There are no silent operations on Department structure or membership.

- **REQ-DEPT-AUD-001:** Department created — **shall** capture: `department_id`, `tenant_id`, `parent_department_id` (nullable), `name`, `depth`, `path`, `creator_id`, `timestamp`.
- **REQ-DEPT-AUD-002:** Department updated (name or description changed) — **shall** capture: `department_id`, `actor_id`, `field_changed`, `before_value`, `after_value`, `timestamp`.
- **REQ-DEPT-AUD-003:** Department lifecycle state change — **shall** capture: `department_id`, `actor_id`, `from_state`, `to_state`, `justification`, `timestamp`.
- **REQ-DEPT-AUD-004:** Department re-parented — **shall** capture: `department_id`, `actor_id`, `old_parent_department_id`, `new_parent_department_id`, `old_path`, `new_path`, `old_depth`, `new_depth`, `affected_subtree_size`, `timestamp`.
- **REQ-DEPT-AUD-005:** User Department membership assigned — **shall** capture: `department_id`, `admin_id`, `user_id`, `timestamp`.
- **REQ-DEPT-AUD-006:** User Department membership revoked — **shall** capture: `department_id`, `admin_id`, `user_id`, `timestamp`.
- **REQ-DEPT-AUD-007:** Department Lead designation granted — **shall** capture: `department_id`, `granting_actor_id`, `granting_actor_category`, `target_actor_id`, `timestamp`.
- **REQ-DEPT-AUD-008:** Department Lead designation revoked — **shall** capture: `department_id`, `revoking_actor_id`, `revoking_actor_category`, `target_actor_id`, `timestamp`.
- **REQ-DEPT-AUD-009:** AI Teammate Department assignment created — **shall** capture: `department_id`, `actor_id`, `actor_category`, `ai_teammate_id`, `timestamp`.
- **REQ-DEPT-AUD-010:** AI Teammate Department assignment removed — **shall** capture: `department_id`, `actor_id`, `actor_category`, `ai_teammate_id`, `paused_workflow_execution_count`, `timestamp`.

---

## 9. Performance Requirements

| Requirement | Target |
|---|---|
| **REQ-DEPT-PERF-001** Department lineage path retrieval (full ancestor chain for a given Department) | P95 ≤ 50ms |
| **REQ-DEPT-PERF-002** Department membership check (is actor a member of Department X?) | P95 ≤ 20ms |
| **REQ-DEPT-PERF-003** Department Lead designation check (does actor hold Department Lead for Department X?) | P95 ≤ 20ms |
| **REQ-DEPT-PERF-004** List all Departments for a Tenant (full tree: Tenant Department + up to 10 levels of descendants) | P95 ≤ 200ms |
| **REQ-DEPT-PERF-005** List all members of a Department (Users and AI Teammates) | P95 ≤ 100ms |
| **REQ-DEPT-PERF-006** Department creation | P95 ≤ 500ms |
| **REQ-DEPT-PERF-007** Department lifecycle state change | P95 ≤ 500ms |
| **REQ-DEPT-PERF-008** Department Lead designation grant or revocation | P95 ≤ 500ms |
| **REQ-DEPT-PERF-009** Daily isolation scan completion (across all Departments in all active Tenants) | ≤ 4 hours elapsed wall-clock time |

---

## 10. Definitions

| Term | Definition |
|---|---|
| **Tenant** | The topmost organizational boundary of the Alongside platform. All Departments, Artifacts, Workflows, AI Teammates, and actors exist within exactly one Tenant. The Tenant is represented structurally as the **Tenant Department** — the single root of the Department hierarchy. |
| **Tenant Department** | The Department that represents the Tenant itself (the entire corporation) and forms the single root of the Department hierarchy. Has `parent_department_id = NULL`, `is_tenant_root = true`, and `depth = 0`. There is exactly one Tenant Department per Tenant. It is provisioned automatically at Tenant creation and cannot be created, deleted, or re-parented by any actor through normal Department operations. |
| **Department** | A logical, hierarchical node within the Tenant's Department tree. Every Department — including the Tenant Department — segments organizational structure, Workflow execution scope, and AI Teammate assignment. Artifacts belong to the Department that produced them. The Tenant Department is the root node; all others are its descendants. |
| **Sub-department** | Any Department that is not the Tenant Department (i.e., any Department with a non-null `parent_department_id`). A descendant node of the Tenant Department, at any nesting level from `depth = 1` to `depth = 10`. |
| **Department Lineage** | The ordered chain of ancestor Departments from a given sub-department up to and including the Tenant Department. Used for Department Lead authority chain resolution. The lineage of a direct child of the Tenant Department contains only the Tenant Department as its ancestor. |
| **Department Depth** | The level of a Department in the hierarchy, measured from the Tenant Department. The Tenant Department has `depth = 0`. Each additional level of nesting increments depth by 1. The maximum permitted depth for non-Tenant Departments is `depth = 10`. |
| **Department Path** | The ordered list of `department_id` values from the Tenant Department down to and including the Department itself. The Tenant Department's path contains only its own `department_id`. Maintained as a computed attribute for efficient lineage queries and subtree operations. |
| **User Membership** | An explicit assignment of a User to a Department, scoping their Workflow and AI Teammate configuration access to that Department. Managed by an Administrator or the Department Lead of the target Department. Not inherited across parent-child Department boundaries. |
| **Department Lead Designation** | A per-Department grant that confers elevated administrative authority on the designated actor within that Department and all of its sub-departments to any depth via automatic cascade authority. Granted by an Administrator or a Department Lead of any ancestor Department within scope. Independent, discrete, and revocable per Department. Cascade authority to all descendants is automatic and without exception. |
| **AI Teammate Assignment** | An explicit assignment of an AI Teammate to one or more Departments, scoping its data access to those Departments. Not inherited from Role blueprints, parent Departments, or the Tenant Department. |
| **HITL** | Human-in-the-Loop. See ALS-RP1-00016-REQ §5 for the authoritative definition. |
| **RBAC** | Role-Based Access Control. See ALS-RP1-00016-REQ §5 for the authoritative definition. |
| **Isolation Scan** | A daily automated scan that detects: (a) unauthorized cross-tenant data access by verifying that `tenant_id` row-level security predicates are in effect and have not been bypassed; and (b) unauthorized access to Artifacts that violates sensitivity classification-based access control rules. Department membership is not a criterion for this scan; artifact access violations are evaluated against classification rules. |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
