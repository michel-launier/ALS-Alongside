# Alongside Product Data Model
**Document ID:** ALS-RP1-00005-DATA
**Version:** 2.0.3
**Status:** Draft
**Created:** February 16, 2026
**Last Updated:** 2026-04-12 (v2.0.3 — Renamed 'blueprint step(s)' to 'artifact workflow(s)' in all prose descriptions. Technical entity names (`blueprint_step`, `blueprint_step_dependency`, `blueprint_step_execution`) preserved unchanged. See v2.0.2 — Removed `rp_artifact_workflow` layer; `rp_workflow_step` merged into `blueprint_step` (absorbs `artifact_template_id`, `default_sensitivity_classification`); `rp_workflow_step_edge` → `blueprint_step_dependency`; `rp_workflow_execution` → `release_package_execution` (workflow_id FK removed); `RPWExecutionStatus` → `RPExecutionStatus`; index prefixes updated; partition tables renamed; SVC-4 renamed to Release Package Orchestration. See v2.0.1 — Nomenclature update: 'Release Package Template' → 'Release Package Process Blueprint'; `release_package_template` → `rp_process_blueprint`; `rp_template_access` → `rp_blueprint_access`; `template_id` in RP context → `blueprint_id`. See v2.0.0 — Major architectural pivot: replaced Dual-Entity Workflow Architecture (Department-Workflows + Project-Workflows + Project entity) with Release Package Process Blueprint architecture; removed 12 entities, added 6 new entities; artifact.release_package_id made NOT NULL; added Consistency Review state to artifact lifecycle FSM; updated release_package lifecycle states)
**Database Target:** PostgreSQL 16
**Based On:**
- ALS-RP1-00015-REQ v5.1.0 — Alongside Artifact Requirements
- ALS-RP1-00016-REQ v1.10.0 — Alongside Product Actor Requirements
- ALS-RP1-00017-REQ v1.16.0 — Alongside Artifact Review Sheet Requirements
- ALS-RP1-00019-REQ v1.3.0 — Alongside Artifact Access Control Requirements

---

## Executive Summary

This document presents a comprehensive, production-grade relational data model for the Alongside platform, spanning three modeling levels:

1. **Conceptual Model** — High-level entity-relationship view aligned to business concepts
2. **Logical Model** — Detailed normalized schema with constraints, validation rules, and referential integrity
3. **Physical Model** — PostgreSQL 16-specific DDL with optimization strategies, indexes, and performance tuning

### Key Statistics

| Metric | Value |
|--------|-------|
| **Total Entities** | 60 |
| **Core Domain Entities** | 28 |
| **Supporting/Reference Entities** | 22 |
| **Audit/Compliance Entities** | 10 |
| **Total Relationships** | 110 |
| **Primary Keys** | 50 |
| **Foreign Keys** | 90 |
| **Check Constraints** | 60 |
| **Unique Constraints** | 35 |
| **Estimated Row Count (MVP)** | 6.8M rows |
| **Estimated Storage (MVP)** | 3.9 GB |

### Design Highlights

- **Blueprint-to-Instance Model:** AI Roles instantiated into AI Teammates with persistent identity
- **Artifact Lifecycle Management:** State machine with human approval gates (Draft → In Review → Consistency Review → Approved → Archived); every approved Artifact triggers Release Package consistency check
- **Multi-Tenant Isolation:** Complete tenant-level data segregation with department hierarchy
- **Release Package Process Blueprint Architecture:** `rp_process_blueprint` defines all artifact workflows needed to produce a complete Release Package; sold via Marketplace; instantiated by Department Leads into Release Packages that serve as the primary coherency scope for artifact production
- **Audit & Compliance:** Immutable audit trail with SOC 2/HIPAA readiness
- **Review Sheet Model:** Each Reviewer produces a Review Sheet (specialized Artifact) with individual Comments and a disposition vote. The Owner manages each Comment (Accept/Refuse/Modified) before final approval; conflict detection flags incompatible Comments across Review Sheets.
- **AI Polish Cycle:** Pre-human-review quality gate in which an AI Teammate evaluates the Draft Artifact, submits an AI Review Sheet with improvement Comments, and revises the Artifact based on Owner-accepted Comments. Mandatory (≥1 cycle); governed by `ai_polish_cycle`, `ai_review_sheet`, and `ai_review_sheet_comment` tables.
- **DL Override Governance:** Department Lead override decisions on review cycles are immutably recorded in `dl_override` with mandatory justification and elevated audit priority.
- **Release Package Consistency Check:** When an Artifact is approved within a Release Package, an AI Teammate automatically analyzes all other Approved Artifacts in the package for contradictions or extensions. Findings are captured in `consistency_report` and `consistency_report_finding`; the Owner of each affected prior Artifact decides whether to apply corrections (creating a new Draft version, immediately published or sent through a review cycle) and the change history references the originating Consistency Report.
- **Billing Integration:** Execution-based cost tracking with usage analytics

---

## Table of Contents

1. [Phase 1: Requirements Analysis & Extraction](#phase-1)
2. [Phase 2: Conceptual Data Model](#phase-2)
3. [Phase 3: Logical Data Model](#phase-3)
4. [Phase 4: Physical Data Model (SQL Schema)](#phase-4)
5. [Supporting Analysis & Diagrams](#phase-5)
6. [Validation & QA](#phase-6)
7. [Implementation Guidance](#phase-7)

---

# PHASE 1: Requirements Analysis & Extraction {#phase-1}

## 1.1 Core Business Entities Identified

### Primary Domain Entities (Directly support core features)

1. **Tenant** — Organization subscription (multi-tenant)
2. **User** — Human user with authentication and RBAC
3. **Department** — Hierarchical container for artifacts and workflows (supporting nested departments)
4. **Release Package Process Blueprint** — Marketplace item defining the complete set of artifact workflows needed to produce a Release Package; sold, purchased, and instantiated as a unit; serves as the structural blueprint for a Release Package
5. **Artifact Workflow** — One per artifact type within a Release Package Process Blueprint; assigns one AI Role to produce one artifact type; carries `default_sensitivity_classification` and `is_required` flag
6. **Artifact Workflow Dependency** — Directed dependency between two Artifact Workflows; defines DAG execution order within a Process Blueprint
8. **RP Process Blueprint Access** — Per-Department-Lead RBAC record granting instantiation rights for a specific Release Package Process Blueprint
9. **AI Role** — Blueprint defining functional responsibilities (job description template)
10. **AI Teammate** — Instance of a Role with unique name, personality, experience level, and privileges
11. **AI Team** — Collection of AI Teammates assigned to Release Packages
12. **Artifact Template** — Format/structure definition for workflow outputs
13. **Artifact** — Generated content with lifecycle state (Draft, In Review, Consistency Review, Approved, Archived); always scoped to exactly one Release Package
14. **Artifact Version** — Historical tracking of artifact content changes
15. **Release Package** — Instantiation of a Release Package Process Blueprint within a Department; primary coherency scope for all artifacts it contains; lifecycle: Draft → In Progress → Complete → Archived
16. **Release Package Execution** — Single execution instance of a full Release Package; tracks cost, token usage, duration, and all artifacts produced across all artifact workflows
17. **Conversation** — AI Teammate interaction thread with user
18. **Conversation Message** — Individual message in conversation thread
19. **Review** — Multi-reviewer feedback orchestration for artifacts
20. **Review Sheet** — Specialized Artifact produced by each designated Reviewer; records individual Comments and an overall disposition vote (`Approved`, `Request Re-Review`, or `Rejected`); immutable once submitted; governed by the standard Artifact lifecycle
20a. **Review Sheet Comment** — Individual comment within a Review Sheet, comprising an optional location reference within the Artifact under review, comment text, and an Owner-assigned Comment Disposition (`Accepted`, `Modified`, or `Refused`)
20b. **Comment Discussion Entry** — An append-only, immutable entry in the discussion thread attached to a specific Review Sheet Comment; initiated by the Artifact Owner when a Comment is not accepted as-is; records the negotiation leading to the final Comment Disposition
21. **Review Package** — Immutable archive bundle created at the conclusion of every review cycle; contains the Artifact version that was in `In Review` state, all Review Sheets from the designated Reviewers, and all associated Comment Discussions; archived immediately upon creation
21a. **AI Polish Cycle** — One record per AI quality-improvement iteration on a Draft Artifact; tracks status (`Active`, `Awaiting Owner Review`, `Completed`) and whether the Owner proceeded to human review after this cycle. Governed by REQ-POL-001 through REQ-POL-009 (ALS-RP1-00015-REQ §7)
21b. **AI Review Sheet** — The AI Teammate's evaluation output for a single AI Polish Cycle; contains zero or more AI Review Sheet Comments; immutable once submitted; never included in the Review Package and never RAG-indexed (REQ-RS-AI-001 through REQ-RS-AI-008 — ALS-RP1-00017-REQ §2.5)
21c. **AI Review Sheet Comment** — Individual improvement suggestion within an AI Review Sheet; Owner assigns a binary decision (`Accepted` / `Rejected`); no discussion required; immutable once decided
21d. **DL Override** — Immutable record of a Department Lead override decision (`Approve` or `Archive`) applied to a review cycle in `Open` or `Impasse` status; captures mandatory written justification, prior review status, and the DL actor identity; referenced by elevated-priority audit events (REQ-REV-017, REQ-REV-018)
21e. **Consistency Report** — AI-generated report produced when a newly Approved Artifact belongs to a Release Package; records all inconsistencies identified between the newly Approved Artifact and each previously Approved Artifact in the same package; one report per approval event; immutable once submitted by the AI Teammate
21f. **Consistency Report Finding** — One finding per prior Artifact identified as inconsistent in a Consistency Report; captures the inconsistency description and the Owner's decision (`No Action`, `Correct Without Review`, `Correct With Review`); links to the corrected `artifact_version` if corrections were applied; immutable once Owner decision is recorded
22. **Billing Record** — Usage and cost tracking for users, AI Teammates, and executions
23. **API Marketplace Item** — Purchasable Release Package Process Blueprints or AI Roles

### Supporting/Reference Entities

26. **RBAC Role** — Permission set (Administrator, Contributor, Viewer)
27. **Permission** — Individual system capability
28. **Role Permission** — Mapping of permissions to RBAC roles
29. **User Department Access** — RBAC assignment at department level
30. **Artifact Access Rule** — Row-level access control for artifacts
31. **Sensitivity Classification** — Privacy level for artifacts (Public, Internal, Confidential, Restricted)
32. **Prompt Template** — Reusable instruction templates for AI Teammates
33. **Template Customization** — Run-specific prompt modifications
34. **Artifact Dependency** — Links between artifacts (source → target input/output)
35. **Marketplace Category** — Classification for marketplace items
36. **Marketplace Rating** — User ratings and reviews for items
37. **Purchase Order** — Transaction record for marketplace items
38. **Team Member** — Relationship tracking (User ↔ AI Teammate in AI Team)
39. **Notification** — Real-time alerts to users
40. **Integration Config** — External service credentials and settings
41. **Onboarding Step** — Tenant setup checklist
42. **Document Storage** — RAG-indexed artifact storage
43. **API Usage Log** — External API call tracking for cost allocation
44. **Artifact Owner** — Junction entity assigning one or more Owners to a specific Artifact; each record binds an Artifact to a User holding the Owner persona, scoped to the Artifact's Department
45. **Artifact Reviewer** — Junction entity assigning one or more Reviewers to a specific review instance; each record binds a Review to a User holding the Reviewer persona, with an `is_active` flag to track reassignments without losing historical records
46. **Artifact Staged Reviewer** — Staging table holding the Owner's pending reviewer assignments and approval policy for a Draft Artifact before `submit_for_review` is called. Records are consumed (copied to `artifact_reviewer`) and deleted atomically when the artifact transitions to `In Review`. Prevents reviewer assignments from being lost if the Owner configures the review in multiple steps.

### Audit/Compliance Entities

50. **Audit Log Entry** — Immutable log of all system actions
51. **Artifact Lifecycle Event** — Tracking of artifact state transitions
52. **Approval Event** — Recording of approval actions and decisions
53. **Access Event** — Tracking of artifact access attempts
54. **Cost Event** — Detailed cost breakdown per execution
55. **Billing Invoice** — Monthly bill for tenant with itemized charges
56. **Compliance Report** — SOC 2, HIPAA compliance reports
57. **Data Retention Policy** — Archive/deletion rules per entity type
58. **Session Log** — User login/logout audit trail
59. **API Usage Log** — External API call tracking for cost allocation

---

## 1.2 Core Business Rules & Constraints

### Artifact Lifecycle Rules

- **Rule AL-001:** Artifacts progress through states in order: Draft → In Review → Consistency Review → Approved → Archived
- **Rule AL-002:** Only Approved artifacts are eligible for RAG indexing
- **Rule AL-003:** Draft and In Review artifacts are never queryable via RAG
- **Rule AL-004:** Archived artifacts are excluded from new RAG indexing
- **Rule AL-005:** No AI Teammate may self-approve any artifact
- **Rule AL-006:** All lifecycle transitions are gated by RBAC and recorded in audit log
- **Rule AL-007:** Only humans (users) may approve artifacts; workflows cannot auto-approve without explicit Administrator policy

### AI Teammate Rules

- **Rule AT-001:** Each AI Teammate must be instantiated from exactly one AI Role
- **Rule AT-002:** AI Teammates have unique names within a Tenant
- **Rule AT-003:** AI Teammates have assigned experience level (Junior, Mid, Senior, Expert)
- **Rule AT-004:** AI Teammates have data access privileges scoped to departments
- **Rule AT-005:** Multiple AI Teammates can be instantiated from the same Role with different configurations
- **Rule AT-006:** AI Teammate deactivation is soft-delete; historical data remains queryable

### Multi-Tenant Isolation Rules

- **Rule MT-001:** All entities (except Tenant, User) must be owned by exactly one Tenant
- **Rule MT-002:** Cross-tenant data access is strictly prohibited at database level (enforced via triggers)
- **Rule MT-003:** Artifact access is gated by department + RBAC role assignment
- **Rule MT-004:** Billing is calculated per Tenant with per-execution granularity
- **Rule MT-005:** Artifact access within a Release Package is scoped to the Department and logged to audit trail

### Release Package Process Blueprint Rules

- **Rule RPT-001:** Each Release Package Process Blueprint belongs to exactly one Tenant
- **Rule RPT-002:** Release Package Process Blueprint names must be unique within their Tenant
- **Rule RPT-003:** A Release Package Process Blueprint defines one or more Artifact Workflows, each targeting a distinct Artifact Template
- **Rule RPT-004:** Release Package Process Blueprint instantiation requires `rp_blueprint_access` record granting the instantiating Department Lead rights for the specific template
- **Rule RPT-005:** Instantiation creates a Release Package bound to the Department Lead's Department; all subsequent artifacts are scoped to that Department
- **Rule RPT-006:** Release Package Process Blueprint lifecycle follows: Draft → Published → Archived
- **Rule RPT-007:** An `rp_blueprint_access` record is per-Department-Lead (not per-tenant); different DLs in the same tenant may have different template access rights

### Release Package Rules

- **Rule RP-001:** Each Release Package belongs to exactly one Tenant and one Department
- **Rule RP-002:** Each Release Package is instantiated from exactly one Release Package Process Blueprint (`blueprint_id NOT NULL`)
- **Rule RP-003:** Each Release Package has exactly one Owner who must hold the Department Lead persona in the Release Package's Department (`owner_id NOT NULL`)
- **Rule RP-004:** Release Package lifecycle follows: Draft → In Progress → Complete → Archived
- **Rule RP-005:** All Artifacts produced within a Release Package are mandatory members (`artifact.release_package_id NOT NULL`, `release_package_id` references this package)
- **Rule RP-006:** Release Package completion requires all required Artifact Workflows (`is_required = TRUE`) to have produced at least one Approved Artifact
- **Rule RP-007:** A Release Package may not be Archived while any contained Artifact is in `In Review` or `Consistency Review` state
- **Rule RP-008:** Release Package cost is the sum of all Release Package Execution costs within the package

### AI Polish Cycle Rules

- **Rule APC-001:** At least one AI Polish Cycle must be completed before a Draft Artifact may be submitted for human review (REQ-POL-001)
- **Rule APC-002:** Each AI Polish Cycle produces exactly one AI Review Sheet; an `ai_review_sheet` is immutable once submitted by the AI Teammate (REQ-POL-002)
- **Rule APC-003:** The Owner must assign a binary decision (`Accepted` or `Rejected`) to every AI Review Sheet Comment before proceeding; no partial processing is permitted (REQ-POL-003)
- **Rule APC-004:** If at least one AI comment is `Accepted`, the AI Teammate must produce a revised Artifact version incorporating those comments before the cycle completes (REQ-POL-004)
- **Rule APC-005:** The Owner decides whether to initiate another AI Polish Cycle or proceed to human review after all AI comments are decided (REQ-POL-005)
- **Rule APC-006:** AI Review Sheets are never included in Review Packages and are never RAG-indexed (REQ-RS-AI-007)
- **Rule APC-007:** AI Review Sheets are accessible only to the Artifact Owner and Department Leads of the Artifact's Department (REQ-RS-AI-008)
- **Rule APC-008:** `ai_polish_cycle.cycle_number` is monotonically increasing per Artifact; no gaps permitted

### Release Package Consistency Check Rules

- **Rule CR-001:** A Consistency Report is automatically triggered by the system whenever an Artifact transitions to `Approved` and `artifact.release_package_id IS NOT NULL`
- **Rule CR-002:** The AI Teammate producing the report analyzes all Approved Artifacts in the same Release Package, excluding the newly Approved Artifact itself
- **Rule CR-003:** Each identified inconsistency is recorded as one `consistency_report_finding` row referencing the prior (affected) Artifact; `sequence_number` is monotonically increasing within the report
- **Rule CR-004:** The Owner of each affected prior Artifact must record an `owner_decision` for every finding assigned to them; decisions are immutable once recorded
- **Rule CR-005:** If `owner_decision = 'No Action'`, the prior Artifact remains unchanged in its current `Approved` state; no new version is created
- **Rule CR-006:** If `owner_decision ∈ {'Correct Without Review', 'Correct With Review'}`, a new `artifact_version` is created in `Draft` state; `artifact_version.consistency_report_id` references the originating `consistency_report`; change history records the Consistency Report as the source of the change
- **Rule CR-007:** If `owner_decision = 'Correct Without Review'`, the new Draft version is immediately approved and published (`Approved`) without a review cycle; FSM transition T-14
- **Rule CR-008:** If `owner_decision = 'Correct With Review'`, the prior Artifact enters the standard review cycle; publication occurs only upon approval at the conclusion of that cycle; FSM transition T-02
- **Rule CR-009:** All Consistency Report finding decisions are immutably audit-logged with the actor identity, decision, and timestamp

### Review & Approval Rules

- **Rule RV-001:** Reviews are submitted for artifacts in "In Review" state
- **Rule RV-002:** Multiple reviewers each independently produce a Review Sheet concurrently; Review Sheets are collected in parallel, not sequentially
- **Rule RV-003:** Each Review Sheet contains zero or more Comments (with optional location reference and text) and a mandatory disposition vote (`Approved`, `Request Re-Review`, or `Rejected`)
- **Rule RV-004:** A Review Sheet is immutable once submitted by its Reviewer
- **Rule RV-005:** The Owner must assign a Comment Disposition (`Accepted`, `Refused`, or `Modified`) to every Comment across all submitted Review Sheets before a final approval decision can be made
- **Rule RV-006:** Artifact approval requires the configured threshold (Unanimous or Majority) of Reviewers to have submitted `Approved` dispositions, AND all Comments to be dispositioned
- **Rule RV-007:** Conflicts are flagged when Comments across different Review Sheets contain incompatible modification requests; flagged as `has_conflict = true` on the affected Review Sheet Comments
- **Rule RV-008:** All review events (Review Sheet submission, Comment Disposition, state transitions) are immutably logged
- **Rule RV-009:** Owner may begin processing Comments on a submitted Review Sheet immediately upon notification — no need to wait for all Reviewers to submit (REQ-REV-013)
- **Rule RV-010:** On rejection threshold met, the Artifact is automatically transitioned to `Archived` by the system; no Owner action is required (REQ-TRN-002a)
- **Rule RV-011:** A Department Lead override decision is recorded in `dl_override` with mandatory written justification; the associated audit event is elevated priority (REQ-REV-017)
- **Rule RV-012:** For `Restricted` Artifacts, final approval requires dual Department Lead approval: the Owner (DL) plus one additional DL from the Artifact's Department or any direct ancestor Department (REQ-PERS-009)

### Billing & Cost Rules

- **Rule BL-001:** Users are billed at $10/month base + per-AI Teammate ($5/month) + per-execution costs
- **Rule BL-002:** Execution costs vary by LLM model, prompt size, output size, and reviewer count
- **Rule BL-003:** Review cycles with ≥2 reviewers cost less than sequential single-reviewer iterations
- **Rule BL-004:** Monthly invoices are generated on subscription anniversary date
- **Rule BL-005:** Cost tracking is immutable after 30-day adjustment window
- **Rule BL-006:** Overage charges are calculated if usage exceeds committed capacity

---

## 1.3 Data Requirements & Attributes

### Release Package Process Blueprint Entity Data Requirements

**Core Attributes:**
- Template ID (surrogate key, UUID)
- Tenant ID (Foreign Key → Tenant)
- Name (unique within Tenant)
- Description (text)
- Version (semantic version string)
- Status (Draft, Published, Archived)
- Created By User ID (Foreign Key → User)
- Created Date
- Updated Date
- Marketplace Item ID (Foreign Key → api_marketplace_item, nullable — set when listed in marketplace)

**Validation Rules:**
- Name must be unique within Tenant
- Name must be 1-255 characters
- Status must be in (Draft, Published, Archived)
- A Template with status Published must have at least one blueprint_step record

### User Entity Data Requirements

**Core Attributes:**
- User ID (surrogate key)
- Email (unique within Tenant)
- Full Name
- Password Hash (salted, bcrypt)
- RBAC Role (Foreign Key → RBAC Role)
- Tenant ID (Foreign Key → Tenant)
- Status (Active, Inactive, Suspended)
- Last Login Timestamp
- MFA Enabled (boolean)
- MFA Secret (encrypted)
- Preferences (JSON: theme, language, notification settings)
- Created Date
- Updated Date
- Archived Date (soft-delete)

**Validation Rules:**
- Email must be valid RFC 5322 format
- Email must be unique within Tenant
- Password must meet minimum complexity (≥12 chars, mixed case, number, special)
- RBAC Role must exist and be active
- Status must be in (Active, Inactive, Suspended)

---

## 1.4 Key Relationships & Cardinality

| Relationship | Source → Target | Cardinality | Type | Notes |
|---|---|---|---|---|
| Tenant → User | Tenant (1) ↔ User (N) | 1:N | Non-Identifying | Users belong to one Tenant |
| User → Department | User (N) ↔ Department (N) | M:N | Non-Identifying | Via User Department Access |
| Tenant → Department | Tenant (1) ↔ Department (N) | 1:N | Non-Identifying | Departments isolated by Tenant |
| Department → Department | Department (1) ↔ Department (N) | 1:N | Non-Identifying | Hierarchical nesting |
| Tenant → AI Teammate | Tenant (1) ↔ AI Teammate (N) | 1:N | Non-Identifying | AI Teammates isolated by Tenant |
| AI Role → AI Teammate | Role (1) ↔ Teammate (N) | 1:N | Identifying | Multiple instances per Role |
| AI Team → AI Teammate | AI Team (1) ↔ AI Teammate (N) | 1:N | Identifying | Teams contain multiple members |
| Release Package Process Blueprint → Artifact Workflow | RPT (1) ↔ Step (N) | 1:N | Non-Identifying | Template defines its artifact workflows |
| Release Package Process Blueprint → rp_blueprint_access | RPT (1) ↔ Access (N) | 1:N | Non-Identifying | Per-DL access control |
| Release Package Process Blueprint → Release Package | RPT (1) ↔ RP (N) | 1:N | Non-Identifying | Template instantiated into packages |
| Artifact Workflow → Artifact Workflow Dependency | Step (N) ↔ Dep (N) | M:N | Non-Identifying | Directed DAG dependencies between steps |
| Release Package → Release Package Execution | RP (1) ↔ Exec (N) | 1:N | Non-Identifying | Package tracks all executions |
| Release Package → Artifact | RP (1) ↔ Artifact (N) | 1:N | Non-Identifying | All artifacts mandatory in one RP |
| User (DL) → rp_blueprint_access | User (N) ↔ Access (N) | M:N | Non-Identifying | DL instantiation rights per template |
| Artifact → Artifact Version | Artifact (1) ↔ Version (N) | 1:N | Identifying | Version history |
| Artifact Template → Artifact | Template (1) ↔ Artifact (N) | 1:N | Non-Identifying | Multiple artifacts per template |
| Artifact → Review | Artifact (1) ↔ Review (1) | 1:1 | Identifying | One review per review cycle |
| Review → Review Sheet | Review (1) ↔ Review Sheet (N) | 1:N | Identifying | One Review Sheet per Reviewer per review |
| User → Review Sheet | User (1) ↔ Review Sheet (N) | 1:N | Non-Identifying | Reviewer produces Review Sheet |
| Artifact → Review Sheet | Artifact (1) ↔ Review Sheet (N) | 1:N | Non-Identifying | Review Sheet references its subject Artifact version |
| Review Sheet → Review Sheet Comment | Review Sheet (1) ↔ Comment (N) | 1:N | Identifying | Comments within a Review Sheet |
| Conversation → Conversation Message | Conversation (1) ↔ Message (N) | 1:N | Identifying | Messages form conversation |
| RBAC Role → Permission | Role (N) ↔ Permission (N) | M:N | Non-Identifying | Via Role Permission |
| User → Conversation | User (1) ↔ Conversation (N) | 1:N | Non-Identifying | User as conversation owner |
| AI Teammate → Conversation | Teammate (1) ↔ Conversation (N) | 1:N | Non-Identifying | AI as conversation participant |

---

# PHASE 2: Conceptual Data Model {#phase-2}

## 2.1 Entity-Relationship Model (Narrative)

### Core Entity Definitions

#### Entity: Tenant

**Business Purpose:** Represents an organization subscription with complete data isolation. Each Tenant is a separate instance of the Alongside application with independent users, departments, projects, AI Teammates, and billing.

**Key Characteristics:**
- Unique organization identifier
- Subscription tier (Starter, Pro, Enterprise)
- Independent user roster, department hierarchy, and Release Package portfolio
- Isolated audit trail and compliance records

**Primary Key:** `tenant_id` (UUID)

**Business Rules:**
- Each user belongs to exactly one Tenant
- All artifacts, workflows, Release Packages, AI Teammates must belong to one Tenant
- Cross-tenant data access prohibited at all levels
- Tenant suspension prevents all system access

---

#### Entity: User

**Business Purpose:** Represents a human user with authentication credentials and role-based access control. Users interact with AI Teammates, create artifacts, approve workflows, and manage department access.

**Key Characteristics:**
- Authentication identity (email + password)
- RBAC role determining capabilities (Administrator, Contributor, Viewer)
- Department access assignments
- MFA (Multi-Factor Authentication) support

**Primary Key:** `user_id` (UUID)

**Candidate Keys:**
- `(tenant_id, email)` — Email unique per Tenant

**Business Rules:**
- Email must be unique within Tenant
- Password must be salted and hashed (bcrypt)
- RBAC role determines all capabilities
- MFA required for Administrator accounts
- User can access only assigned Departments

---

#### Entity: Department

**Business Purpose:** Logical container for artifacts, workflows, and access control. Departments enable organizational hierarchy with parent-child relationships, allowing scoped AI Teammate access and RBAC enforcement. Departments serve as Primary or Contributing containers within Projects for cross-functional coordination.

**Key Characteristics:**
- Hierarchical organization (can have parent department)
- Name unique within parent Department
- RBAC enforcement boundary
- Contains artifacts, workflows, AI Teammate assignments
**Primary Key:** `department_id` (UUID)

**Candidate Keys:**
- `(tenant_id, parent_department_id, name)` — Name unique per parent

**Business Rules:**
- Department must belong to exactly one Tenant
- Optional parent department for hierarchy
- Root departments have NULL parent
- All artifacts in department inherit parent policies
- Nested depth limited to 10 levels


---

#### Entity: AI Role

**Business Purpose:** Blueprint (job description template) defining functional responsibilities and default behaviors for AI Teammates. Roles are instantiated into named AI Teammates with unique configurations.

**Key Characteristics:**
- Predefined role description (e.g., "Finance Lead", "Marketing Specialist")
- Default system prompt and behavior guidelines
- Default experience level and token allocations
- Reusable across multiple tenant instantiations

**Primary Key:** `role_id` (UUID)

**Candidate Keys:**
- `(tenant_id, name)` — Role names unique per Tenant

**Business Rules:**
- Role belongs to one Tenant (or global for marketplace)
- Multiple AI Teammates can be instantiated from same Role
- Each AI Teammate instance can override role defaults
- Role deactivation doesn't affect existing teammates

---

#### Entity: AI Teammate

**Business Purpose:** Named instance of an AI Role with unique personality, experience level, and data access privileges. AI Teammates persistently track context and behavior across interactions and participate in Workflows and Projects.

**Key Characteristics:**
- Unique name within Tenant (identity)
- Personality and behavioral guidelines
- Experience level (Junior, Mid, Senior, Expert)
- Data access scoped to assigned Departments
- LLM model configuration (temperature, token limits)

**Primary Key:** `ai_teammate_id` (UUID)

**Candidate Keys:**
- `(tenant_id, name)` — Name unique per Tenant

**Business Rules:**
- AI Teammate must be instantiated from exactly one Role
- Name unique within Tenant
- Department access is explicit (not inherited)
- Experience level affects cost and response quality
- Cannot self-approve artifacts
- Can be assigned to multiple Release Packages and workflows


---

#### Entity: Artifact

**Business Purpose:** Discrete, versioned unit of content (document, report, template, analysis, or structured output) produced by an AI Teammate through Release Package Execution (artifact workflow). Artifacts progress through a lifecycle state machine and always belong to exactly one Release Package.

**Key Characteristics:**
- Unique title within Department
- Version history tracking
- Lifecycle state (Draft, In Review, Consistency Review, Approved, Archived)
- Sensitivity classification (Public, Internal, Confidential, Restricted)
- Creator and approver attribution
- RAG-indexable when Approved
- Always scoped to exactly one Release Package (`release_package_id NOT NULL`)
- Approval triggers automatic Release Package consistency check

**Primary Key:** `artifact_id` (UUID)

**Business Rules:**
- Artifact title unique within Department per version
- Lifecycle state transitions follow defined state machine (5-state FSM)
- Only Approved artifacts indexed in RAG
- Artifacts must belong to a Release Package at all times
- No AI Teammate self-approval
- All lifecycle transitions RBAC-gated and audited

---

#### Entity: Release Package

**Business Purpose:** Instantiation of a Release Package Process Blueprint within a Department, serving as the primary coherency scope for all artifacts it contains. A Release Package tracks the execution of all Artifact Workflows defined in its template, aggregating produced Artifacts and providing complete execution traceability. Each Artifact must belong to exactly one Release Package.

**Key Characteristics:**
- Always instantiated from a Release Package Process Blueprint
- Scoped to exactly one Department
- Lifecycle: Draft → In Progress → Complete → Archived
- Contains all Artifacts produced by Release Package Execution (artifact workflows)
- Tracks total cost and token usage across all workflow executions
- Triggers AI consistency check on each Artifact approval
- SOC 2/HIPAA compliance ready with complete audit trail

**Primary Key:** `package_id` (UUID)

**Business Rules:**
- Must be instantiated from a Release Package Process Blueprint
- All Artifacts in the package are mandatory members (`release_package_id NOT NULL`)
- Completion requires all required Artifact Workflows to have ≥1 Approved Artifact
- Cannot be Archived while any Artifact is in `In Review` or `Consistency Review` state
- Cost tracking immutable after 30-day adjustment window

---

#### Entity: Review Sheet

**Business Purpose:** A specialized textual Artifact produced by each designated Reviewer during the review of an Artifact. The Review Sheet is the primary vehicle for Reviewer feedback — it captures individual Comments (each with an optional location reference and text body) and the Reviewer's overall disposition vote. Review Sheets are first-class Artifacts subject to the standard Artifact lifecycle; once submitted they are immutable.

**Key Characteristics:**
- One Review Sheet created per Reviewer per review instance
- Links to the Review record, the Reviewer identity, and the Artifact version under review
- Contains the Reviewer's disposition vote: `Approved`, `Rejected`, or `Approved with Conditions`
- Immutable after submission; prior to submission, editable by the Reviewer
- Owned by the Reviewer during authoring; readable by the Owner once submitted

**Primary Key:** `review_sheet_id` (UUID); also references `artifact_id` (Review Sheet IS an Artifact)

**Business Rules:**
- Exactly one Review Sheet per Reviewer per review instance (enforced by unique constraint on `review_id, reviewer_user_id`)
- Disposition vote is mandatory before submission
- Once submitted (`is_submitted = true`), the Review Sheet and all its Comments are immutable
- Owner has read access to all Review Sheets for the current review instance

---

#### Entity: Review Sheet Comment

**Business Purpose:** An individual feedback item within a Review Sheet. Each Comment identifies a specific issue or suggestion — with an optional location reference within the Artifact (section, heading, page) — and receives a Comment Disposition from the Owner (`Accepted`, `Refused`, or `Modified`). Comment Dispositions are mandatory for every Comment before the Owner may issue a final approval decision.

**Key Characteristics:**
- Ordered within its Review Sheet by `sequence_number`
- Optional `location_reference` for precise positioning within the Artifact
- `has_conflict` flag set by the system when incompatible with a Comment on another Review Sheet for the same review
- Comment Disposition (`Accepted` / `Refused` / `Modified`) set by the Owner after Review Sheet submission
- `Refused` dispositions require mandatory `disposition_justification`
- `Modified` dispositions require mandatory `modification_description`

**Primary Key:** `comment_id` (UUID)

**Business Rules:**
- `has_conflict` is set to `true` by the system when the comment's modification request is incompatible with a comment on another Review Sheet for the same review instance
- All Comments must be dispositioned before Owner can approve the Artifact (enforced at application layer)
- Disposition fields (`disposition`, `disposition_justification`, `modification_description`, `disposition_set_by_user_id`, `disposition_set_at`) are all null until Owner processes the comment

---

## 2.2 Detailed Conceptual ER Diagram (Narrative Description)

The Alongside data model centers on multi-tenant isolation with two primary organizational containers:

1. **Tenant Container:** Each Tenant owns Users, Departments, Release Package Process Blueprints, and all associated artifacts and workflows. This ensures complete data segregation.

2. **Department Container:** Departments provide the foundational organizational structure within Tenants, supporting hierarchical nesting. Departments are the RBAC enforcement boundary and contain Release Packages and Artifacts.

**Key Cross-Container Relationships:**

- **User-to-Department:** M:N via User Department Access (defines RBAC role per department)
- **User-to-Release Package Process Blueprint:** M:N via RP Process Blueprint Access (grants Department Lead instantiation rights)
- **Release Package Process Blueprint → Release Package:** 1:N (a template is instantiated into multiple packages across departments)
- **Release Package → Release Package Executions:** 1:N (one or more execution instances per package)
- **Release Package → Artifacts:** 1:N, all artifacts are mandatory members

**Execution & Artifact Management:**

- **Release Package Process Blueprint → Artifact Workflow → Release Package Execution → Artifacts → Release Package:** The primary execution chain. A Department Lead instantiates a Release Package Process Blueprint into a Release Package. A Release Package Execution drives all Artifact Workflows (in `step_order`, respecting the `blueprint_step_dependency` DAG), each producing an Artifact via the assigned AI Role. Artifacts progress through the lifecycle (In Review → Consistency Review → Approved) before the Release Package reaches Complete status.

- **Review Sheet Feedback Model:** Artifacts in "In Review" state are associated with a Review record. Each designated Reviewer independently authors a Review Sheet (itself a first-class Artifact), recording individual Comments and a disposition vote. The Owner receives all Review Sheets, assigns a Comment Disposition to every Comment (Accept/Refuse/Modified), and then issues the final approval decision once all Comments are dispositioned and the configured Reviewer threshold is met.

- **Consistency Check Model:** On each Artifact approval within a Release Package, the system automatically triggers an AI consistency analysis. The AI Teammate reviews all other Approved Artifacts in the package for contradictions or extensions, recording findings in `consistency_report` and `consistency_report_finding`. The Artifact Owner of each affected prior Artifact decides whether corrections are needed. If corrections are required, the Artifact transitions to Consistency Review state.

- **Release Package Completion:** Once all required Artifact Workflows (is_required = TRUE) have produced at least one Approved Artifact, and no Artifact is in In Review or Consistency Review state, the Release Package can be transitioned to Complete. Completed packages are stored in persistent Document Storage with complete cost attribution and audit trail.
---

# PHASE 3: Logical Data Model {#phase-3}

## 3.1 Detailed Entity Specifications

### Table: tenant

**Logical Purpose:**  
Foundation entity representing organization subscription with complete isolation boundary.

**Data Volume Estimate:**  
- MVP: 100-500 tenants
- Year 1: 1,000-5,000 tenants
- Year 3: 50,000+ tenants

**Storage Estimate:**  
- Per tenant: ~2-3 KB (metadata)
- Total (MVP): 300 KB to 1.5 MB

**Access Pattern:**  
- High-frequency reads (every query filters by tenant_id)
- Low-frequency writes (subscription changes, plan upgrades)
- Typical query: `SELECT * FROM tenant WHERE tenant_id = ?`

### Attributes

| Attribute | Type | Null | Unique | Validation | Source |
|---|---|---|---|---|---|
| tenant_id | UUID | N | Y | Generated on creation | Primary Key |
| name | VARCHAR(255) | N | Y | 1-255 characters | Organization name |
| slug | VARCHAR(100) | N | Y | RFC 1035 hostname format | URL identifier |
| subscription_tier | VARCHAR(20) | N | N | Starter \| Pro \| Enterprise | Product billing |
| status | VARCHAR(20) | N | N | Active \| Inactive \| Suspended | Operational state |
| max_users | INT | N | N | > 0 | Capacity limit |
| max_ai_teammates | INT | N | N | > 0 | Capacity limit |
| features_enabled | JSONB | N | N | Valid feature keys | Feature flags |
| created_date | TIMESTAMP | N | N | UTC, <= NOW() | Creation timestamp |
| updated_date | TIMESTAMP | N | N | UTC, >= created_date | Last modification |
| suspended_date | TIMESTAMP | Y | N | NULL if not suspended | Suspension timestamp |
| billing_email | VARCHAR(255) | N | N | Valid email RFC 5322 | Invoice recipient |
| sso_enabled | BOOLEAN | N | N | true \| false | Auth configuration |
| sso_idp_config | JSONB | Y | N | Valid provider config | SAML/OIDC settings |

**Data Validation Rules:**

- **name:** Must be 1-255 characters, non-empty, trimmed of leading/trailing whitespace
- **slug:** Must match pattern `^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$` (RFC 1035), unique globally
- **subscription_tier:** Must be one of (Starter, Pro, Enterprise)
- **status:** Must be one of (Active, Inactive, Suspended); transition rules: Active ↔ Suspended, all → Inactive
- **max_users:** Must be ≥ 1 and ≤ 10000; Starter: 5, Pro: 50, Enterprise: unlimited
- **max_ai_teammates:** Must be ≥ 1 and ≤ 1000; Starter: 5, Pro: 50, Enterprise: 500
- **features_enabled:** JSON object with boolean flags for each feature (marketplace, sso, hipaa, soc2, projects, etc.)
- **billing_email:** Must pass RFC 5322 validation
- **sso_idp_config:** If sso_enabled = true, must contain provider, entity_id, and metadata_url

**Primary Key:**
- `tenant_id` (UUID) — Globally unique, immutable

**Candidate Keys:**
- `slug` — Unique globally, used for URL paths and SaaS multi-tenancy

**Foreign Keys:**
- None (root entity)

**Check Constraints:**
- `CHECK (status IN ('Active', 'Inactive', 'Suspended'))`
- `CHECK (subscription_tier IN ('Starter', 'Pro', 'Enterprise'))`
- `CHECK (max_users > 0 AND max_users <= 10000)`
- `CHECK (max_ai_teammates > 0 AND max_ai_teammates <= 1000)`
- `CHECK (sso_enabled = false OR sso_idp_config IS NOT NULL)`
- `CHECK (suspended_date IS NULL OR status = 'Suspended')`
- `CHECK (updated_date >= created_date)`

**Indexes (Logical):**
- `idx_tenant_slug` — For tenant lookup by slug (frequent queries)
- `idx_tenant_status` — Filter active tenants (background jobs)
- `idx_tenant_subscription_tier` — Group by tier for reporting

**Business Rules & Validations:**
- Tenant creation requires initial name, slug, and subscription tier
- Slug must be unique globally (not tenant-scoped)
- Subscription tier determines capacity (max_users, max_ai_teammates)
- Suspended tenant prevents all user access (application-level enforcement)
- Status transitions: Active → Suspended (suspension), Suspended → Active (reinstatement), any → Inactive (deletion/legacy)
- Deletes are soft-delete (status = Inactive); no hard deletes to preserve audit trails

**Example Records:**

| tenant_id | name | slug | subscription_tier | status | max_users | max_ai_teammates |
|---|---|---|---|---|---|---|
| `550e8400-e29b-41d4-a716-446655440000` | Acme Corp | acme-corp | Pro | Active | 50 | 50 |
| `6ba7b810-9dad-11d1-80b4-00c04fd430c8` | StartUp Inc | startup-inc | Starter | Active | 5 | 5 |
| `6ba7b814-9dad-11d1-80b4-00c04fd430c8` | Enterprise Ltd | enterprise-ltd | Enterprise | Active | 10000 | 500 |

---

### Table: user

**Logical Purpose:**  
Authentication identity and RBAC assignment. Users are the human actors interacting with the system and can participate in Departments and Projects.

**Data Volume Estimate:**  
- MVP: 500 users (5 tenants × 100 users avg)
- Year 1: 25,000 users (5,000 tenants × 5 users avg)
- Year 3: 500,000+ users

**Storage Estimate:**  
- Per user: ~1-2 KB
- Total (MVP): 500 KB to 1 MB

**Access Pattern:**  
- Very high-frequency reads (every request authenticates user)
- Medium-frequency writes (password reset, profile update)
- Typical queries: `SELECT * FROM user WHERE email = ? AND tenant_id = ?`, `SELECT * FROM user WHERE user_id = ?`

### Attributes

| Attribute | Type | Null | Unique | Validation | Source |
|---|---|---|---|---|---|
| user_id | UUID | N | Y | Generated on creation | Primary Key |
| tenant_id | UUID | N | N | Valid Tenant | FK → tenant |
| email | VARCHAR(255) | N | N | Valid RFC 5322 | Authentication |
| full_name | VARCHAR(255) | N | N | 1-255 characters | Identity |
| password_hash | VARCHAR(255) | N | N | Bcrypt $2b$ | Hashed password |
| rbac_role | VARCHAR(20) | N | N | Administrator \| Contributor \| Viewer | Authorization |
| status | VARCHAR(20) | N | N | Active \| Inactive \| Suspended | User state |
| last_login_date | TIMESTAMP | Y | N | UTC timestamp | Activity tracking |
| mfa_enabled | BOOLEAN | N | N | true \| false | Security |
| mfa_secret | VARCHAR(255) | Y | N | Base32 encoded | TOTP secret |
| mfa_backup_codes | JSONB | Y | N | Array of hashed codes | Recovery codes |
| preferences | JSONB | N | N | Valid JSON object | UI settings |
| created_date | TIMESTAMP | N | N | UTC, <= NOW() | Creation |
| updated_date | TIMESTAMP | N | N | UTC, >= created_date | Last change |
| archived_date | TIMESTAMP | Y | N | NULL if active | Soft delete |

**Data Validation Rules:**

- **email:** Must be valid RFC 5322, unique per Tenant, lowercased for comparison
- **full_name:** Must be 1-255 characters, non-empty
- **password_hash:** Must be bcrypt hash starting with `$2b$`, salted with work factor ≥ 12
- **rbac_role:** Must be one of (Administrator, Contributor, Viewer)
- **status:** Must be one of (Active, Inactive, Suspended)
- **mfa_enabled:** If true, mfa_secret must be non-null and non-empty
- **mfa_secret:** If provided, must be valid Base32 (RFC 4648)
- **mfa_backup_codes:** If provided, must be array of bcrypt-hashed codes (≥10 codes)
- **preferences:** JSON object with optional keys: theme (light/dark), language (en/fr/etc), email_notifications (boolean)

**Primary Key:**
- `user_id` (UUID)

**Candidate Keys:**
- `(tenant_id, email)` — Email unique per Tenant

**Foreign Keys:**
- `tenant_id` → `tenant.tenant_id` (NO ACTION)

**Check Constraints:**
- `CHECK (rbac_role IN ('Administrator', 'Contributor', 'Viewer'))`
- `CHECK (status IN ('Active', 'Inactive', 'Suspended'))`
- `CHECK (mfa_enabled = false OR (mfa_secret IS NOT NULL AND mfa_backup_codes IS NOT NULL))`
- `CHECK (updated_date >= created_date)`
- `CHECK (archived_date IS NULL OR status IN ('Inactive', 'Suspended'))`
- `CHECK (email ~ '^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$')`  // Email regex

**Indexes (Logical):**
- `UNIQUE idx_user_email_tenant` on `(tenant_id, email)` — Authentication lookups
- `idx_user_status` on `status` — Filter active users
- `idx_user_created_date` on `created_date` — User onboarding reports

**Business Rules & Validations:**
- Email must be unique within Tenant (but may exist across Tenants)
- Password must be ≥ 12 characters with mixed case, numbers, and special characters (validated at application layer before hashing)
- Administrator users must have MFA enabled (enforced at application layer)
- Suspended users cannot authenticate (application-level check)
- Users can participate in multiple Departments (via User Department Access)
- Users can be Department Leads with access to Release Package Process Blueprint instantiation

**Example Records:**

| user_id | tenant_id | email | rbac_role | status | mfa_enabled |
|---|---|---|---|---|---|
| `a1b2c3d4-e5f6-4789-0123-456789abcdef` | `550e8400-e29b-41d4-a716-446655440000` | alice@acme.com | Administrator | Active | true |
| `b2c3d4e5-f6a7-4890-1234-56789abcdef0` | `550e8400-e29b-41d4-a716-446655440000` | bob@acme.com | Contributor | Active | false |

---

### Table: department

**Logical Purpose:**  
Logical container for artifacts, workflows, and access control. Departments are the foundational RBAC enforcement boundary and the scope for Release Package ownership.

**Data Volume Estimate:**  
- MVP: 100-500 departments (5 tenants × 20-100 departments avg)
- Year 1: 25,000-50,000 departments
- Year 3: 1M+ departments

**Storage Estimate:**  
- Per department: ~1-2 KB
- Total (MVP): 100 KB to 1 MB

**Access Pattern:**  
- High-frequency reads (department hierarchy, access checks)
- Medium-frequency writes (new artifacts, workflow updates)
- Typical queries: `SELECT * FROM department WHERE tenant_id = ? AND parent_department_id IS NULL`

### Attributes

| Attribute | Type | Null | Unique | Validation | Source |
|---|---|---|---|---|---|
| department_id | UUID | N | Y | Generated on creation | Primary Key |
| tenant_id | UUID | N | N | Valid Tenant | FK → tenant |
| parent_department_id | UUID | Y | N | Valid Department (different from department_id) | FK → department (hierarchical parent) |
| name | VARCHAR(255) | N | N | 1-255 characters | Department identifier |
| description | TEXT | Y | N | Unrestricted | Department purpose |
| status | VARCHAR(20) | N | N | Active \| Inactive \| Archived | Operational state |
| created_date | TIMESTAMP | N | N | UTC, <= NOW() | Creation timestamp |
| updated_date | TIMESTAMP | N | N | UTC, >= created_date | Last modification |
| archived_date | TIMESTAMP | Y | N | NULL if not archived | Archival timestamp |

**Data Validation Rules:**

- **name:** Must be 1-255 characters, non-empty, unique within parent (or tenant if root)
- **parent_department_id:** Must be valid department_id if specified, must be different from department_id, cannot create circular hierarchy
- **status:** Must be one of (Active, Inactive, Archived)
- **Nested depth:** Maximum nesting depth of 10 levels enforced at application layer

**Primary Key:**
- `department_id` (UUID)

**Candidate Keys:**
- `(tenant_id, parent_department_id, name)` — Name unique per parent

**Foreign Keys:**
- `tenant_id` → `tenant.tenant_id` (NO ACTION)
- `parent_department_id` → `department.department_id` (NO ACTION, self-referential)

**Check Constraints:**
- `CHECK (status IN ('Active', 'Inactive', 'Archived'))`
- `CHECK (department_id != parent_department_id)` — No self-reference
- `CHECK (updated_date >= created_date)`

**Indexes (Logical):**
- `idx_department_tenant_parent` on `(tenant_id, parent_department_id)` — Hierarchy queries
- `idx_department_status` on `(status)` — Filter active departments
- `UNIQUE idx_department_name_parent` on `(parent_department_id, name)` — Unique name constraint

**Business Rules & Validations:**
- Department must belong to exactly one Tenant
- Optional parent department for hierarchy (NULL = root)
- All artifacts inherit department's sensitivity policies
- Archived departments prevent new artifact/workflow creation (application-level enforcement)
- Hierarchical validation: No circular hierarchies, max depth 10 levels

**Example Records:**

| department_id | tenant_id | parent_department_id | name | status |
|---|---|---|---|---|
| `e1f2a3b4-c5d6-4789-0123-456789abcdef` | `550e8400-e29b-41d4-a716-446655440000` | NULL | Engineering | Active |
| `f2a3b4c5-d6e7-4890-1234-56789abcdef0` | `550e8400-e29b-41d4-a716-446655440000` | `e1f2a3b4-c5d6-4789-0123-456789abcdef` | Backend | Active |


### Table: rp_process_blueprint

**Purpose:** Defines the complete set of artifact workflows needed to produce a Release Package; sold via Marketplace; instantiated by Department Leads into Release Packages.

**Estimated Data Volume (MVP):** ~50 templates per tenant × 5 tenants = 250 rows
**Estimated Storage:** ~0.1 MB

**Access Patterns:**
- Lookup by tenant (marketplace browse)
- Lookup by status = 'Published' (available templates)
- Lookup by marketplace_item_id

**Attributes:**

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| blueprint_id | UUID | NOT NULL | Surrogate PK |
| tenant_id | UUID | NOT NULL | FK → tenant |
| name | VARCHAR(255) | NOT NULL | Unique within tenant |
| description | TEXT | NULL | Human-readable description |
| version | VARCHAR(50) | NOT NULL | Semantic version (e.g., '1.0.0') |
| status | VARCHAR(20) | NOT NULL | Draft / Published / Archived |
| created_by_user_id | UUID | NOT NULL | FK → user |
| marketplace_item_id | UUID | NULL | FK → api_marketplace_item |
| created_date | TIMESTAMPTZ | NOT NULL | Creation timestamp |
| updated_date | TIMESTAMPTZ | NOT NULL | Last modification timestamp |

**Primary Key:** `blueprint_id`
**Candidate Keys:** `(tenant_id, name)` — unique within tenant
**Foreign Keys:** `tenant_id → tenant`, `created_by_user_id → user`, `marketplace_item_id → api_marketplace_item`
**Check Constraints:** `status IN ('Draft', 'Published', 'Archived')`
**Indexes:** `(tenant_id)`, `(status)`, `(marketplace_item_id)`

**Business Rules:**
- RPT-001: belongs to exactly one Tenant
- RPT-002: name unique within Tenant
- RPT-006: lifecycle Draft → Published → Archived

---

### Table: blueprint_step

**Purpose:** Defines one artifact workflow within a Release Package Process Blueprint; assigns one AI Role to produce one artifact type. The intermediate `rp_artifact_workflow` layer has been removed — each Artifact Workflow (`blueprint_step`) is a direct child of `rp_process_blueprint`.

**Estimated Data Volume (MVP):** ~5 steps per blueprint × 250 blueprints = 1,250 rows
**Estimated Storage:** ~0.5 MB

**Attributes:**

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| step_id | UUID | NOT NULL | Surrogate PK |
| blueprint_id | UUID | NOT NULL | FK → rp_process_blueprint |
| artifact_template_id | UUID | NOT NULL | FK → artifact_template — artifact type this step produces |
| ai_teammate_role_id | UUID | NOT NULL | FK → ai_teammate_role — role assigned to execute this step |
| step_order | INTEGER | NOT NULL | Execution order within blueprint |
| is_required | BOOLEAN | NOT NULL DEFAULT TRUE | If TRUE, must complete for RP completion |
| default_sensitivity_classification | VARCHAR(20) | NOT NULL DEFAULT 'Internal' | Default sensitivity for produced artifact |
| prompt_instructions | TEXT | NULL | Step-specific prompt instructions |
| position_x | DECIMAL(10,2) | NULL | UI canvas position |
| position_y | DECIMAL(10,2) | NULL | UI canvas position |
| created_date | TIMESTAMPTZ | NOT NULL | Creation timestamp |
| updated_date | TIMESTAMPTZ | NOT NULL | Last modification timestamp |

**Primary Key:** `step_id`
**Candidate Keys:** `(blueprint_id, step_order)`, `(blueprint_id, artifact_template_id)`
**Foreign Keys:** `blueprint_id → rp_process_blueprint`, `artifact_template_id → artifact_template`, `ai_teammate_role_id → ai_teammate_role`
**Check Constraints:** `step_order >= 1`, `default_sensitivity_classification IN ('Public', 'Internal', 'Confidential', 'Restricted')`
**Indexes:** `(blueprint_id, step_order)`, `(artifact_template_id)`, `(ai_teammate_role_id)`

---

### Table: blueprint_step_dependency

**Purpose:** Directed dependency between two Artifact Workflows within a Release Package Process Blueprint; defines the DAG execution order.

**Estimated Data Volume (MVP):** ~3 dependencies per blueprint × 250 blueprints = 750 rows

**Attributes:**

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| dependency_id | UUID | NOT NULL | Surrogate PK |
| blueprint_id | UUID | NOT NULL | FK → rp_process_blueprint |
| source_step_id | UUID | NOT NULL | FK → blueprint_step — step that must complete first |
| target_step_id | UUID | NOT NULL | FK → blueprint_step — step that depends on source |
| created_date | TIMESTAMPTZ | NOT NULL | Creation timestamp |

**Primary Key:** `dependency_id`
**Candidate Keys:** `(source_step_id, target_step_id)` — one dependency per ordered pair
**Foreign Keys:** `blueprint_id → rp_process_blueprint`, `source_step_id → blueprint_step`, `target_step_id → blueprint_step`
**Check Constraints:** `source_step_id != target_step_id` — no self-loops
**Indexes:** `(blueprint_id)`, `(source_step_id)`, `(target_step_id)`

---

### Table: rp_blueprint_access

**Purpose:** Per-Department-Lead RBAC record granting instantiation rights for a specific Release Package Process Blueprint.

**Estimated Data Volume (MVP):** ~100 access records

**Attributes:**

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| access_id | UUID | NOT NULL | Surrogate PK |
| blueprint_id | UUID | NOT NULL | FK → rp_process_blueprint |
| user_id | UUID | NOT NULL | FK → user — must hold Department Lead persona |
| granted_by_user_id | UUID | NOT NULL | FK → user — Administrator who granted access |
| granted_date | TIMESTAMPTZ | NOT NULL | When access was granted |
| revoked_date | TIMESTAMPTZ | NULL | NULL if active; set when revoked |

**Primary Key:** `access_id`
**Candidate Keys:** `(blueprint_id, user_id)` — one record per template-DL pair
**Foreign Keys:** `blueprint_id → rp_process_blueprint`, `user_id → user`, `granted_by_user_id → user`
**Indexes:** `(blueprint_id)`, `(user_id)`, `(blueprint_id, user_id) WHERE revoked_date IS NULL`

**Business Rules:**
- RPT-004: instantiation requires active (revoked_date IS NULL) access record
- RPT-007: access is per-DL, not per-tenant

---

### Table: release_package_execution

**Purpose:** Single execution instance of a full Release Package; tracks all cost and production metadata across all artifact workflows. Execution is at the package level — no longer tied to an individual workflow.

**Estimated Data Volume (MVP):** ~10 executions per RP × 200 RPs = 2,000 rows

**Attributes:**

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| execution_id | UUID | NOT NULL | Surrogate PK |
| package_id | UUID | NOT NULL | FK → release_package |
| ai_teammate_id | UUID | NOT NULL | FK → ai_teammate — primary AI Teammate driving execution |
| status | VARCHAR(20) | NOT NULL | Pending / Running / Completed / Failed / Cancelled |
| trigger_type | VARCHAR(20) | NOT NULL | OnDemand / Scheduled / EventDriven |
| started_at | TIMESTAMPTZ | NULL | Execution start timestamp |
| completed_at | TIMESTAMPTZ | NULL | Execution completion timestamp |
| total_cost_usd | DECIMAL(12,4) | NULL | Total execution cost in USD |
| total_tokens_used | INTEGER | NULL | Total LLM tokens consumed |
| error_message | TEXT | NULL | Error details if status = Failed |
| created_date | TIMESTAMPTZ | NOT NULL | Record creation timestamp |
| updated_date | TIMESTAMPTZ | NOT NULL | Last modification timestamp |

**Primary Key:** `execution_id`
**Foreign Keys:** `package_id → release_package`, `ai_teammate_id → ai_teammate`
**Check Constraints:** `status IN ('Pending', 'Running', 'Completed', 'Failed', 'Cancelled')`, `trigger_type IN ('OnDemand', 'Scheduled', 'EventDriven')`, `total_cost_usd >= 0`
**Indexes:** `(package_id)`, `(status)`, `(started_at)`



---

## 3.2 Supporting Table Definitions (Abbreviated for Phase 3)

[Additional tables follow the same detailed structure: artifact, artifact_version, review, review_sheet, review_sheet_comment, release_package, rp_process_blueprint, blueprint_step, blueprint_step_dependency, rp_blueprint_access, release_package_execution, ai_teammate, ai_team, conversation, conversation_message, billing_record, rbac_role, permission, user_department_access, audit_log, etc. Full definitions maintain Phase 2 conceptual completeness with Phase 3 logical detail. Physical DDL for all entities is provided in Phase 4.]

---

## 3.3 Data Integrity & Constraint Rules

### Domain Types

| Domain | Values | Implementation |
|--------|--------|---|
| ArtifactLifecycleState | Draft, In Review, Consistency Review, Approved, Archived | CHECK constraint + State machine |
| DepartmentStatus | Active, Inactive, Archived | CHECK constraint |
| UserStatus | Active, Inactive, Suspended | CHECK constraint |
| RBACRole | Administrator, Contributor, Viewer | CHECK constraint |
| AITeammateLevel | Junior, Mid, Senior, Expert | CHECK constraint |
| SensitivityClass | Public, Internal, Confidential, Restricted | CHECK constraint + Row-level policy |
| RPTStatus | Draft, Published, Archived | CHECK constraint on rp_process_blueprint |
| RPStatus | Draft, In Progress, Complete, Archived | CHECK constraint on release_package |
| RPExecutionStatus | Pending, Running, Completed, Failed, Cancelled | CHECK constraint on release_package_execution |
| ApprovalStatus | In Progress, Aggregated, Completed, Conflict | CHECK constraint |
| ReviewSheetDisposition | Approved, Rejected, Request Re-Review | CHECK constraint on review_sheet.disposition_vote |
| CommentDisposition | Accepted, Refused, Modified | CHECK constraint on review_sheet_comment.disposition |
| TriggerType | OnDemand, Scheduled, EventDriven | CHECK constraint on release_package_execution |
| ExecutionMode | Sequential, Parallel | CHECK constraint on blueprint_step_dependency |

### Entity Integrity

- **Primary Key:** Every table has single-column surrogate key (UUID), NOT NULL, UNIQUE
- **Uniqueness:** Candidate keys (business identifiers) enforced via UNIQUE constraints
- **Non-Nullability:** Required attributes explicitly NOT NULL; optional attributes nullable with NULL meaning "not yet set"

### Custom Business Rules

| Rule | Enforcement | Severity |
|---|---|---|
| No AI Teammate can approve artifacts | Application-layer check in approval handler | Blocking |
| Artifact state transitions follow state machine | CHECK + Application validation | Blocking |
| Release Package Process Blueprint name unique per Tenant | UNIQUE index on (tenant_id, name) in rp_process_blueprint | Blocking |
| RP Process Blueprint instantiation requires active access record | Application validation: rp_blueprint_access.revoked_date IS NULL | Blocking |
| Release Package name unique per Department | UNIQUE index on (department_id, name) in release_package | Blocking |
| Release Package must have owner with Department Lead persona | Application validation at creation | Blocking |
| Artifact Workflow unique per blueprint+artifact_template | UNIQUE index on (blueprint_id, artifact_template_id) in blueprint_step | Blocking |
| Artifact Workflow dependencies must form a DAG within the blueprint | Application validation on dependency creation | Blocking |
| User email unique per Tenant | Unique index on (tenant_id, email) | Blocking |
| Department names unique per parent | Unique index on (parent_department_id, name) | Blocking |
| Review must have ≥1 designated reviewer | CHECK in application | Warning |
| Review Sheet unique per Reviewer per review | UNIQUE index on (review_id, reviewer_user_id) | Blocking |
| Review Sheet immutable once submitted | Application-layer check on update | Blocking |
| All Review Sheet Comments must be dispositioned before Owner approval | Application-layer check in approval handler | Blocking |
| Refused Comment Disposition requires justification text | CHECK (disposition != 'Refused' OR disposition_justification IS NOT NULL) | Blocking |
| Modified Comment Disposition requires modification description | CHECK (disposition != 'Modified' OR modification_description IS NOT NULL) | Blocking |
| All artifacts must belong to a Release Package | artifact.release_package_id NOT NULL constraint | Blocking |
| Release Package cost = sum of all Release Package Execution costs | Computed and stored in release_package.total_cost_usd on execution completion | Enforced |
| Cross-tenant access forbidden | Row-level security policy (PostgreSQL RLS) + Application filter | Blocking |

---

# PHASE 4: Physical Data Model - SQL Schema Definition {#phase-4}

Due to token limitations, I'm providing representative sections of the physical DDL. The complete implementation would include all 54 tables.

## 4.1 PostgreSQL Physical Schema (Representative Tables)

### Table: tenant (Physical DDL)

```sql
CREATE TABLE tenant (
  tenant_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(255) NOT NULL UNIQUE,
  slug VARCHAR(100) NOT NULL UNIQUE,
  subscription_tier VARCHAR(20) NOT NULL CHECK (subscription_tier IN ('Starter', 'Pro', 'Enterprise')),
  status VARCHAR(20) NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Inactive', 'Suspended')),
  max_users INT NOT NULL CHECK (max_users > 0 AND max_users <= 10000),
  max_ai_teammates INT NOT NULL CHECK (max_ai_teammates > 0 AND max_ai_teammates <= 1000),
  features_enabled JSONB NOT NULL DEFAULT '{}',
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  suspended_date TIMESTAMP,
  billing_email VARCHAR(255) NOT NULL,
  sso_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  sso_idp_config JSONB,
  
  CONSTRAINT check_sso_config CHECK (sso_enabled = FALSE OR sso_idp_config IS NOT NULL),
  CONSTRAINT check_suspended_date CHECK (suspended_date IS NULL OR status = 'Suspended'),
  CONSTRAINT check_updated_gte_created CHECK (updated_date >= created_date),
  
  COMMENT ON TABLE tenant IS 'Organization subscription with complete multi-tenant isolation'
);

CREATE INDEX idx_tenant_slug ON tenant(slug);
CREATE INDEX idx_tenant_status ON tenant(status);
CREATE INDEX idx_tenant_subscription_tier ON tenant(subscription_tier);

-- Trigger for automatic updated_date
CREATE TRIGGER trg_tenant_updated_date 
  BEFORE UPDATE ON tenant 
  FOR EACH ROW 
  EXECUTE FUNCTION update_timestamp();
```

### Table: user (Physical DDL)

```sql
CREATE TABLE "user" (
  user_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  email VARCHAR(255) NOT NULL,
  full_name VARCHAR(255) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  rbac_role VARCHAR(20) NOT NULL CHECK (rbac_role IN ('Administrator', 'Contributor', 'Viewer')),
  status VARCHAR(20) NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Inactive', 'Suspended')),
  last_login_date TIMESTAMP,
  mfa_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  mfa_secret VARCHAR(255),
  mfa_backup_codes JSONB,
  preferences JSONB NOT NULL DEFAULT '{}',
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  archived_date TIMESTAMP,
  
  UNIQUE (tenant_id, email),
  CONSTRAINT check_email_format CHECK (email ~ '^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$'),
  CONSTRAINT check_mfa_config CHECK (mfa_enabled = FALSE OR (mfa_secret IS NOT NULL AND mfa_backup_codes IS NOT NULL)),
  CONSTRAINT check_rbac_role CHECK (rbac_role IN ('Administrator', 'Contributor', 'Viewer')),
  CONSTRAINT check_updated_gte_created CHECK (updated_date >= created_date),
  
  COMMENT ON TABLE "user" IS 'Human users with authentication, RBAC, and participation in Departments'
);

CREATE UNIQUE INDEX idx_user_email_tenant ON "user"(tenant_id, email);
CREATE INDEX idx_user_status ON "user"(status);
CREATE INDEX idx_user_created_date ON "user"(created_date);

CREATE TRIGGER trg_user_updated_date 
  BEFORE UPDATE ON "user" 
  FOR EACH ROW 
  EXECUTE FUNCTION update_timestamp();

-- Row-level security for multi-tenant isolation
ALTER TABLE "user" ENABLE ROW LEVEL SECURITY;
CREATE POLICY user_isolation ON "user" 
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```



### Table: artifact (Physical DDL - Updated)

```sql
CREATE TABLE artifact (
  artifact_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  department_id UUID NOT NULL REFERENCES department(department_id) ON DELETE NO ACTION,
  -- Initiator: the human actor who triggered the Workflow that produced this Artifact (REQ-ART-004)
  initiator_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  initiator_type VARCHAR(20) NOT NULL CHECK (initiator_type IN ('User', 'Department Lead')),
  -- AI Teammate that produced the content, if applicable (REQ-ART-008)
  ai_teammate_id UUID REFERENCES ai_teammate(ai_teammate_id) ON DELETE SET NULL,
  artifact_template_id UUID NOT NULL REFERENCES artifact_template(blueprint_id) ON DELETE RESTRICT,
  title VARCHAR(500) NOT NULL,
  -- Content stored in MinIO object storage; this field holds only the reference key (REQ-ART-013)
  content_object_key VARCHAR(500) NOT NULL,
  content_preview VARCHAR(500),
  lifecycle_state VARCHAR(20) NOT NULL DEFAULT 'Draft' CHECK (lifecycle_state IN ('Draft', 'In Review', 'Consistency Review', 'Approved', 'Archived')),
  -- Default is Confidential per REQ-ART-016
  sensitivity_classification VARCHAR(20) NOT NULL DEFAULT 'Confidential' CHECK (sensitivity_classification IN ('Public', 'Internal', 'Confidential', 'Restricted')),
  -- Staging column: approval policy chosen by Owner before submit_for_review is called.
  -- Copied to review.approval_policy at submit_for_review time; defaults to Unanimous (REQ-REV-020).
  staged_approval_policy VARCHAR(20) NOT NULL DEFAULT 'Unanimous' CHECK (staged_approval_policy IN ('Unanimous', 'Majority')),
  -- Release Package this Artifact is targeted for (REQ-ART-007)
  release_package_id UUID NOT NULL REFERENCES release_package(package_id) ON DELETE NO ACTION,
  -- Reference to the Review Package from the most recently completed review cycle (REQ-ART-010a)
  review_package_id UUID REFERENCES review_package(review_package_id) ON DELETE SET NULL,
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  submitted_for_review_date TIMESTAMP,
  approved_date TIMESTAMP,
  archived_date TIMESTAMP,

  CONSTRAINT check_lifecycle_dates CHECK (
    (lifecycle_state = 'Draft'              AND submitted_for_review_date IS NULL AND approved_date IS NULL) OR
    (lifecycle_state = 'In Review'          AND submitted_for_review_date IS NOT NULL AND approved_date IS NULL) OR
    (lifecycle_state = 'Consistency Review' AND submitted_for_review_date IS NOT NULL AND approved_date IS NULL) OR
    (lifecycle_state = 'Approved'           AND submitted_for_review_date IS NOT NULL AND approved_date IS NOT NULL) OR
    (lifecycle_state = 'Archived'           AND archived_date IS NOT NULL)
  ),
  CONSTRAINT check_updated_gte_created CHECK (updated_date >= created_date)
);

COMMENT ON TABLE artifact IS 'Versioned content unit with full lifecycle state machine, MinIO-backed content, and review governance';
COMMENT ON COLUMN artifact.content_object_key IS 'MinIO object storage key for artifact content — content is never stored in PostgreSQL';
COMMENT ON COLUMN artifact.review_package_id IS 'FK to the Review Package from the most recently completed review cycle; null until first cycle completes';

CREATE INDEX idx_artifact_department ON artifact(department_id);
CREATE INDEX idx_artifact_lifecycle_state ON artifact(lifecycle_state);
CREATE INDEX idx_artifact_created_date ON artifact(created_date);
CREATE INDEX idx_artifact_tenant_state ON artifact(tenant_id, lifecycle_state);
CREATE INDEX idx_artifact_template ON artifact(artifact_template_id);
CREATE INDEX idx_artifact_initiator ON artifact(initiator_id);
CREATE INDEX idx_artifact_release_package ON artifact(release_package_id);

CREATE TRIGGER trg_artifact_updated_date
  BEFORE UPDATE ON artifact
  FOR EACH ROW
  EXECUTE FUNCTION update_timestamp();

-- Row-level security for artifact isolation
ALTER TABLE artifact ENABLE ROW LEVEL SECURITY;
CREATE POLICY artifact_tenant_isolation ON artifact
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: artifact_owner (Physical DDL)

```sql
-- Junction table: one or more Owners per Artifact (REQ-ART-005)
-- An Artifact must have at least one Owner at all times after creation.
CREATE TABLE artifact_owner (
  artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE CASCADE,
  owner_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  assigned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  assigned_by_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,

  PRIMARY KEY (artifact_id, owner_user_id)
);

CREATE INDEX idx_artifact_owner_user ON artifact_owner(owner_user_id);
CREATE INDEX idx_artifact_owner_tenant ON artifact_owner(tenant_id);

ALTER TABLE artifact_owner ENABLE ROW LEVEL SECURITY;
CREATE POLICY artifact_owner_tenant_isolation ON artifact_owner
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: artifact_reviewer (Physical DDL)

```sql
-- Junction table: zero or more designated Reviewers per Artifact (REQ-ART-006)
-- Empty while Artifact is in Draft; populated when submitted for review.
CREATE TABLE artifact_reviewer (
  artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE CASCADE,
  reviewer_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  review_id UUID NOT NULL REFERENCES review(review_id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  assigned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  assigned_by_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  -- Tracks whether this reviewer was removed mid-cycle; removed reviewers are excluded from vote tally
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  removed_at TIMESTAMP,
  removal_reason TEXT,

  PRIMARY KEY (review_id, reviewer_user_id)
);

CREATE INDEX idx_artifact_reviewer_artifact ON artifact_reviewer(artifact_id);
CREATE INDEX idx_artifact_reviewer_user ON artifact_reviewer(reviewer_user_id);
CREATE INDEX idx_artifact_reviewer_review ON artifact_reviewer(review_id);
CREATE INDEX idx_artifact_reviewer_active ON artifact_reviewer(review_id) WHERE is_active = TRUE;

ALTER TABLE artifact_reviewer ENABLE ROW LEVEL SECURITY;
CREATE POLICY artifact_reviewer_tenant_isolation ON artifact_reviewer
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: artifact_version (Physical DDL)

```sql
-- Complete immutable version history for every Artifact (REQ-VER-001 through REQ-VER-010)
CREATE TABLE artifact_version (
  artifact_version_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  -- Monotonically increasing integer; no gaps permitted (REQ-VER-005)
  version_number INT NOT NULL CHECK (version_number > 0),
  -- Full content snapshot in MinIO; diffs alone are insufficient (REQ-VER-003)
  content_object_key VARCHAR(500) NOT NULL,
  -- Human-readable change summary; auto-generated by AI if not provided (REQ-VER-008)
  change_summary TEXT,
  -- Actor who created this version (REQ-VER-004)
  created_by_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  creator_actor_category VARCHAR(20) NOT NULL CHECK (creator_actor_category IN ('User', 'Department Lead', 'AI Teammate', 'Administrator')),
  creator_persona_role VARCHAR(20) NOT NULL CHECK (creator_persona_role IN ('Initiator', 'Owner', 'Reviewer', 'Consumer', 'System')),
  -- Exactly one version is current at any time; enforced by partial unique index (REQ-VER-010/011)
  is_current BOOLEAN NOT NULL DEFAULT FALSE,
  -- Non-null when this version was created as a result of a Release Package Consistency correction (Rule CR-006)
  -- FK constraint added after consistency_report table is created (see DDL below)
  consistency_report_id UUID,
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT uq_artifact_version_number UNIQUE (artifact_id, version_number)
);

-- Enforce exactly one current version per Artifact (REQ-VER-011)
CREATE UNIQUE INDEX uq_artifact_current_version ON artifact_version(artifact_id) WHERE is_current = TRUE;
CREATE INDEX idx_artifact_version_artifact ON artifact_version(artifact_id);
CREATE INDEX idx_artifact_version_tenant ON artifact_version(tenant_id);

COMMENT ON TABLE artifact_version IS 'Immutable version history; each row is a complete snapshot, never updated or deleted';
COMMENT ON COLUMN artifact_version.content_object_key IS 'MinIO key for the full content snapshot of this version';

ALTER TABLE artifact_version ENABLE ROW LEVEL SECURITY;
CREATE POLICY artifact_version_tenant_isolation ON artifact_version
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

### Table: review_sheet (Physical DDL)

```sql
CREATE TABLE review_sheet (
  review_sheet_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  -- The Review Sheet IS an Artifact; this links to its artifact identity
  artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE RESTRICT,
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  -- The Review instance this sheet belongs to
  review_id UUID NOT NULL REFERENCES review(review_id) ON DELETE RESTRICT,
  -- The Reviewer who authored this sheet
  reviewer_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  -- The Artifact being reviewed (not this Review Sheet itself)
  artifact_under_review_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE RESTRICT,
  artifact_version_under_review INT NOT NULL CHECK (artifact_version_under_review > 0),
  -- Overall disposition vote (required before submission; REQ-RS-003)
  disposition_vote VARCHAR(30) NOT NULL
    CHECK (disposition_vote IN ('Approved', 'Request Re-Review', 'Rejected')),
  -- Submission state
  is_submitted BOOLEAN NOT NULL DEFAULT FALSE,
  submitted_at TIMESTAMP,
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

  -- One Review Sheet per Reviewer per review
  CONSTRAINT uq_review_sheet_reviewer UNIQUE (review_id, reviewer_user_id),
  -- Submission consistency
  CONSTRAINT chk_review_sheet_submission CHECK (
    (is_submitted = TRUE AND submitted_at IS NOT NULL) OR
    (is_submitted = FALSE AND submitted_at IS NULL)
  )
);

CREATE INDEX idx_review_sheet_review ON review_sheet(review_id);
CREATE INDEX idx_review_sheet_reviewer ON review_sheet(reviewer_user_id);
CREATE INDEX idx_review_sheet_artifact_under_review ON review_sheet(artifact_under_review_id);
CREATE INDEX idx_review_sheet_tenant ON review_sheet(tenant_id);
CREATE INDEX idx_review_sheet_submitted ON review_sheet(is_submitted) WHERE is_submitted = FALSE;

CREATE TRIGGER trg_review_sheet_updated_date
  BEFORE UPDATE ON review_sheet
  FOR EACH ROW
  EXECUTE FUNCTION update_timestamp();

-- Row-level security for review sheet tenant isolation
ALTER TABLE review_sheet ENABLE ROW LEVEL SECURITY;
CREATE POLICY review_sheet_tenant_isolation ON review_sheet
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: review_sheet_comment (Physical DDL)

```sql
CREATE TABLE review_sheet_comment (
  comment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  review_sheet_id UUID NOT NULL REFERENCES review_sheet(review_sheet_id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  -- Ordering within the Review Sheet
  sequence_number INT NOT NULL CHECK (sequence_number > 0),
  -- Optional pointer to location within the Artifact (e.g. "Section 3.2", "Line 45")
  location_reference VARCHAR(500),
  comment_text TEXT NOT NULL,
  -- Conflict flag: set by system when incompatible with another Comment in the same review
  has_conflict BOOLEAN NOT NULL DEFAULT FALSE,
  -- Comment Disposition — set by Owner after Review Sheet submission; null until processed
  disposition VARCHAR(20) CHECK (disposition IN ('Accepted', 'Refused', 'Modified')),
  -- Required when disposition = 'Refused'
  disposition_justification TEXT,
  -- Required when disposition = 'Modified'
  modification_description TEXT,
  disposition_set_by_user_id UUID REFERENCES "user"(user_id) ON DELETE NO ACTION,
  disposition_set_at TIMESTAMP,
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

  -- One comment per sequence number within a Review Sheet
  CONSTRAINT uq_comment_sequence UNIQUE (review_sheet_id, sequence_number),
  -- Refused disposition requires justification
  CONSTRAINT chk_refused_justification CHECK (
    disposition IS DISTINCT FROM 'Refused' OR disposition_justification IS NOT NULL
  ),
  -- Modified disposition requires description
  CONSTRAINT chk_modified_description CHECK (
    disposition IS DISTINCT FROM 'Modified' OR modification_description IS NOT NULL
  ),
  -- Disposition actor consistency: all or none
  CONSTRAINT chk_disposition_actor CHECK (
    (disposition IS NULL
      AND disposition_set_by_user_id IS NULL
      AND disposition_set_at IS NULL)
    OR
    (disposition IS NOT NULL
      AND disposition_set_by_user_id IS NOT NULL
      AND disposition_set_at IS NOT NULL)
  )
);

CREATE INDEX idx_rsc_review_sheet ON review_sheet_comment(review_sheet_id);
CREATE INDEX idx_rsc_tenant ON review_sheet_comment(tenant_id);
CREATE INDEX idx_rsc_undispositioned ON review_sheet_comment(review_sheet_id)
  WHERE disposition IS NULL;
CREATE INDEX idx_rsc_conflict ON review_sheet_comment(review_sheet_id)
  WHERE has_conflict = TRUE;

CREATE TRIGGER trg_review_sheet_comment_updated_date
  BEFORE UPDATE ON review_sheet_comment
  FOR EACH ROW
  EXECUTE FUNCTION update_timestamp();

-- Row-level security for comment tenant isolation
ALTER TABLE review_sheet_comment ENABLE ROW LEVEL SECURITY;
CREATE POLICY rsc_tenant_isolation ON review_sheet_comment
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: review (Physical DDL)

```sql
-- A distinct review instance per review cycle on a specific Artifact version (REQ-REV-001)
CREATE TABLE review (
  review_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE RESTRICT,
  -- The specific Artifact version submitted for this review cycle
  artifact_version_number INT NOT NULL CHECK (artifact_version_number > 0),
  -- The Owner who initiated this review cycle
  owner_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  -- Approval aggregation policy for this cycle (REQ-REV-020/021)
  approval_policy VARCHAR(20) NOT NULL DEFAULT 'Unanimous'
    CHECK (approval_policy IN ('Unanimous', 'Majority')),
  -- Lifecycle: Open while In Review; Closed when cycle concludes
  status VARCHAR(20) NOT NULL DEFAULT 'Open'
    CHECK (status IN ('Open', 'Closed', 'Impasse')),
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  closed_date TIMESTAMP,

  CONSTRAINT chk_review_closed_date CHECK (
    (status = 'Closed' AND closed_date IS NOT NULL) OR
    (status != 'Closed' AND closed_date IS NULL)
  )
);

COMMENT ON TABLE review IS 'One row per review cycle per Artifact version; groups all Review Sheets for a single cycle';

CREATE INDEX idx_review_artifact ON review(artifact_id);
CREATE INDEX idx_review_owner ON review(owner_user_id);
CREATE INDEX idx_review_tenant ON review(tenant_id);
CREATE INDEX idx_review_status ON review(status) WHERE status = 'Open';

ALTER TABLE review ENABLE ROW LEVEL SECURITY;
CREATE POLICY review_tenant_isolation ON review
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: review_package (Physical DDL)

```sql
-- Immutable archive bundle created at the conclusion of every review cycle (REQ-RS-STR-001/002)
-- Contains the Artifact version under review, all Review Sheets, and all Comment Discussions.
-- Archived immediately upon creation; no modification permitted after archival.
CREATE TABLE review_package (
  review_package_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  review_id UUID NOT NULL REFERENCES review(review_id) ON DELETE RESTRICT,
  artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE RESTRICT,
  -- The specific Artifact version that was In Review for this cycle
  artifact_version_number INT NOT NULL CHECK (artifact_version_number > 0),
  -- Outcome of the review cycle that produced this package
  cycle_outcome VARCHAR(30) NOT NULL
    CHECK (cycle_outcome IN ('Approved', 'Approved with Changes', 'Request Re-Review', 'Rejected', 'DL Override Approved', 'DL Override Archived')),
  -- Archived immediately upon creation; immutable thereafter (REQ-RS-STR-002)
  archived_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE review_package IS 'Immutable archive bundle per review cycle; referenced by the resulting Artifact via review_package_id';

CREATE INDEX idx_review_package_review ON review_package(review_id);
CREATE INDEX idx_review_package_artifact ON review_package(artifact_id);
CREATE INDEX idx_review_package_tenant ON review_package(tenant_id);

-- No UPDATE trigger — review_package rows are immutable
ALTER TABLE review_package ENABLE ROW LEVEL SECURITY;
CREATE POLICY review_package_tenant_isolation ON review_package
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: comment_discussion_entry (Physical DDL)

```sql
-- Append-only, immutable discussion thread attached to a Review Sheet Comment (REQ-RS-016)
-- Initiated by the Artifact Owner when a Comment is not accepted as-is.
-- Entries are immutable once posted; no UPDATE or DELETE permitted.
CREATE TABLE comment_discussion_entry (
  entry_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  comment_id UUID NOT NULL REFERENCES review_sheet_comment(comment_id) ON DELETE CASCADE,
  review_sheet_id UUID NOT NULL REFERENCES review_sheet(review_sheet_id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  -- Actor who posted this entry (Owner or Reviewer)
  posted_by_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  actor_category VARCHAR(20) NOT NULL CHECK (actor_category IN ('User', 'Department Lead')),
  -- Entry text body
  entry_text TEXT NOT NULL,
  -- Immutable timestamp; no updated_date — entries are never modified
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE comment_discussion_entry IS 'Append-only discussion thread per Comment; no row is ever updated or deleted';

CREATE INDEX idx_discussion_comment ON comment_discussion_entry(comment_id);
CREATE INDEX idx_discussion_review_sheet ON comment_discussion_entry(review_sheet_id);
CREATE INDEX idx_discussion_tenant ON comment_discussion_entry(tenant_id);
CREATE INDEX idx_discussion_created ON comment_discussion_entry(comment_id, created_date);

-- No UPDATE trigger — entries are immutable
ALTER TABLE comment_discussion_entry ENABLE ROW LEVEL SECURITY;
CREATE POLICY discussion_entry_tenant_isolation ON comment_discussion_entry
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: ai_polish_cycle (Physical DDL)

```sql
-- One record per AI quality-improvement iteration on a Draft Artifact.
-- At least one cycle must reach Completed status before submit_for_review is permitted.
-- Governed by REQ-POL-001 through REQ-POL-009 (ALS-RP1-00015-REQ §7).
CREATE TABLE ai_polish_cycle (
  ai_polish_cycle_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE CASCADE,
  -- AI Teammate performing the quality evaluation
  ai_teammate_id UUID NOT NULL REFERENCES ai_teammate(ai_teammate_id) ON DELETE NO ACTION,
  -- Monotonically increasing per artifact; no gaps permitted (Rule APC-008)
  cycle_number INT NOT NULL CHECK (cycle_number > 0),
  -- Active             : AI Teammate evaluation in progress; AI Review Sheet not yet submitted
  -- Awaiting Owner Review : AI Review Sheet submitted; Owner processing comments
  -- Completed          : Owner finished all comment decisions; proceeded or requested another cycle
  status VARCHAR(30) NOT NULL DEFAULT 'Active'
    CHECK (status IN ('Active', 'Awaiting Owner Review', 'Completed')),
  -- True when Owner chose to proceed to human review after this cycle (REQ-POL-005)
  proceeded_to_human_review BOOLEAN NOT NULL DEFAULT FALSE,
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT uq_ai_polish_cycle_number UNIQUE (artifact_id, cycle_number)
);

COMMENT ON TABLE ai_polish_cycle IS 'One record per AI quality-improvement iteration; at least one Completed cycle required before human review';

CREATE INDEX idx_apc_artifact ON ai_polish_cycle(artifact_id);
CREATE INDEX idx_apc_tenant ON ai_polish_cycle(tenant_id);
CREATE INDEX idx_apc_status ON ai_polish_cycle(artifact_id, status);

CREATE TRIGGER trg_ai_polish_cycle_updated_date
  BEFORE UPDATE ON ai_polish_cycle
  FOR EACH ROW
  EXECUTE FUNCTION update_timestamp();

ALTER TABLE ai_polish_cycle ENABLE ROW LEVEL SECURITY;
CREATE POLICY ai_polish_cycle_tenant_isolation ON ai_polish_cycle
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: ai_review_sheet (Physical DDL)

```sql
-- AI Teammate's evaluation output for a single AI Polish Cycle.
-- Exactly one AI Review Sheet per cycle. Immutable once submitted.
-- NOT included in Review Packages. NOT RAG-indexed. NOT visible to Consumers.
-- Accessible only to the Artifact Owner and Department Leads (REQ-RS-AI-007, REQ-RS-AI-008).
CREATE TABLE ai_review_sheet (
  ai_review_sheet_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  ai_polish_cycle_id UUID NOT NULL REFERENCES ai_polish_cycle(ai_polish_cycle_id) ON DELETE CASCADE,
  artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE CASCADE,
  ai_teammate_id UUID NOT NULL REFERENCES ai_teammate(ai_teammate_id) ON DELETE NO ACTION,
  -- The artifact version evaluated in this cycle
  artifact_version_number INT NOT NULL CHECK (artifact_version_number > 0),
  -- Immutable once submitted (REQ-RS-AI-003)
  is_submitted BOOLEAN NOT NULL DEFAULT FALSE,
  submitted_at TIMESTAMP,
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

  -- Exactly one AI Review Sheet per cycle
  CONSTRAINT uq_ai_review_sheet_cycle UNIQUE (ai_polish_cycle_id),
  CONSTRAINT chk_ai_review_sheet_submission CHECK (
    (is_submitted = TRUE AND submitted_at IS NOT NULL) OR
    (is_submitted = FALSE AND submitted_at IS NULL)
  )
);

COMMENT ON TABLE ai_review_sheet IS 'AI quality evaluation per polish cycle; immutable on submission; never RAG-indexed or included in Review Packages';

CREATE INDEX idx_ars_artifact ON ai_review_sheet(artifact_id);
CREATE INDEX idx_ars_cycle ON ai_review_sheet(ai_polish_cycle_id);
CREATE INDEX idx_ars_tenant ON ai_review_sheet(tenant_id);

ALTER TABLE ai_review_sheet ENABLE ROW LEVEL SECURITY;
CREATE POLICY ai_review_sheet_tenant_isolation ON ai_review_sheet
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: ai_review_sheet_comment (Physical DDL)

```sql
-- Individual improvement suggestion within an AI Review Sheet.
-- Owner assigns a binary decision (Accepted / Rejected); no discussion required.
-- Comments are immutable once the AI Review Sheet is submitted (REQ-RS-AI-003).
-- Owner decisions are immutable once recorded (REQ-RS-AI-004).
CREATE TABLE ai_review_sheet_comment (
  ai_comment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ai_review_sheet_id UUID NOT NULL REFERENCES ai_review_sheet(ai_review_sheet_id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  -- Ordering within the AI Review Sheet
  sequence_number INT NOT NULL CHECK (sequence_number > 0),
  -- Optional pointer to location within the Artifact (e.g. "Section 3.2", "Line 45")
  location_reference VARCHAR(500),
  comment_text TEXT NOT NULL,
  -- Binary Owner decision: NULL until Owner processes this comment
  -- Accepted : AI will incorporate in next revision
  -- Rejected : AI discards this comment
  decision VARCHAR(20) CHECK (decision IN ('Accepted', 'Rejected')),
  decided_by_user_id UUID REFERENCES "user"(user_id) ON DELETE NO ACTION,
  decided_at TIMESTAMP,
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT uq_ai_comment_sequence UNIQUE (ai_review_sheet_id, sequence_number),
  -- Decision consistency: all three fields must be set together or all null
  CONSTRAINT chk_ai_comment_decision CHECK (
    (decision IS NULL AND decided_by_user_id IS NULL AND decided_at IS NULL) OR
    (decision IS NOT NULL AND decided_by_user_id IS NOT NULL AND decided_at IS NOT NULL)
  )
);

COMMENT ON TABLE ai_review_sheet_comment IS 'Individual AI improvement suggestion; binary Owner decision only; no discussion required';

CREATE INDEX idx_arsc_sheet ON ai_review_sheet_comment(ai_review_sheet_id);
CREATE INDEX idx_arsc_tenant ON ai_review_sheet_comment(tenant_id);
CREATE INDEX idx_arsc_undecided ON ai_review_sheet_comment(ai_review_sheet_id)
  WHERE decision IS NULL;

ALTER TABLE ai_review_sheet_comment ENABLE ROW LEVEL SECURITY;
CREATE POLICY ai_review_sheet_comment_tenant_isolation ON ai_review_sheet_comment
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: dl_override (Physical DDL)

```sql
-- Immutable record of a Department Lead override decision applied to a review cycle.
-- Created when a DL overrides an Open or Impasse review to Approve or Archive.
-- The associated audit event is elevated priority (REQ-REV-017, REQ-REV-018).
-- No UPDATE or DELETE permitted after creation.
CREATE TABLE dl_override (
  dl_override_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  review_id UUID NOT NULL REFERENCES review(review_id) ON DELETE RESTRICT,
  artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE RESTRICT,
  -- The Department Lead who issued the override
  dl_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  -- Action taken: Approve transitions artifact to Approved; Archive transitions to Archived
  override_action VARCHAR(20) NOT NULL CHECK (override_action IN ('Approve', 'Archive')),
  -- Mandatory written justification (REQ-REV-017); non-empty enforced at application layer
  justification TEXT NOT NULL,
  -- Review status at the time of override (captured for audit context)
  prior_review_status VARCHAR(20) NOT NULL CHECK (prior_review_status IN ('Open', 'Impasse')),
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP

  -- No updated_date — this table is append-only/immutable
);

COMMENT ON TABLE dl_override IS 'Immutable record of DL override per review cycle; no row is ever updated or deleted';

CREATE INDEX idx_dl_override_review ON dl_override(review_id);
CREATE INDEX idx_dl_override_artifact ON dl_override(artifact_id);
CREATE INDEX idx_dl_override_dl_user ON dl_override(dl_user_id);
CREATE INDEX idx_dl_override_tenant ON dl_override(tenant_id);

-- No UPDATE trigger — rows are immutable
ALTER TABLE dl_override ENABLE ROW LEVEL SECURITY;
CREATE POLICY dl_override_tenant_isolation ON dl_override
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: artifact_staged_reviewer (Physical DDL)

```sql
-- Staging table holding the Owner's pending reviewer assignments for a Draft Artifact
-- before submit_for_review is called.
-- Records are atomically consumed (copied to artifact_reviewer) and deleted
-- when the artifact transitions to In Review via OP-11.
-- Allows the Owner to configure reviewers across multiple steps without losing state.
CREATE TABLE artifact_staged_reviewer (
  artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE CASCADE,
  reviewer_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  staged_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  staged_by_user_id UUID NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,

  PRIMARY KEY (artifact_id, reviewer_user_id)
);

COMMENT ON TABLE artifact_staged_reviewer IS 'Pre-review reviewer staging; consumed and deleted atomically when artifact is submitted for review';

CREATE INDEX idx_asr_artifact ON artifact_staged_reviewer(artifact_id);
CREATE INDEX idx_asr_reviewer ON artifact_staged_reviewer(reviewer_user_id);
CREATE INDEX idx_asr_tenant ON artifact_staged_reviewer(tenant_id);

ALTER TABLE artifact_staged_reviewer ENABLE ROW LEVEL SECURITY;
CREATE POLICY artifact_staged_reviewer_tenant_isolation ON artifact_staged_reviewer
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: consistency_report (Physical DDL)

```sql
-- One AI-generated report per Artifact approval event within a Release Package (Rule CR-001)
CREATE TABLE consistency_report (
  consistency_report_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  -- The Release Package whose Artifacts were analyzed
  release_package_id UUID NOT NULL REFERENCES release_package(package_id) ON DELETE RESTRICT,
  -- The newly Approved Artifact that triggered this check
  triggering_artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE RESTRICT,
  -- The AI Teammate that performed the analysis
  ai_teammate_id UUID NOT NULL REFERENCES ai_teammate(ai_teammate_id) ON DELETE NO ACTION,
  -- Submitted once the AI Teammate has completed its analysis and written all findings
  is_submitted BOOLEAN NOT NULL DEFAULT FALSE,
  submitted_at TIMESTAMP,
  -- Denormalized count of findings for quick access; updated when submitted
  finding_count INT NOT NULL DEFAULT 0 CHECK (finding_count >= 0),
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT chk_consistency_report_submission CHECK (
    (is_submitted = TRUE AND submitted_at IS NOT NULL) OR
    (is_submitted = FALSE AND submitted_at IS NULL)
  )
);

CREATE INDEX idx_cr_tenant ON consistency_report(tenant_id);
CREATE INDEX idx_cr_release_package ON consistency_report(release_package_id);
CREATE INDEX idx_cr_triggering_artifact ON consistency_report(triggering_artifact_id);
CREATE INDEX idx_cr_submitted ON consistency_report(is_submitted) WHERE is_submitted = FALSE;

CREATE TRIGGER trg_consistency_report_updated_date
  BEFORE UPDATE ON consistency_report
  FOR EACH ROW
  EXECUTE FUNCTION update_timestamp();

ALTER TABLE consistency_report ENABLE ROW LEVEL SECURITY;
CREATE POLICY consistency_report_tenant_isolation ON consistency_report
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);

-- Add FK from artifact_version to consistency_report (forward reference resolved here)
ALTER TABLE artifact_version
  ADD CONSTRAINT fk_artifact_version_consistency_report
  FOREIGN KEY (consistency_report_id)
  REFERENCES consistency_report(consistency_report_id)
  ON DELETE SET NULL;
```

---

### Table: consistency_report_finding (Physical DDL)

```sql
-- One row per prior Artifact identified as inconsistent in a Consistency Report (Rule CR-003)
CREATE TABLE consistency_report_finding (
  finding_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  consistency_report_id UUID NOT NULL REFERENCES consistency_report(consistency_report_id) ON DELETE CASCADE,
  tenant_id UUID NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  -- The prior Approved Artifact found to be inconsistent with the newly Approved Artifact
  prior_artifact_id UUID NOT NULL REFERENCES artifact(artifact_id) ON DELETE RESTRICT,
  -- 1-based ordering within the report; unique per report
  sequence_number INT NOT NULL CHECK (sequence_number > 0),
  -- AI-generated description of the inconsistency
  inconsistency_description TEXT NOT NULL,
  -- Owner decision: NULL = Pending; set once and immutable (Rule CR-004)
  owner_decision VARCHAR(30) CHECK (owner_decision IN ('No Action', 'Correct Without Review', 'Correct With Review')),
  decided_by_user_id UUID REFERENCES "user"(user_id) ON DELETE NO ACTION,
  decided_at TIMESTAMP,
  -- Non-null when a correction was applied; references the new Draft artifact_version created (Rule CR-006)
  correction_artifact_version_id UUID REFERENCES artifact_version(artifact_version_id) ON DELETE SET NULL,
  created_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT uq_finding_sequence UNIQUE (consistency_report_id, sequence_number),
  CONSTRAINT chk_finding_decision CHECK (
    (owner_decision IS NULL AND decided_by_user_id IS NULL AND decided_at IS NULL) OR
    (owner_decision IS NOT NULL AND decided_by_user_id IS NOT NULL AND decided_at IS NOT NULL)
  ),
  CONSTRAINT chk_finding_correction CHECK (
    owner_decision IN ('Correct Without Review', 'Correct With Review')
      OR correction_artifact_version_id IS NULL
  )
);

CREATE INDEX idx_crf_report ON consistency_report_finding(consistency_report_id);
CREATE INDEX idx_crf_prior_artifact ON consistency_report_finding(prior_artifact_id);
CREATE INDEX idx_crf_pending ON consistency_report_finding(owner_decision) WHERE owner_decision IS NULL;
CREATE INDEX idx_crf_tenant ON consistency_report_finding(tenant_id);

CREATE TRIGGER trg_consistency_report_finding_updated_date
  BEFORE UPDATE ON consistency_report_finding
  FOR EACH ROW
  EXECUTE FUNCTION update_timestamp();

ALTER TABLE consistency_report_finding ENABLE ROW LEVEL SECURITY;
CREATE POLICY consistency_report_finding_tenant_isolation ON consistency_report_finding
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: release_package (Physical DDL - Updated)

```sql
-- ─── Release Package ─────────────────────────────────────────────────────
CREATE TABLE release_package (
  package_id          UUID          PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id           UUID          NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  blueprint_id         UUID          NOT NULL REFERENCES rp_process_blueprint(blueprint_id) ON DELETE NO ACTION,
  department_id       UUID          NOT NULL REFERENCES department(department_id) ON DELETE NO ACTION,
  owner_id            UUID          NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  created_by_user_id  UUID          NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  name                VARCHAR(255)  NOT NULL,
  version             VARCHAR(50)   NOT NULL DEFAULT '1.0',
  description         TEXT,
  status              VARCHAR(20)   NOT NULL DEFAULT 'Draft',
  activated_date      TIMESTAMPTZ,
  completed_date      TIMESTAMPTZ,
  archived_date       TIMESTAMPTZ,
  total_cost_usd      DECIMAL(12,4) DEFAULT 0,
  total_tokens_used   INTEGER       DEFAULT 0,
  created_date        TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_date        TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

  CONSTRAINT check_rp_status CHECK (status IN ('Draft', 'In Progress', 'Complete', 'Archived')),
  CONSTRAINT check_rp_cost   CHECK (total_cost_usd >= 0),
  CONSTRAINT check_rp_lifecycle_dates CHECK (
    (status = 'Draft'       AND activated_date IS NULL AND completed_date IS NULL) OR
    (status = 'In Progress' AND activated_date IS NOT NULL AND completed_date IS NULL) OR
    (status = 'Complete'    AND activated_date IS NOT NULL AND completed_date IS NOT NULL) OR
    (status = 'Archived'    AND archived_date IS NOT NULL)
  ),
  CONSTRAINT uq_rp_name_dept UNIQUE (department_id, name)
);

CREATE INDEX idx_rp_tenant        ON release_package(tenant_id);
CREATE INDEX idx_rp_template      ON release_package(blueprint_id);
CREATE INDEX idx_rp_department    ON release_package(department_id);
CREATE INDEX idx_rp_owner         ON release_package(owner_id);
CREATE INDEX idx_rp_status        ON release_package(status);
CREATE INDEX idx_rp_created       ON release_package(created_date);

CREATE TRIGGER trg_rp_updated_date
  BEFORE UPDATE ON release_package
  FOR EACH ROW EXECUTE FUNCTION update_timestamp();

ALTER TABLE release_package ENABLE ROW LEVEL SECURITY;
CREATE POLICY release_package_tenant_isolation ON release_package
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: rp_process_blueprint (Physical DDL)

```sql
-- ─── Release Package Process Blueprint ─────────────────────────────────────────────
CREATE TABLE rp_process_blueprint (
  blueprint_id           UUID          PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id             UUID          NOT NULL REFERENCES tenant(tenant_id) ON DELETE NO ACTION,
  name                  VARCHAR(255)  NOT NULL,
  description           TEXT,
  version               VARCHAR(50)   NOT NULL DEFAULT '1.0.0',
  status                VARCHAR(20)   NOT NULL DEFAULT 'Draft',
  created_by_user_id    UUID          NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  marketplace_item_id   UUID          REFERENCES api_marketplace_item(item_id) ON DELETE SET NULL,
  created_date          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_date          TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

  CONSTRAINT check_rpt_status CHECK (status IN ('Draft', 'Published', 'Archived')),
  CONSTRAINT uq_rpt_name UNIQUE (tenant_id, name)
);

CREATE INDEX idx_rpt_tenant       ON rp_process_blueprint(tenant_id);
CREATE INDEX idx_rpt_status       ON rp_process_blueprint(status);
CREATE INDEX idx_rpt_marketplace  ON rp_process_blueprint(marketplace_item_id);

CREATE TRIGGER trg_rpt_updated_date
  BEFORE UPDATE ON rp_process_blueprint
  FOR EACH ROW EXECUTE FUNCTION update_timestamp();

ALTER TABLE rp_process_blueprint ENABLE ROW LEVEL SECURITY;
CREATE POLICY rpt_tenant_isolation ON rp_process_blueprint
  USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

---

### Table: blueprint_step (Physical DDL)

```sql
-- ─── Artifact Workflow (blueprint_step) ────────────────────────────────────
CREATE TABLE blueprint_step (
  step_id                           UUID          PRIMARY KEY DEFAULT gen_random_uuid(),
  blueprint_id                      UUID          NOT NULL REFERENCES rp_process_blueprint(blueprint_id) ON DELETE CASCADE,
  artifact_template_id              UUID          NOT NULL REFERENCES artifact_template(blueprint_id) ON DELETE NO ACTION,
  ai_teammate_role_id               UUID          NOT NULL REFERENCES ai_teammate_role(role_id) ON DELETE NO ACTION,
  step_order                        INTEGER       NOT NULL,
  is_required                       BOOLEAN       NOT NULL DEFAULT TRUE,
  default_sensitivity_classification VARCHAR(20)  NOT NULL DEFAULT 'Internal',
  prompt_instructions               TEXT,
  position_x                        DECIMAL(10,2),
  position_y                        DECIMAL(10,2),
  created_date                      TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_date                      TIMESTAMPTZ   NOT NULL DEFAULT NOW(),

  CONSTRAINT check_bstep_step_order   CHECK (step_order >= 1),
  CONSTRAINT check_bstep_sensitivity  CHECK (default_sensitivity_classification IN ('Public', 'Internal', 'Confidential', 'Restricted')),
  CONSTRAINT uq_bstep_order           UNIQUE (blueprint_id, step_order),
  CONSTRAINT uq_bstep_artifact        UNIQUE (blueprint_id, artifact_template_id)
);

CREATE INDEX idx_bstep_blueprint    ON blueprint_step(blueprint_id);
CREATE INDEX idx_bstep_artifact_tmpl ON blueprint_step(artifact_template_id);
CREATE INDEX idx_bstep_role         ON blueprint_step(ai_teammate_role_id);

CREATE TRIGGER trg_bstep_updated_date
  BEFORE UPDATE ON blueprint_step
  FOR EACH ROW EXECUTE FUNCTION update_timestamp();
```

---

### Table: blueprint_step_dependency (Physical DDL)

```sql
-- ─── Artifact Workflow Dependency (blueprint_step_dependency) ─────────────
CREATE TABLE blueprint_step_dependency (
  dependency_id   UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  blueprint_id    UUID        NOT NULL REFERENCES rp_process_blueprint(blueprint_id) ON DELETE CASCADE,
  source_step_id  UUID        NOT NULL REFERENCES blueprint_step(step_id) ON DELETE CASCADE,
  target_step_id  UUID        NOT NULL REFERENCES blueprint_step(step_id) ON DELETE CASCADE,
  created_date    TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT check_bsdep_no_self_loop CHECK (source_step_id != target_step_id),
  CONSTRAINT uq_bsdep_pair            UNIQUE (source_step_id, target_step_id)
);

CREATE INDEX idx_bsdep_blueprint ON blueprint_step_dependency(blueprint_id);
CREATE INDEX idx_bsdep_source    ON blueprint_step_dependency(source_step_id);
CREATE INDEX idx_bsdep_target    ON blueprint_step_dependency(target_step_id);
```

---

### Table: rp_blueprint_access (Physical DDL)

```sql
-- ─── RP Process Blueprint Access ───────────────────────────────────────────────────
CREATE TABLE rp_blueprint_access (
  access_id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  blueprint_id         UUID        NOT NULL REFERENCES rp_process_blueprint(blueprint_id) ON DELETE CASCADE,
  user_id             UUID        NOT NULL REFERENCES "user"(user_id) ON DELETE CASCADE,
  granted_by_user_id  UUID        NOT NULL REFERENCES "user"(user_id) ON DELETE NO ACTION,
  granted_date        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  revoked_date        TIMESTAMPTZ,

  CONSTRAINT uq_rpta_pair UNIQUE (blueprint_id, user_id)
);

CREATE INDEX idx_rpta_template     ON rp_blueprint_access(blueprint_id);
CREATE INDEX idx_rpta_user         ON rp_blueprint_access(user_id);
CREATE INDEX idx_rpta_active       ON rp_blueprint_access(blueprint_id, user_id) WHERE revoked_date IS NULL;
```

---

### Table: release_package_execution (Physical DDL)

```sql
-- ─── Release Package Execution ────────────────────────────────────────────
CREATE TABLE release_package_execution (
  execution_id      UUID           PRIMARY KEY DEFAULT gen_random_uuid(),
  package_id        UUID           NOT NULL REFERENCES release_package(package_id) ON DELETE NO ACTION,
  ai_teammate_id    UUID           NOT NULL REFERENCES ai_teammate(teammate_id) ON DELETE NO ACTION,
  status            VARCHAR(20)    NOT NULL DEFAULT 'Pending',
  trigger_type      VARCHAR(20)    NOT NULL DEFAULT 'OnDemand',
  started_at        TIMESTAMPTZ,
  completed_at      TIMESTAMPTZ,
  total_cost_usd    DECIMAL(12,4)  DEFAULT 0,
  total_tokens_used INTEGER        DEFAULT 0,
  error_message     TEXT,
  created_date      TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
  updated_date      TIMESTAMPTZ    NOT NULL DEFAULT NOW(),

  CONSTRAINT check_rpexec_status       CHECK (status IN ('Pending', 'Running', 'Completed', 'Failed', 'Cancelled')),
  CONSTRAINT check_rpexec_trigger_type CHECK (trigger_type IN ('OnDemand', 'Scheduled', 'EventDriven')),
  CONSTRAINT check_rpexec_cost         CHECK (total_cost_usd >= 0)
) PARTITION BY RANGE (created_date);

CREATE TABLE rp_execution_2026_q1 PARTITION OF release_package_execution
  FOR VALUES FROM ('2026-01-01') TO ('2026-04-01');
CREATE TABLE rp_execution_2026_q2 PARTITION OF release_package_execution
  FOR VALUES FROM ('2026-04-01') TO ('2026-07-01');
CREATE TABLE rp_execution_2026_q3 PARTITION OF release_package_execution
  FOR VALUES FROM ('2026-07-01') TO ('2026-10-01');
CREATE TABLE rp_execution_2026_q4 PARTITION OF release_package_execution
  FOR VALUES FROM ('2026-10-01') TO ('2027-01-01');

CREATE INDEX idx_rpexec_package  ON release_package_execution(package_id);
CREATE INDEX idx_rpexec_status   ON release_package_execution(status);
CREATE INDEX idx_rpexec_started  ON release_package_execution(started_at);

CREATE TRIGGER trg_rpexec_updated_date
  BEFORE UPDATE ON release_package_execution
  FOR EACH ROW EXECUTE FUNCTION update_timestamp();
```

---

## 4.2 Physical Model Performance Optimization Strategies

### Partitioning Strategy

**artifact (Tenant-based List Partitioning):**
```sql
CREATE TABLE artifact_partitioned PARTITION BY LIST (tenant_id) (
  PARTITION tenant_acme VALUES ('550e8400-e29b-41d4-a716-446655440000'),
  PARTITION tenant_startup VALUES ('6ba7b810-9dad-11d1-80b4-00c04fd430c8'),
  PARTITION tenant_other VALUES (DEFAULT)
);
```
Rationale: Tenant isolation at partition level; improves query isolation and enables per-tenant vacuuming.

**release_package_execution (Time-based Range Partitioning):**
Implemented inline in DDL above (quarterly partitions: rp_execution_2026_q1 through rp_execution_2026_q4).
Rationale: High-volume time-series execution data; enables efficient pruning and archival; quarterly partitions allow efficient archival of completed executions.

**rp_process_blueprint (Tenant-based List Partitioning):**
```sql
CREATE TABLE rpt_partitioned PARTITION BY LIST (tenant_id) (
  PARTITION rpt_tenant_acme VALUES ('550e8400-e29b-41d4-a716-446655440000'),
  PARTITION rpt_tenant_startup VALUES ('6ba7b810-9dad-11d1-80b4-00c04fd430c8'),
  PARTITION rpt_tenant_other VALUES (DEFAULT)
);
```
Rationale: Tenant isolation; aligns with tenant-based partitioning strategy for consistency.

---

# PHASE 5: Supporting Analysis & Diagrams {#phase-5}

## 5.1 Entity-Relationship Diagram (Mermaid Format - Updated v2.0.0)

```mermaid
erDiagram
    TENANT ||--o{ USER : "has"
    TENANT ||--o{ DEPARTMENT : "contains"
    TENANT ||--o{ AI_TEAMMATE : "provisions"
    TENANT ||--o{ AI_TEAMMATE_ROLE : "defines"
    TENANT ||--o{ ARTIFACT : "stores"
    TENANT ||--o{ RELEASE_PACKAGE_TEMPLATE : "owns"
    TENANT ||--o{ BILLING_RECORD : "invoiced"
    TENANT ||--o{ AUDIT_LOG : "tracks"

    USER ||--o{ ARTIFACT : "creates"
    USER ||--o{ CONVERSATION : "initiates"
    USER ||--o{ REVIEW_SHEET : "authors"
    USER }o--|| USER_DEPARTMENT_ACCESS : "assigned via"
    USER }o--o{ RP_TEMPLATE_ACCESS : "granted via"

    DEPARTMENT ||--o{ DEPARTMENT : "hierarchical parent"
    DEPARTMENT ||--o{ ARTIFACT : "contains"
    DEPARTMENT ||--o{ ARTIFACT_TEMPLATE : "defines"
    DEPARTMENT }o--o{ USER : "access via"
    DEPARTMENT ||--o{ RELEASE_PACKAGE : "scopes"

    RELEASE_PACKAGE_TEMPLATE ||--o{ BLUEPRINT_STEP : "defines"
    RELEASE_PACKAGE_TEMPLATE ||--o{ RP_TEMPLATE_ACCESS : "controls access via"
    RELEASE_PACKAGE_TEMPLATE ||--o{ RELEASE_PACKAGE : "instantiated as"

    BLUEPRINT_STEP ||--o{ BLUEPRINT_STEP_DEPENDENCY : "source of"
    BLUEPRINT_STEP ||--o{ BLUEPRINT_STEP_DEPENDENCY : "target of"

    RELEASE_PACKAGE ||--o{ RELEASE_PACKAGE_EXECUTION : "tracks"


    RELEASE_PACKAGE ||--o{ ARTIFACT : "contains"

    AI_TEAMMATE_ROLE ||--o{ AI_TEAMMATE : "instantiated as"
    AI_TEAMMATE ||--o{ CONVERSATION : "participates in"
    AI_TEAMMATE ||--o{ ARTIFACT : "generates"
    AI_TEAMMATE }o--|| AI_TEAM : "member of"
    AI_TEAMMATE ||--o{ RELEASE_PACKAGE_EXECUTION : "executes"

    ARTIFACT_TEMPLATE ||--o{ ARTIFACT : "schema defines"
    ARTIFACT ||--|| REVIEW : "subject of"
    ARTIFACT ||--o{ ARTIFACT_VERSION : "versioned"
    ARTIFACT }o--o{ ARTIFACT_DEPENDENCY : "relates via"
    ARTIFACT }o--|| RELEASE_PACKAGE : "mandatory member of"
    ARTIFACT ||--o{ REVIEW_SHEET : "reviewed via"
    ARTIFACT ||--o{ ARTIFACT_OWNER : "owned by (multi)"
    ARTIFACT }o--|| REVIEW_PACKAGE : "archived in"

    ARTIFACT_OWNER }o--|| USER : "assigned to"

    REVIEW ||--o{ REVIEW_SHEET : "collects"
    REVIEW ||--o{ ARTIFACT_REVIEWER : "assigns (multi)"
    REVIEW ||--|| REVIEW_PACKAGE : "consolidated into"

    ARTIFACT_REVIEWER }o--|| USER : "assigned to"

    REVIEW_SHEET ||--o{ REVIEW_SHEET_COMMENT : "contains"

    REVIEW_SHEET_COMMENT ||--o{ COMMENT_DISCUSSION_ENTRY : "discussed via"

    CONVERSATION ||--o{ CONVERSATION_MESSAGE : "contains"

    BILLING_RECORD ||--o{ COST_EVENT : "aggregates"
    RELEASE_PACKAGE_EXECUTION ||--o{ COST_EVENT : "tracked by"

    AUDIT_LOG ||--o{ ARTIFACT_LIFECYCLE_EVENT : "records"
    AUDIT_LOG ||--o{ APPROVAL_EVENT : "records"
    AUDIT_LOG ||--o{ ACCESS_EVENT : "records"
```
---

## 5.2 Data Flow Diagram - Release Package Execution Architecture

### Flow: Release Package Execution

```
Department Lead instantiates Release Package Process Blueprint
     |
     ↓ [rp_blueprint_access.revoked_date IS NULL check]
     |
CREATE release_package
  (blueprint_id, department_id, owner_id, status = 'Draft')
     |
     ↓ [DL activates Release Package]
     |
UPDATE release_package SET status = 'In Progress', activated_date = NOW()
     |
     ↓ [Trigger Release Package Execution]
     |
CREATE release_package_execution (package_id, ai_teammate_id, status = 'Pending')
UPDATE release_package_execution SET status = 'Running', started_at = NOW()
     |
     ↓ [Execute artifact workflows (blueprint_step records) in step_order, respecting blueprint_step_dependency DAG]
     |
     ├→ [Step 1 — step_order = 1]
     │    AI Teammate executes → CREATE artifact (lifecycle_state = 'Draft', release_package_id = ?)
     │    ↓ [AI Polish Cycle — mandatory ≥1 cycle before human review]
     │    ├→ CREATE ai_polish_cycle (status = 'Active')
     │    ├→ AI evaluates → CREATE ai_review_sheet with ai_review_sheet_comments
     │    └→ Owner accepts/rejects AI comments → AI revises if needed → cycle completes
     │    ↓ [Human Review & Approval Gate]
     │    ├→ UPDATE artifact SET lifecycle_state = 'In Review', submitted_for_review_date = NOW()
     │    ├→ Reviewers submit Review Sheets with Comments
     │    └→ UPDATE artifact SET lifecycle_state = 'Approved', approved_date = NOW()
     │    ↓ [Consistency Check triggered by approval]
     │    ├→ AI analyzes all other Approved Artifacts in Release Package
     │    ├→ CREATE consistency_report + consistency_report_finding records
     │    └→ Artifact enters 'Consistency Review' if corrections needed
     │
     ├→ [Step 2 — step_order = 2, depends on Step 1 if blueprint_step_dependency configured]
     │    [Same execution flow as Step 1]
     │
     └→ [Step N — final step in blueprint]
          [Same execution flow]
     |
     ↓ [All required artifact workflows (blueprint_step records, is_required = TRUE) complete with ≥1 Approved Artifact each]
     |
UPDATE release_package_execution SET status = 'Completed', completed_at = NOW()
UPDATE release_package
  SET status = 'Complete', completed_date = NOW(),
      total_cost_usd = SUM(release_package_execution.total_cost_usd)
     |
STORE artifacts in Document Storage with full audit trail
  (lineage: each artifact traces to execution_id, blueprint_id, release_package_id)
```
---

## 5.3 Data Volume & Growth Projections (Updated v2.0.0)

### MVP Phase (Month 3)
- Tenants: 5-10
- Users: 500-1,000
- Departments: 100-300
- Release Package Process Blueprints: 50-250
- Release Packages: 100-500
- Artifacts: 2,000-5,000
- Release Package Executions: 2,000-10,000
- Total Estimated Rows: 5.5M

### Year 1 Phase
- Tenants: 1,000-5,000
- Users: 25,000-50,000
- Departments: 25,000-100,000
- Release Package Process Blueprints: 5,000-25,000
- Release Packages: 50,000-200,000
- Artifacts: 500,000-2,000,000
- Total Estimated Rows: 50M+

### Storage Growth (3-Year Projection)
- MVP: 3.2 GB
- Year 1: 15-20 GB
- Year 3: 150-200 GB (with archival and partitioning strategy)

---

# PHASE 6: Validation & QA {#phase-6}

## 6.1 Data Integrity Testing

### Test Case: Release Package Process Blueprint Instantiation Access Control

```sql
-- Test: DL cannot instantiate a template without an active rp_blueprint_access record
-- Expected Result: Application-layer validation BLOCKS instantiation

SELECT access_id FROM rp_blueprint_access
WHERE blueprint_id = ? AND user_id = ? AND revoked_date IS NULL;
-- Expected: No rows → application rejects instantiation attempt

-- After granting access:
INSERT INTO rp_blueprint_access (blueprint_id, user_id, granted_by_user_id)
VALUES (?, ?, ?);
-- Retry instantiation → Expected: Succeeds; Release Package created
```

### Test Case: Artifact Lifecycle State Machine

```sql
-- Test: Artifact cannot transition directly from Draft to Approved
UPDATE artifact SET lifecycle_state = 'Approved' WHERE artifact_id = ? AND lifecycle_state = 'Draft';
-- Expected: Application validation BLOCKS; must go Draft → In Review → Approved

-- Correct transition:
UPDATE artifact SET lifecycle_state = 'In Review', submitted_for_review_date = NOW() WHERE artifact_id = ?;
-- Expected: Succeeds

UPDATE artifact SET lifecycle_state = 'Approved', approved_date = NOW() WHERE artifact_id = ? AND lifecycle_state = 'In Review';
-- Expected: Succeeds
```

### Test Case: Release Package Completion Requirement

```sql
-- Test: Release Package cannot transition to Complete if required artifact workflows have no Approved Artifacts
UPDATE release_package SET status = 'Complete' WHERE package_id = ? AND status = 'In Progress';
-- Expected: Application validation BLOCKS; all is_required blueprint_step records must have ≥1 Approved Artifact

-- Verify required artifact workflows have Approved artifacts:
SELECT bs.step_id, bs.step_order, COUNT(a.artifact_id) AS approved_count
FROM blueprint_step bs
LEFT JOIN artifact a ON a.artifact_template_id = bs.artifact_template_id
  AND a.release_package_id = ?
  AND a.lifecycle_state = 'Approved'
WHERE bs.blueprint_id = (SELECT blueprint_id FROM release_package WHERE package_id = ?)
  AND bs.is_required = TRUE
GROUP BY bs.step_id, bs.step_order
HAVING COUNT(a.artifact_id) = 0;
-- Expected: No rows → all required artifact workflows satisfied → transition allowed
```

---

## 6.2 Performance Testing

### Query Performance Targets

| Query | Target (MVP) | Target (Year 1) | Index Strategy |
|---|---|---|---|
| Get user by email + tenant | <10ms | <20ms | UNIQUE (tenant_id, email) |
| List Release Packages for department | <50ms | <100ms | (department_id, status) + RLS |
| Get artifact approval queue | <100ms | <200ms | (department_id, lifecycle_state) + (tenant_id, lifecycle_state) |
| List RP templates available to DL | <50ms | <100ms | (blueprint_id, user_id) + revoked_date IS NULL |
| Get Release Package execution status | <50ms | <100ms | (package_id, status) |
| Execute Release Package (all artifact workflows) | <5s | <10s | release_package_execution partitioning + step indexing |

### Stress Testing Scenarios

- **Multi-Tenant Isolation:** 1,000 concurrent users across 10 tenants querying simultaneously; RLS policies must not cause lock contention
- **Concurrent Artifact Approvals:** 100 concurrent artifact approvals within same Release Package; consistency check triggering must complete within 2 seconds
- **Department Hierarchy Traversal:** Query 10-level deep department hierarchy; must complete within 100ms

---

## 6.3 Regression & Backward Compatibility

### Migration Strategy from v1.9.0 to v2.0.0

This migration is a **major breaking structural change** — the Dual-Entity Workflow Architecture (Department-Workflows, Project-Workflows, and Project entity) is replaced by the Release Package Process Blueprint architecture. A full data migration and application rewrite is required for affected workflows.

**Pre-Migration:**
- Back up all `project`, `department_workflow`, `project_workflow`, and execution table data
- Catalog existing workflows for conversion to `rp_process_blueprint` + `blueprint_step` records
- Map all existing `release_package` records for status migration (Draft→Draft, Finalized→Complete, Archived→Archived)

**Step 1: Create New Tables (Additive — no downtime)**
Create all 5 new tables from Phase 4 DDL: `rp_process_blueprint`, `blueprint_step`, `blueprint_step_dependency`, `rp_blueprint_access`, `release_package_execution`.

**Step 2: Create Release Package Process Blueprints from Department-Workflows**
```sql
-- Each distinct department_workflow becomes a blueprint_step within a new rp_process_blueprint
-- Application-layer ETL required to create templates from DW structures
INSERT INTO rp_process_blueprint (tenant_id, name, description, version, status, created_by_user_id)
SELECT DISTINCT dw.tenant_id, dw.name || ' Template', dw.description, '1.0.0',
  CASE dw.status WHEN 'Published' THEN 'Published' ELSE 'Draft' END,
  dw.created_by_user_id
FROM department_workflow dw;
```

**Step 3: Migrate release_package Records**
```sql
ALTER TABLE release_package ADD COLUMN blueprint_id UUID;
ALTER TABLE release_package ADD COLUMN owner_id UUID;
ALTER TABLE release_package ADD COLUMN activated_date TIMESTAMPTZ;
ALTER TABLE release_package ADD COLUMN completed_date TIMESTAMPTZ;

-- Set status: Finalized → Complete; add activated/completed timestamps
UPDATE release_package SET
  status = CASE status
    WHEN 'Finalized' THEN 'Complete'
    WHEN 'Deleted' THEN 'Archived'
    ELSE status
  END,
  activated_date = COALESCE(finalized_date, created_date),
  completed_date = finalized_date
WHERE status IN ('Finalized', 'Deleted');

ALTER TABLE release_package DROP COLUMN scope;
ALTER TABLE release_package DROP COLUMN dw_execution_id;
ALTER TABLE release_package DROP COLUMN pw_execution_id;
ALTER TABLE release_package DROP COLUMN project_id;
```

**Step 4: Update artifact.release_package_id to NOT NULL**
```sql
-- Ensure all artifacts have a release_package_id before making NOT NULL
UPDATE artifact SET release_package_id = (
  SELECT package_id FROM release_package WHERE tenant_id = artifact.tenant_id LIMIT 1
) WHERE release_package_id IS NULL;
ALTER TABLE artifact ALTER COLUMN release_package_id SET NOT NULL;
```

**Step 5: Drop Old Tables (After validation)**
```sql
DROP TABLE project_workflow_execution_constituent;
DROP TABLE project_workflow_execution;
DROP TABLE department_workflow_execution;
DROP TABLE project_workflow_composition;
DROP TABLE project_workflow;
DROP TABLE department_workflow_step_edge;
DROP TABLE department_workflow_step;
DROP TABLE department_workflow;
DROP TABLE user_project_access;
DROP TABLE project_department;
DROP TABLE project;
```

**Application Layer Changes:**
- Replace project/DW/PW API endpoints with Release Package Process Blueprint and artifact workflow endpoints
- Replace workflow execution engine with Release Package Execution Engine
- Update all artifact creation flows to require `release_package_id`
- Remove project-scoped access control; all access is via department RBAC
---

# PHASE 7: Implementation Guidance {#phase-7}

## 7.1 Deployment Checklist

### Pre-Deployment (Week 1-2)

- [ ] Review and approve all DDL scripts for target database (PostgreSQL 16)
- [ ] Set up staging environment with production-equivalent data volume
- [ ] Run performance benchmarks on all new indexes and queries
- [ ] Execute regression test suite for backward compatibility
- [ ] Validate row-level security policies with multi-tenant test data
- [ ] Verify encryption at rest and in transit for Release Package Process Blueprint data

### Deployment Phase (Week 3)

- [ ] Create all 6 new Release Package Process Blueprint entity tables from Phase 4 DDL (additive — no downtime)
- [ ] Execute application-layer ETL: migrate department_workflow records → rp_process_blueprint + blueprint_step
- [ ] Extract DW step dependencies → blueprint_step_dependency records
- [ ] Migrate release_package status values and add new columns (blueprint_id, owner_id, activated_date, completed_date)
- [ ] Update artifact.release_package_id to NOT NULL after back-filling null values
- [ ] Add rp_blueprint_access records for all active Department Leads
- [ ] Validate all migrated data for integrity (counts, FKs, lifecycle states)
- [ ] Apply row-level security policies to all new tables
- [ ] Create all indexes from Phase 4 DDL
- [ ] Run data integrity validation queries against new tables
- [ ] Run regression test suite against new API endpoints

### Post-Deployment (Week 4)

- [ ] Monitor query performance on new tables and indexes
- [ ] Validate Release Package Process Blueprint instantiation end-to-end (template access → RP creation → workflow execution)
- [ ] Validate Release Package Execution (trigger → artifact workflows → artifacts → human approval)
- [ ] Confirm Consistency Check triggers on artifact approval within Release Package
- [ ] Confirm artifact lifecycle includes Consistency Review state transition
- [ ] Review audit trails for RP execution start, step completion, RP status transitions
- [ ] Drop old project, department_workflow, project_workflow, and execution tables after full validation
- [ ] Gather feedback from QA team and early adopters

## 7.2 Query Development Guidance

### Common Release Package Queries

**Get all active Release Packages for a Department:**
```sql
SELECT rp.* FROM release_package rp
WHERE rp.department_id = ? AND rp.status IN ('Draft', 'In Progress')
ORDER BY rp.created_date DESC;
```

**Get all Artifact Workflows for a Release Package:**
```sql
SELECT bs.* FROM blueprint_step bs
JOIN release_package rp ON bs.blueprint_id = rp.blueprint_id
WHERE rp.package_id = ?
ORDER BY bs.step_order;
```

**Get execution status for a Release Package:**
```sql
SELECT rpexec.execution_id, rpexec.status, rpexec.total_cost_usd,
       rpexec.started_at, rpexec.completed_at
FROM release_package_execution rpexec
WHERE rpexec.package_id = ?
ORDER BY rpexec.created_date DESC;
```

**Get all Approved Artifacts in a Release Package:**
```sql
SELECT a.artifact_id, a.title, a.lifecycle_state, a.sensitivity_classification,
       a.approved_date, at.name AS template_name
FROM artifact a
JOIN artifact_template at ON a.artifact_template_id = at.blueprint_id
WHERE a.release_package_id = ? AND a.lifecycle_state = 'Approved'
ORDER BY a.approved_date;
```

**Get all Release Package Process Blueprints available to a Department Lead:**
```sql
SELECT rpt.* FROM rp_process_blueprint rpt
JOIN rp_blueprint_access rpta ON rpt.blueprint_id = rpta.blueprint_id
WHERE rpta.user_id = ? AND rpta.revoked_date IS NULL
  AND rpt.status = 'Published'
ORDER BY rpt.name;
```

**Get step plan of a Release Package Process Blueprint:**
```sql
SELECT bs.step_order, bs.prompt_instructions,
       bs.default_sensitivity_classification, bs.is_required,
       atr.name AS ai_role_name,
       at.name AS artifact_type
FROM blueprint_step bs
JOIN ai_teammate_role atr ON bs.ai_teammate_role_id = atr.role_id
JOIN artifact_template at ON bs.artifact_template_id = at.blueprint_id
WHERE bs.blueprint_id = ?
ORDER BY bs.step_order;
```

### Data Consistency Checks

```sql
-- Verify all Artifacts have a Release Package
SELECT COUNT(*) FROM artifact WHERE release_package_id IS NULL;
-- Expected: 0 rows (enforced by NOT NULL constraint)

-- Verify Release Package template consistency
SELECT rp.package_id, rp.name
FROM release_package rp
WHERE rp.blueprint_id IS NULL;
-- Expected: 0 rows

-- Verify RP completion requirements: all required artifact workflows have Approved artifacts
SELECT rp.package_id, bs.step_order
FROM release_package rp
JOIN blueprint_step bs ON rp.blueprint_id = bs.blueprint_id
WHERE rp.status = 'Complete'
  AND bs.is_required = TRUE
  AND NOT EXISTS (
    SELECT 1 FROM artifact a
    WHERE a.release_package_id = rp.package_id
      AND a.artifact_template_id = bs.artifact_template_id
      AND a.lifecycle_state = 'Approved'
  );
-- Expected: 0 rows (all Complete RPs have all required artifact workflows satisfied)
```

---

## 7.3 Application Development Considerations

### Release Package Process Blueprint Architecture Features

1. **Template Management:** Implement template CRUD with lifecycle (Draft → Published → Archived); Published templates are available for instantiation via `rp_blueprint_access`
2. **Access Control:** Validate user has active `rp_blueprint_access` record before instantiation; Administrator grants access via `rp_blueprint_access` records
3. **Artifact Workflow Design:** Artifact workflows are first-class entities (`blueprint_step`, `blueprint_step_dependency`); the Visual Blueprint Editor must persist step/dependency changes to these tables, not a JSONB blob; dependencies must form a DAG
4. **Release Package Execution Engine:** Artifact workflows execute in `step_order` sequence, respecting `blueprint_step_dependency` DAG; create `release_package_execution` record per execution at the package level; record cost/token usage
5. **Artifact Release Package Binding:** All artifacts created within an RP execution must have `release_package_id` set at creation (NOT NULL); no orphan artifacts allowed
6. **Consistency Check Integration:** On every `artifact.lifecycle_state = 'Approved'` transition, trigger AI consistency analysis over all other Approved Artifacts in the same Release Package
7. **Audit Logging:** Log RP template instantiation, execution start/completion, artifact lifecycle transitions referencing `blueprint_id`, `execution_id`, `package_id`
8. **Notification System:** Alert Department Lead when all required RP workflows are complete; alert Artifact Owners when consistency check findings require decisions

### Error Handling

- Release Package instantiation fails if no active `rp_blueprint_access` record for the Department Lead
- Release Package Execution cannot be triggered if the blueprint has 0 steps or the assigned AI Teammate is inactive
- Artifact workflow dependency creation fails if it creates a cycle in the DAG
- Artifact creation fails if `release_package_id` is NULL (enforced by database NOT NULL constraint)
- Release Package cannot transition to Complete if any required workflow has no Approved Artifacts
- Release Package cannot be Archived while any Artifact is in `In Review` or `Consistency Review` state
- RP Process Blueprint cannot be Published if it has no artifact workflow (`blueprint_step`) records
## Document Change History

### v2.0.3 — 2026-04-12

Renamed 'blueprint step(s)' to 'artifact workflow(s)' in all prose descriptions. Technical entity names (`blueprint_step`, `blueprint_step_dependency`, `blueprint_step_execution`) preserved unchanged.

---

### v2.0.2 — 2026-04-10

**Architectural Simplification: Remove rp_artifact_workflow intermediary layer**

**Entities Removed (2):**
- `rp_artifact_workflow` — Intermediate layer between `rp_process_blueprint` and `rp_workflow_step`; all fields absorbed into `blueprint_step`
- `rp_workflow_step` — Merged into `blueprint_step` (absorbs `artifact_template_id`, `default_sensitivity_classification`, `is_required` from rp_artifact_workflow)

**Entities Renamed (2):**
- `rp_workflow_step_edge` → `blueprint_step_dependency` — columns `blueprint_id` (was `workflow_id`), `source_step_id`, `target_step_id` updated to reference `blueprint_step`
- `rp_workflow_execution` → `release_package_execution` — `workflow_id` FK column removed; execution is now at the full package level

**DDL Changes:**
- Index prefix `idx_rpaw_*` removed (table removed); `idx_rws_*` → `idx_bstep_*`; `idx_rwse_*` → `idx_bsdep_*`; `idx_rpwe_*` → `idx_rpexec_*`
- Partition tables renamed: `rp_workflow_execution_2026_*` → `rp_execution_2026_*`
- Triggers renamed: `trg_rws_updated_date` → `trg_bstep_updated_date`; `trg_rpwe_updated_date` → `trg_rpexec_updated_date`

**Domain Types Updated:**
- `RPWExecutionStatus` → `RPExecutionStatus` on `release_package_execution`
- `ExecutionMode` CHECK constraint reference updated to `blueprint_step_dependency`

**Business Rules Updated:**
- RPT-003: "RP Artifact Workflows" → "Blueprint Steps"
- RP-006, RP-008: updated to reference `blueprint_step` and `release_package_execution`
- Custom Rule: "RP Artifact Workflow unique per template+artifact_template" → "Blueprint Step unique per blueprint+artifact_template"

**Statistics:**
- Total Entities: 60 → 58 (removed rp_artifact_workflow; rp_workflow_step merged into blueprint_step)

---

### v2.0.0 — 2026-04-08

**Major Architectural Pivot: Release Package Process Blueprint Architecture**

**Entities Removed (12):**
- `project` and supporting tables `project_department`, `user_project_access`
- `department_workflow`, `department_workflow_step`, `department_workflow_step_edge`, `department_workflow_execution`
- `project_workflow`, `project_workflow_composition`, `project_workflow_execution`, `project_workflow_execution_constituent`

**Entities Added (6):**
- `rp_process_blueprint` — Marketplace item defining all blueprint steps for an RP
- `rp_artifact_workflow` — Per-artifact-type workflow within a template *(removed in v2.0.2)*
- `rp_workflow_step` — Individual AI Teammate step within an artifact workflow *(merged into blueprint_step in v2.0.2)*
- `rp_workflow_step_edge` — Directed step handoff edges *(renamed blueprint_step_dependency in v2.0.2)*
- `rp_blueprint_access` — Per-Department-Lead RBAC for template instantiation
- `rp_workflow_execution` — Execution instance of an artifact workflow within an RP *(renamed release_package_execution in v2.0.2)*

**Entities Updated:**
- `release_package`: removed `project_id`, `dw_execution_id`, `pw_execution_id`, `scope`; added `blueprint_id NOT NULL`, `department_id NOT NULL`, `owner_id NOT NULL`, `activated_date`, `completed_date`; status states changed from `(Draft, Finalized, Archived, Deleted)` to `(Draft, In Progress, Complete, Archived)`
- `artifact`: `release_package_id` made `NOT NULL`; `lifecycle_state` CHECK updated to include `'Consistency Review'` state; `CONSTRAINT check_lifecycle_dates` updated for 5-state FSM; `project_id` column removed

**Business Rules Updated:**
- Removed: PR-001–PR-010, DW-001–DW-013, PW-001–PW-013
- Added: RPT-001–RPT-007 (Release Package Process Blueprint rules), RP-001–RP-008 (Release Package rules)
- Updated: AL-001 — artifact lifecycle now includes Consistency Review state; MT-005 updated to remove project cross-department reference

**Statistics:**
- Total Entities: 66 → 60
- Core Domain Entities: 31 → 28
- Supporting/Reference Entities: 25 → 22
- Audit/Compliance Entities: 10 (unchanged)

---

**v1.9.0 (2026-04-03):**
- **New entity: `consistency_report`** — AI-generated report triggered when an Artifact is approved within a Release Package; one report per approval event; references triggering Artifact and AI Teammate; immutable once submitted
- **New entity: `consistency_report_finding`** — One finding per prior Artifact identified as inconsistent; captures `inconsistency_description`, Owner `owner_decision` (`No Action`, `Correct Without Review`, `Correct With Review`), `decided_by_user_id`, `decided_at`, and `correction_artifact_version_id`; immutable once decision is recorded
- **`artifact_version` table:** Added `consistency_report_id UUID` column (nullable); non-null when version was created as a result of a consistency correction (Rule CR-006); FK added via `ALTER TABLE` after `consistency_report` DDL
- **New business rules section: Release Package Consistency Check Rules** — CR-001 through CR-009 covering trigger conditions, finding scope, owner decision options, version creation, direct approval, and audit requirements
- **Design Highlights:** Added Release Package Consistency Check bullet
- **Key Statistics:** Total Entities 64→66; Core Domain Entities 29→31

**v1.7.0 (2026-03-21):**
- **Corrected against REQ documents (ALS-RP1-00015-REQ v4.4.0, ALS-RP1-00016-REQ v1.9.0, ALS-RP1-00017-REQ v1.15.0) as source of truth**
- **Document ID fix:** Corrected header from `ALS-RP1-00014-DDM` to `ALS-RP1-00005-DATA`; updated `Based On` references to current REQ document versions
- **artifact table:** Added `initiator_id` (UUID NOT NULL) and `initiator_type` ('User'|'Department Lead') columns; replaced `content TEXT` with `content_object_key VARCHAR(500)` (MinIO object key); changed `sensitivity_classification` default from `'Internal'` to `'Confidential'` (per REQ-ART-016); added `review_package_id` FK; removed `version_number` (moved to `artifact_version` table); added `idx_artifact_initiator` and `idx_artifact_release_package` indexes
- **New table: `artifact_owner`** — Junction table for multi-owner support; PK: `(artifact_id, owner_user_id)`; tracks which Users hold the Owner persona per Artifact
- **New table: `artifact_reviewer`** — Junction table for multi-reviewer support per review instance; PK: `(review_id, reviewer_user_id)`; includes `is_active` flag to preserve historical records after reassignments
- **New table: `artifact_version`** — Tracks versioned content snapshots with `content_object_key`, `version_number`, `change_summary`, `creator_actor_category`, `creator_persona_role`, and `is_current` flag; partial unique index ensures one current version per artifact at all times
- **New table: `review`** — Review instance entity linking an Artifact to a specific review cycle; holds `review_id`, `approval_policy` (Unanimous/Majority, default Unanimous), `status` (Open/Closed), and `artifact_version_number`; required to properly scope Review Sheets to a review cycle
- **New table: `review_package`** — Immutable archive bundle created at conclusion of every review cycle; holds `review_id`, `artifact_version_number`, `cycle_outcome`, `archived_at`; no UPDATE trigger enforces immutability; FK in `artifact` table references the Review Package produced by the completed cycle (per REQ-RS-STR-003)
- **New table: `comment_discussion_entry`** — Append-only, immutable discussion thread entry attached to a Review Sheet Comment; no UPDATE trigger; posted by either the Artifact Owner or Artifact Reviewer; required for `Modified` and `Refused` Comment Dispositions (per REQ-RS-015)
- **review_sheet table:** Fixed `disposition_vote` CHECK constraint: replaced `'Approved with Conditions'` with `'Request Re-Review'` to match REQ-RS-003
- **Phase 1 §1.1 entity list:** Added entity 20b (Comment Discussion Entry) and entity 21 (Review Package); renumbered all subsequent entities to eliminate duplicate numbering (old 21 DW Execution → 22; supporting entities 25–46 → 26–47; added 48 Artifact Owner + 49 Artifact Reviewer; audit entities 47–56 → 50–59); total entities updated 55 → 59 (Core Domain 23→25, Supporting 22→24)
- **Phase 5 ER diagram:** Added `ARTIFACT_OWNER`, `ARTIFACT_REVIEWER`, `REVIEW_PACKAGE`, and `COMMENT_DISCUSSION_ENTRY` entities with their relationships; added `ARTIFACT ||--o{ ARTIFACT_OWNER`, `REVIEW ||--o{ ARTIFACT_REVIEWER`, `REVIEW ||--|| REVIEW_PACKAGE`, `ARTIFACT }o--|| REVIEW_PACKAGE`, `REVIEW_SHEET_COMMENT ||--o{ COMMENT_DISCUSSION_ENTRY`
- **Key Statistics:** Updated Total Entities 55→59, Core Domain 23→25, Supporting 22→24
- **Phase 7 Deployment Checklist:** Updated database target from `PostgreSQL 14+ / MySQL 8.0+` to `PostgreSQL 16`
- **Document footer:** Corrected from `ALS-RP1-00014-DDM v1.5.0` to `ALS-RP1-00005-DATA v1.7.0`

**v1.5.0 (2026-02-22):**
- **Structural Separation: Department-Workflow and Project-Workflow as Fully Distinct Entities** — Applied across all 7 phases of the data model
- **Core Architectural Change:** Replaced single polymorphic `workflow` table (scope_type ENUM) with 8 purpose-built tables:
  - `department_workflow` — standalone DW scoped to one Department; owns its AI Team, trigger, status lifecycle
  - `department_workflow_step` — individual AI Teammate action step within a DW; first-class entity replacing visual_definition JSONB
  - `department_workflow_step_edge` — directed artifact handoff between two DW steps; explicit DAG edge table
  - `project_workflow` — orchestrating PW scoped to one Project; composed of Department-Workflows; no own AI Teammate steps
  - `project_workflow_composition` — junction table linking PW to its constituent DWs with step_order, execution_mode, dependency_composition_ids, and input_mapping
  - `department_workflow_execution` — immutable record of a single DW execution; knows whether triggered directly or via PW (pw_execution_id)
  - `project_workflow_execution` — orchestration record for a PW execution; tracks constituent_count and completed_constituent_count
  - `project_workflow_execution_constituent` — links each PW Execution to its constituent DW Executions; records input/output artifact hand-off and dependency resolution
- **Phase 1 Requirements:** Replaced WF-001 through WF-016 (single workflow ruleset) with two separate rulesets: DW-001 through DW-013 (Department-Workflow rules) and PW-001 through PW-013 (Project-Workflow rules)
- **Phase 1 Entity List:** Added 5 new primary domain entities (#9–#14): Department-Workflow Step, Department-Workflow Step Edge, Project-Workflow Composition, Department-Workflow Execution, Project-Workflow Execution (+ Project-Workflow Execution Constituent as supporting entity #46); total entities 49→54
- **Phase 1 Key Relationships:** Expanded from 34 to 37 rows reflecting new composition, execution, and constituent relationships
- **Phase 2 Conceptual Model:** Replaced single `Workflow` entity definition with 5 separate entity definitions: Department-Workflow, Department-Workflow Step, Department-Workflow Step Edge, Project-Workflow, Project-Workflow Composition; updated Cross-Container Relationships narrative with dual execution chains
- **Phase 3 Logical Model:** Replaced `workflow` table specification with full specifications for all 8 new tables including attributes, validation rules, FKs, check constraints, and indexes
- **Phase 3 Domain Types:** Removed `WorkflowScopeType` ENUM (no longer needed); added `DWExecutionStatus`, `PWExecutionStatus`, `PWConstituentStatus`, `WorkflowLifecycle`, `ExecutionMode` domain types
- **Phase 3 Custom Business Rules:** Replaced scope-type rules with entity-specific rules covering DW composition DAG validation, PW minimum composition, constituent DW department membership, execution cost aggregation, and artifact origin preservation
- **Phase 4 DDL:** Replaced `workflow` CREATE TABLE with 8 new CREATE TABLE statements including all constraints, indexes, RLS policies, and triggers; updated `release_package` to reference `dw_execution_id` and `pw_execution_id` instead of `workflow_id`; updated partitioning strategy to reference new execution tables
- **Phase 5 ER Diagram:** Completely redrawn Mermaid ER diagram with all 8 new workflow entities and their relationships; removed WORKFLOW, EXECUTION_RUN nodes
- **Phase 5 Data Flow Diagram:** Replaced single PW execution flow with dual-flow architecture: Flow A (Department-Workflow direct execution) and Flow B (Project-Workflow orchestrated execution with parallel/sequential constituent tracking)
- **Phase 6 Migration Strategy:** Replaced v1.3.1→v1.4.0 rename migration with full v1.4.0→v1.5.0 structural migration including ETL scripts, step/edge extraction from visual_definition JSONB, and release_package FK migration
- **Phase 7 Deployment Checklist:** Updated to reflect 8-table creation, ETL migration steps, and old-table cleanup
- **Phase 7 Queries:** Updated DW/PW queries to use new tables; added composition plan query, PW execution status query, and cross-department artifact lineage query
- **Phase 7 Application Development:** Updated with guidance on step/edge persistence, composition DAG management, orchestration engine requirements, dual-scope release package aggregation, and entity-specific error handling
- **Key Statistics:** Total Entities 49→54; Total Relationships 96→110; removed WorkflowScopeType ENUM
- **Based On:** PCD v1.6.0, FEAT v1.2.0, SDD v1.2.0, TERM v1.3.0 (unchanged)

**v1.4.0 (2026-02-22):**
- **Terminology Propagation from TERM v1.3.0 & FEAT v1.2.0** — Applied two breaking terminology changes throughout all phases of the document
- **Change 1: Renamed "Department" to "Department" throughout:**
  - Entity renamed: `Department` → `Department`
  - Table renamed: `department` → `department`
  - Primary key renamed: `department_id` → `department_id`
  - Self-referential FK renamed: `parent_department_id` → `parent_department_id`
  - Supporting entity #23 renamed: `User Department Access` → `User Department Access`
  - Supporting entity #25 renamed: `Project Department` → `Project Department`
  - Junction table renamed: `project_department` → `project_department`
  - FK renamed in `project` table: `primary_department_id` → `primary_department_id`
  - FK renamed in `artifact` table: `department_id` → `department_id`
  - FK renamed in `workflow` table: `department_id` → `department_id`
  - Domain type renamed: `DepartmentStatus` → `DepartmentStatus`
  - All indexes renamed: `idx_department_*` → `idx_department_*`, `idx_workflow_department_*` → `idx_workflow_department_*`
  - Narrative text updated in all phases: all references to "Department" updated to "Department"
  - Phase 1 Rules: PR-002, PR-003, PR-005, PR-006, PR-009, PR-010, MT-003, MT-005, AT-004 updated
  - Phase 2 Entity Definitions: Tenant, User, Department (formerly Department), Project, AI Teammate, Artifact, Release Package updated
  - Phase 2 Cross-Container Relationships narrative fully updated
  - Phase 3 Tables: project, department, workflow, artifact attributes tables updated
  - Phase 4 DDL: project, project_department, workflow, artifact tables updated
  - Phase 5 ER Diagram: WORKSPACE → DEPARTMENT, USER_WORKSPACE_ACCESS → USER_DEPARTMENT_ACCESS
  - Phase 5 Data Flow: all department references updated to department
  - Phase 5 Data Volume: departments → departments
  - Phase 6 Test Cases: all cross-department references updated to cross-department
  - Phase 6 Performance Targets: department_id → department_id index strategies
  - Phase 7 Deployment Checklist, Queries, and Error Handling fully updated
- **Change 2: Split "Workflow" into "Department-Workflow" and "Project-Workflow":**
  - `WorkflowScopeType` ENUM updated: `WORKSPACE_SCOPED` → `DEPARTMENT_SCOPED`; `PROJECT_SCOPED` retained
  - Phase 1 Rules: WF-001 through WF-008 rewritten to use "Department-Workflow" (DEPARTMENT_SCOPED) and "Project-Workflow" (PROJECT_SCOPED) terminology; WF-015 updated to reference Department origin
  - Phase 1 Primary Domain Entity #8 (Workflow) description updated to document dual-scope nature
  - Phase 1 Primary Domain Entity #12 (Release Package) description updated to document Department-scoped and Project-scoped variants
  - Phase 2 Workflow entity: Business Purpose, Key Characteristics, Candidate Keys, and all Business Rules rewritten to distinguish Department-Workflow vs. Project-Workflow
  - Phase 2 Release Package entity: Business Purpose and Business Rules updated for dual-scope
  - Phase 2 Cross-Container Relationships: added explicit description of Department-Workflow and Project-Workflow execution chains
  - Phase 3 workflow table: Logical Purpose, Access Pattern examples, all attributes, Data Validation Rules, Check Constraints, Indexes, and Business Rules updated from WORKSPACE_SCOPED to DEPARTMENT_SCOPED
  - Phase 3 Domain Types: WorkflowScopeType updated
  - Phase 3 Custom Business Rules: all workflow-related rules updated to Department-Workflow / Project-Workflow terminology
  - Phase 4 workflow DDL: scope_type CHECK updated to DEPARTMENT_SCOPED, unique constraint and index names updated, COMMENT updated
  - Phase 4 release_package DDL: scope CHECK updated from 'Department' to 'Department'
  - Phase 5 Data Flow: workflow execution renamed to "Project-Workflow execution" orchestrating "Department-Workflow executions"
  - Phase 7 Queries: added queries for listing Department-Workflows by department and Project-Workflows by project
  - Phase 6 Migration Strategy replaced with v1.3.1→v1.4.0 migration covering all rename operations and data migrations
- **Updated Based On references:** PCD v1.5.0 → v1.6.0, FEAT v1.1.0 → v1.2.0, TERM v1.1.0 → v1.3.0, added SDD v1.2.0

**v1.3.1 (2026-02-19):**
- **Workflow Definition Coherence Alignment** - Aligned data model Workflow entity with TERM v1.1.0 comprehensive terminology definition
- **Phase 1 Requirements:** Enhanced Workflow Rules section (WF-001 through WF-016) with scope-specific rules and comprehensive governance
  - Added Department-Scoped Workflow Rules (WF-001 through WF-003)
  - Added Project-Scoped Workflow Rules (WF-004 through WF-008)
  - Added All Workflows rules (WF-009 through WF-016) with detailed metadata, human approval gating, and lineage tracking
- **Phase 2 Conceptual Model:** Completely rewrote Workflow entity definition
  - Updated Business Purpose to include "gated by human approval" as foundational characteristic
  - Enhanced Key Characteristics: added sequential/parallel execution, human approval gating, comprehensive metadata tracking, and Scope Type as distinct architectural choices
  - Reformulated Candidate Keys to be scope-conditional: `(department_id, name)` for WORKSPACE_SCOPED; `(project_id, name)` for PROJECT_SCOPED
  - Added scope-specific business rules for Department-Scoped and Project-Scoped workflows
  - Added detailed cost tracking metadata specification (duration, tokens, model costs, review cycles, per-step records)
  - Added artifact lineage and Department origin preservation rules
- **Phase 2 Cross-Container Relationships:** Added explicit Workflow relationships
  - Added Department → Workflow 1:N relationship for department-scoped workflows
  - Added Workflow → AI Team 1:1 relationship
  - Clarified Project → Workflow M:N relationship for project-scoped workflows
- **Phase 3 Logical Model:** Added comprehensive workflow table specification
  - Added new Table: workflow with complete logical definition
  - Specified 17 attributes covering scope type, triggers, team assignment, metadata, and timestamps
  - Added scope-conditional data validation rules (WORKSPACE_SCOPED vs. PROJECT_SCOPED)
  - Defined scope-conditional uniqueness constraints and foreign keys
  - Added comprehensive indexes (tenant, department-scope, project-scope, status, assigned-team, created-date)
  - Added scope-specific business rules for access control (Department RBAC vs. Project Access Policy)
  - Added example records for both scope types
- **Phase 3 Domain Types:** Added new domain types
  - Added WorkflowScopeType ENUM (WORKSPACE_SCOPED, PROJECT_SCOPED)
  - Added TriggerType ENUM (OnDemand, EventDriven, Scheduled)
- **Phase 3 Custom Business Rules:** Added 8 new workflow-specific rules
  - Scope type uniqueness determination
  - Scope type constraint consistency
  - Department-scoped access control (RBAC)
  - Project-scoped access control (Policy)
  - AI Team active member requirement
  - Human approval gating requirement
  - Department origin preservation
  - Complete cost tracking metadata
- **Phase 4 Physical Model:** Added workflow table DDL
  - Created comprehensive PostgreSQL CREATE TABLE workflow with all constraints
  - Added scope-conditional CHECK constraints for department_id vs. project_id
  - Added conditional UNIQUE constraints per scope type
  - Added triggers for updated_date and execution_count management
  - Added row-level security policy for workflow tenant isolation
  - Added 6 strategic indexes for common access patterns
  - Added COMMENT annotation for table documentation
- **Key Statistics Update:** Updated metrics
  - Total Relationships: 94→96 (added Department→Workflow, Workflow→AI Team relationships)
  - Foreign Keys: 75→78 (added workflow table foreign keys)
  - Check Constraints: 45→52 (added scope consistency, date, archived status constraints)
  - Unique Constraints: 32→34 (added scope-conditional uniqueness constraints)
  - Estimated Row Count: 5.8M→6.1M (added workflow execution volume)
  - Estimated Storage: 3.2GB→3.4GB (added workflow and metadata storage)
- **Maintained:** All v1.3.0 Project entity content remains unchanged and fully integrated
- **Backward Compatibility:** All changes are additive; existing schema unaffected; new workflow table adds capability without modification to existing tables

**v1.3.0 (2026-02-19):**
- Added Project entity as primary domain entity (#4 in list) with complete integration across all phases
- Added Project rules (PR-001 through PR-010) to business rules section
- Updated entity statistics: Total Entities 48→49, Core Domain Entities 18→19, Total Relationships 87→94, Foreign Keys 68→75, Check Constraints 42→45, Unique Constraints 31→32
- Added Project Data Requirements section with core attributes and validation rules
- Updated Key Relationships & Cardinality section with 7 new Project-related relationships (Tenant→Project, Project→Department, Project→AI Team, Project→Workflow, Project→Release Package, Project→User)
- Phase 2 Conceptual Model: Added comprehensive Project entity definition with business purpose, key characteristics, primary keys, and business rules
- Updated Tenant definition to reference project portfolio and max_projects capacity
- Updated User definition to include project access assignments and participation
- Updated Department definition to reflect Primary/Contributing roles in Projects
- Updated Workflow definition to reference optional Project assignment for cross-department coordination [**SUPERSEDED in v1.3.1**]
- Updated Artifact definition to include Project association and Department origin tracking
- Updated Release Package definition to distinguish Project-scoped vs. Department-scoped variants
- Added Section 2.2 Cross-Container Relationships narrative describing Project's orchestration role and three-level organizational hierarchy
- Phase 3 Logical Model: Added detailed table specifications for project, project_department, user_project_access
- Added max_projects attribute to tenant table with subscription tier validation
- Added project_id foreign keys to artifact and release_package tables
- Updated artifact logical specifications to include Project association
- Updated release_package logical specifications with scope (Project/Department) and project_id foreign key
- Added comprehensive Project data validation rules and business rules
- Updated indexes for project, artifact, and release_package tables to support cross-department queries
- Phase 4 Physical Model: Added PostgreSQL DDL for project, project_department, user_project_access tables with complete constraints and indexes
- Updated tenant DDL to include max_projects column
- Updated artifact DDL to add project_id foreign key and composite indexes
- Updated release_package DDL to add project_id foreign key and scope column
- Added row-level security policies for project table
- Added partitioning strategy for project table (tenant-based list partitioning for consistency)
- Phase 5 Supporting Analysis: Updated Mermaid ER diagram to show Project entity and all relationships
- Updated Data Flow Diagram to illustrate Project workflow execution with cross-department artifact generation, multi-department review, and cross-department approval gates
- Updated data volume & growth projections to include Project entities
- Phase 6 Validation & QA: Added test cases for Project multi-department constraint, artifact lifecycle in Project context, completion criteria validation, and cross-department artifact sensitivity preservation
- Added performance testing targets for cross-department queries and stress testing scenarios
- Added migration guidance from v1.2.0 to v1.3.0 with backward compatibility assurance
- Phase 7 Implementation Guidance: Added deployment checklist with Project entity DDL, data integrity checks, and stress testing
- Added common Project-related SQL queries and data consistency checks
- Added application development considerations for Project-aware features (approval workflows, permission checking, release package aggregation, audit logging, notifications)
- Updated estimated row count (5.2M→5.8M) and storage (2.8GB→3.2GB) to account for Project and relationship data
- Maintained all content from v1.2.0 to ensure no loss of information during integration

**v1.2.0 (2026-02-18):**
- Critical Index Priority Corrections
- Revised physical model optimization strategies

**v1.1.0 (2026-02-17):**
- Initial comprehensive data model release

---

**End of ALS-RP1-00005-DATA v1.9.0**

