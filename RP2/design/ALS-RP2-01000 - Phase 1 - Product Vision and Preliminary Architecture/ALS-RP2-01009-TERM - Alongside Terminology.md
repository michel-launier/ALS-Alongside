# Alongside Terminology & Glossary

**Document ID:** ALS-RP2-01009-TERM  
**Revision:** 1  
**Status:** Draft  
**Phase:** 1 — Product Vision and Preliminary Architecture  
**Date Created:** 2026-06-18  
**Date Modified:** 2026-06-18  
**Produced By:** Implementation Manager (AI)  
**Approved By:** —  

**Inputs:**
| Document ID | Revision | Title |
|:---|:---:|:---|
| ALS-RP2-01001-PCD | 1 | Product Concept Document |

**References:**
- ALS-RP1-00002-SDD — Alongside Data Model
- ALS-RP1-00009-FEAT — Alongside Feature Description

---

## Document Purpose & Scope

This document provides a comprehensive, unified glossary of all terminology used in the Alongside platform. Terms are organized by conceptual category and include:
- Formal definitions appropriate for technical and business audiences
- Business context explaining why each concept matters
- Technical characteristics and implementation details
- Relationships to other key concepts
- Real-world examples demonstrating practical usage

This glossary serves as the authoritative reference for Alongside terminology across all product documentation, development, and business discussions.

---

## Table of Contents

1. [Core Organizational Concepts](#core-organizational-concepts)
   - AI Role
   - AI Teammate *(actor category)*
   - AI Team
   - AI Workforce
   - **Platform Actor Categories** *(new)*
   - **User** *(new)*
   - **Department Lead** *(new)*
   - **Administrator** *(new)*
2. [Department & Project Management](#department--project-management)
3. [Workflow & Execution Concepts](#workflow--execution-concepts)
   - Department-Workflow
   - Project-Workflow
4. [Artifact Management](#artifact-management)
   - Artifact Template
   - Artifact Version
   - Artifact Dependency
   - **Textual Artifact** *(new)*
   - **Artifact Lifecycle Personas** *(new)*
   - **Initiator** *(new)*
   - **Reviewer** *(new)*
   - **Owner** *(new)*
   - **Consumer** *(new)*
5. [Tools & Features](#tools--features)
6. [Privacy & Access Control](#privacy--access-control)
7. [Human Oversight & Approval](#human-oversight--approval)
8. [Billing & Execution](#billing--execution)
9. [Compliance & Governance](#compliance--governance)

---

# 1. Core Organizational Concepts {#core-organizational-concepts}

## **AI Role**

**Definition:** A blueprint template defining functional responsibilities, decision-making authority, output quality standards, and default behaviors for a specific organizational function. Analogous to a formal job description in traditional organizations. AI Roles serve as the template from which named AI Teammates are instantiated.

**Purpose & Scope**
- Defines the core competencies and responsibilities for a specific role (e.g., Finance Lead, Marketing Specialist, Engineering Architect, HR Recruiter)
- Establishes default system prompts, behavior guidelines, and experience level expectations
- Provides reusable template for creating multiple AI Teammate instances with different configurations
- Stored in Marketplace for organizational discovery and reuse across tenants

**Technical Characteristics**
- Each Role has a unique identifier within a Tenant
- Includes default system prompt defining role-specific instructions and constraints
- Contains default behavior guidelines documenting how the role should interact with other roles
- Specifies default experience level (Junior, Mid, Senior, Expert) applicable to instances
- Can be published to Marketplace for other organizations to use
- Role deactivation doesn't affect existing AI Teammate instances created from that Role
- Tracks version history of prompt and behavior guideline updates

**Key Characteristics**
- Predefined role description with clear functional scope
- Default system prompt and behavioral guidelines
- Default experience level and token allocations
- Reusable across multiple tenant instantiations
- Can be customized at instantiation time

**Business Rules**
- Role belongs to one Tenant (or is global for Marketplace)
- Multiple AI Teammates can be instantiated from same Role with different configurations
- Each AI Teammate instance can override role defaults (personality, experience level, system prompt)
- Role deactivation doesn't affect existing teammates; historical execution data remains queryable

**Example Implementations**
- "Finance Lead Role" — Handles financial analysis, forecasting, budget review
- "Marketing Specialist Role" — Creates content, analyzes campaigns, generates reports
- "Engineering Architect Role" — Designs systems, reviews code artifacts, documents architecture decisions
- "HR Recruiter Role" — Screens resumes, schedules interviews, generates offer letters

**Relationship to Other Concepts**
- Roles are instantiated into AI Teammates (1:N relationship)
- Roles can be published to Marketplace for other tenants to use
- Roles are stored in Marketplace along with associated Prompt Templates and Artifact Templates
- Multiple Roles are assembled into AI Teams for complex projects

---

## **AI Teammate** *(Platform Actor Category)*

**Definition:** A named, persistent instance of an AI Role with unique personality, experience level, data access privileges, and behavioral configuration. Represents a configurable AI agent within an organization with consistent identity, context memory, and predictable behavior patterns. As a **Platform Actor**, AI Teammates can generate Artifact content through Workflow execution but cannot serve as Initiator, Owner, Reviewer, Department Lead, or Administrator. See also: [Platform Actor Categories](#platform-actor-categories).

**Purpose & Scope**
- Represents a specific, named AI agent within an organization (e.g., "Maya" the Finance Lead, "Marcus" the Operations Manager)
- Provides consistent, relationship-based collaboration partner with stable identity and behavior
- Maintains context across multiple interactions and workflows
- Enables accountability and attribution of AI-generated outputs
- Serves as the primary unit of AI workforce composition

**Technical Characteristics**
- Unique name within Tenant (identity)
- Personality and behavioral guidelines (text describing interaction style, decision-making approach)
- Experience level (Junior, Mid, Senior, Expert) affecting cost multipliers and capability access
- Data access scoped to assigned Departments (explicit, not inherited)
- LLM model configuration (model name, temperature for creativity/determinism, token limits)
- Status (Active, Inactive, Archived) controlling availability
- System prompt stored separately; can be customized per AI Teammate
- Cost per 1K tokens based on experience level and LLM model

**Key Business Characteristics**
- Persistent identity: same name and behavior across interactions
- Relationship-based: users develop understanding of each AI Teammate's capabilities
- Accountable: all outputs attributed to specific AI Teammate
- Context-aware: maintains memory of previous interactions and organizational context
- Configurable: experience level, data access, system prompt can be customized
- Manageable: can be activated, deactivated, or archived without losing historical data

**Business Rules**
- AI Teammate must be instantiated from exactly one AI Role
- Name must be unique within Tenant (organizational identity)
- Department access is explicit (not inherited from Role)
- Experience level affects cost (Junior multiplier 1.0x, Mid 1.5x, Senior 2.5x, Expert 3.5x)
- Cannot self-approve artifacts; only humans can approve
- Multiple AI Teammates can be created from same Role with different configurations
- Deactivation is soft-delete; historical execution data remains queryable for audit

**Example Implementations**
- "Maya" — Instantiated from Finance Lead Role, experience level Senior (2.5x cost), access to Engineering and Finance Departments, personality "precise and analytical"
- "Marcus" — Instantiated from Operations Manager Role, experience level Mid (1.5x cost), access to Operations and Finance Departments, personality "process-oriented and collaborative"
- "Sage" — Instantiated from Engineering Architect Role, experience level Expert (3.5x cost), access to Engineering and Product Departments, personality "innovative and detail-oriented"

**Relationship to Other Concepts**
- Instantiated from exactly one AI Role (1:1 to Role)
- Member of AI Teams for cross-functional projects (M:N relationship)
- Generates Artifacts through Workflow execution
- Participates in Conversations with Users
- Cannot approve artifacts but can be assigned to review and modify them
- Can be assigned to multiple Workflows and Projects

**Comparison to AI Role**
- Role = Template/Blueprint (like a job description)
- AI Teammate = Instance/Person (like an actual employee with that job)
- Multiple AI Teammates can share same Role but have different names, personalities, and access levels

---

## **AI Team**

**Definition:** A collaborative group of AI Teammates assembled for specific projects or workflows requiring interdisciplinary expertise and coordinated execution. Similar to a project team in traditional organizations.

**Purpose & Scope**
- Enables multi-disciplinary collaboration for complex initiatives
- Allows AI Teammates to work together with clear role delineation
- Supports hand-off workflows where one AI Teammate's output becomes another's input
- Provides centralized management of AI resources for specific projects

**Technical Characteristics**
- Unique identifier within Tenant
- Ordered collection of AI Teammates with defined roles/responsibilities within the team
- Can span multiple Departments (each member typically focused on their Department)
- Optional team-level instructions or constraints
- Status (Active, Inactive, Archived)
- Can be assigned to one or more Workflows or Projects

**Key Characteristics**
- Composed of multiple AI Teammates from same or different Roles
- Cross-functional: members may specialize in different domains
- Coordinated: workflows orchestrate handoffs between team members
- Reusable: same team composition can be used for multiple workflows
- Persistent: team can continue across multiple executions

**Business Rules**
- Team must have at least 1 AI Teammate (typically 2+ for meaningful collaboration)
- All members must belong to same Tenant
- Team can be assigned to one or more Workflows/Projects
- Team status must be Active for workflow assignments
- Members retain their individual data access scopes (not expanded by team membership)

**Example Implementations**
- "Launch Team Alpha" — Maya (Finance), Marcus (Operations), Sage (Engineering) — coordinating product launch across departments
- "Content Creation Team" — Marketing Specialist, Design Lead, Editor — producing integrated marketing assets
- "Compliance Team" — Legal Lead, Finance Lead, Security Lead — ensuring cross-department compliance with regulations
- "Product Development Team" — Product Manager, Engineering Lead, Design Lead, QA Lead — building new features with integrated review

**Relationship to Other Concepts**
- Composed of AI Teammates (1:N relationship)
- Assigned to Workflows (1:N relationship; one team to multiple workflows)
- Assigned to Projects (1:1 relationship; each project has one AI Team)
- Orchestrates artifact hand-offs between team members
- Members can still be assigned to other workflows outside the team

---

## **AI Workforce**

**Definition:** The complete, coordinated ecosystem of AI Roles, AI Teammates, AI Teams, Workflows, and Release Packages within a single organization/Tenant. Represents the total AI capacity and capability structure of an organization.

**Purpose & Scope**
- Strategic asset representing organizational capacity expansion
- Enables viewing and managing AI resources as an integrated workforce
- Provides organizational-wide visibility into AI capabilities and execution
- Supports capacity planning and resource allocation across projects
- Enables cost tracking and ROI analysis of AI workforce investment

**Technical Characteristics**
- Scoped to single Tenant (organizational boundary)
- Includes all Roles, Teammates, Teams, Workflows, and Release Packages for the Tenant
- Supports hierarchical organization through Departments
- Tracks aggregate cost and execution metrics
- Supports workforce analytics and reporting

**Key Characteristics**
- Organizational asset with clear ownership and accountability
- Scalable: can grow from single AI Teammate to hundreds as organization scales
- Flexible: Roles and Teammates can be added, modified, or deprecated
- Traceable: all outputs and decisions attributed to specific AI Teammates
- Measurable: supports cost tracking, output quality metrics, and ROI analysis

**Business Rules**
- Each Tenant has one AI Workforce
- AI Workforce subject to Tenant subscription tier limits (max_ai_teammates)
- All Roles, Teammates, Teams belong to the Workforce
- Workforce can be grown, contracted, or restructured as needs change
- Historical workforce data retained even after deactivations for audit trail

**Example Implementations**
- Acme Corp Workforce (Pro tier, 50 max AI Teammates): 15 active AI Teammates across Finance, Operations, Marketing, Engineering
- StartUp Inc Workforce (Starter tier, 5 max AI Teammates): 5 active AI Teammates covering all organizational functions
- Enterprise Ltd Workforce (Enterprise tier, 500 max AI Teammates): 200+ active AI Teammates across dozens of departments and specialized roles

**Relationship to Other Concepts**
- Contains all AI Roles in the organization
- Contains all AI Teammates instantiated from those Roles
- Contains all AI Teams composed of those Teammates
- Executes all Workflows through teams and teammates
- Produces all Release Packages for the organization

---

## **Platform Actor Categories** {#platform-actor-categories}

**Definition:** The four mutually exclusive categories that classify every principal operating within the Alongside platform. Actor category determines the platform-wide identity type, privilege boundaries, and operational scope of an entity. It is distinct from an **Artifact Lifecycle Persona** (see Section 4), which is the role an actor assumes within the lifecycle of a specific Artifact.

**The Four Actor Categories**

| Actor Category | Type | Platform Privilege Level |
|---|---|---|
| **AI Teammate** | AI agent | Author artifacts only; no approval, override, or RBAC authority |
| **User** | Human | Standard access; Initiator, Reviewer, or Owner (Public/Internal artifacts) |
| **Department Lead** | Human | Elevated; restricted artifact operations scoped to designated Departments |
| **Administrator** | Human | RBAC privilege assignment only; no additional artifact operation authority |

**Key Scoping Rule:** Department Lead authority is strictly scoped to the Department(s) and sub-departments for which the actor holds the Department Lead designation. A Department Lead cannot perform restricted artifact operations on Artifacts belonging to Departments outside their designated scope.

**Actor-to-Persona Mapping:**

| Artifact Lifecycle Persona | Eligible Actor Categories |
|---|---|
| Initiator | User, Department Lead |
| Reviewer | User, Department Lead |
| Owner (Public / Internal Artifacts) | User, Department Lead |
| Owner (Confidential / Restricted Artifacts) | Department Lead only |
| Consumer | User, Department Lead, Administrator |

**Relationship to Other Concepts**
- Actor categories are assigned at onboarding and managed by Administrators via RBAC
- Department Lead designation is per-Department (an actor may be a Department Lead in one Department and a User in another)
- An Administrator who is also designated as a Department Lead holds both sets of privileges within that Department
- All actor actions are captured in the Audit Log with both actor category and persona role

---

## **User** *(Platform Actor Category)*

**Definition:** A regular human platform member with standard access privileges. Users participate in Artifact workflows as Initiators or Reviewers and consume Approved Artifacts within their permitted scope. Users cannot perform restricted Artifact operations (sensitivity classification changes, archival, restoration, approval overrides) unless also designated as a Department Lead for the relevant Department.

**Purpose & Scope**
- Participates in day-to-day Artifact creation and review workflows
- Consumes Approved Artifacts through search, RAG queries, and direct navigation
- Acts as Initiator (creates and revises Artifacts) or Reviewer (provides structured feedback)
- Can act as Owner for Artifacts with `Public` or `Internal` sensitivity classification

**Key Characteristics**
- Standard platform access within assigned Departments
- Cannot perform restricted Artifact privilege changes
- Cannot assign or revoke RBAC privileges
- Cannot act as Owner for `Confidential` or `Restricted` Artifacts unless also a Department Lead
- Multiple Departments may be assigned; privileges are the same in each

**Business Rules**
- A User must be a member of a Department to create or review Artifacts within it
- A User cannot approve their own Artifacts
- Elevated privileges (Department Lead, Administrator) must be explicitly granted by an Administrator
- User accounts are soft-deleted on deactivation; historical contributions and audit records are retained

**Relationship to Other Concepts**
- Users are assigned to Departments through RBAC (managed by Administrators)
- Users assume Artifact Lifecycle Personas (Initiator, Reviewer, Owner, Consumer) within specific Artifacts
- Users interact with AI Teammates through Conversations and Workflow triggers
- User activity is recorded in the Audit Log

---

## **Department Lead** *(Platform Actor Category)*

**Definition:** A human designated as the lead authority for one or more specific Departments (and their sub-departments). Department Leads hold elevated privileges within their designated scope, including the ability to perform restricted Artifact operations, override review decisions, and manage Artifact lifecycle boundaries. Department Lead authority is strictly scoped to the Department(s) for which the designation has been granted.

**Purpose & Scope**
- Acts as the accountable authority for Artifact quality, integrity, and lifecycle within their Departments
- Performs restricted Artifact operations: sensitivity classification changes, archival, restoration
- Overrides review decisions when business circumstances require it
- Acts as Owner for Artifacts of any sensitivity classification within their designated Departments
- Configures Department-level approval policies (Unanimous vs. Majority)

**Key Characteristics**
- Elevated privileges strictly scoped to designated Departments and sub-departments
- Cannot perform restricted operations on Artifacts outside their designated Departments
- Cannot assign or revoke RBAC privileges (that authority belongs exclusively to Administrators)
- A single actor may hold Department Lead designation for multiple Departments simultaneously
- An Administrator who is also a Department Lead holds both sets of privileges in the relevant Department

**Business Rules**
- Department Lead designation must be granted by an Administrator for each Department individually
- For `Confidential` Artifacts, the Owner must be a Department Lead of the Artifact's Department
- For `Restricted` Artifacts, final approval requires the Owner (Department Lead) plus one additional Department Lead of the same Department (dual approval)
- All Department Lead override actions require mandatory written justification and are recorded as elevated-priority audit events
- Department Lead status does not automatically cascade to sub-departments; it must be explicitly granted per Department

**Relationship to Other Concepts**
- Department Leads are designated by Administrators via RBAC
- Department Leads serve as Owner persona for Confidential and Restricted Artifacts
- Department Lead overrides are a distinct event type in the Audit Log
- Department Leads configure per-Department approval policies in the Artifact Review Wizard

---

## **Administrator** *(Platform Actor Category)*

**Definition:** A human responsible exclusively for assigning and revoking RBAC privileges for all actor types across the platform. The Administrator role confers no Artifact operation privileges beyond those of a standard User. Platform-wide governance authority is limited to identity and access management; Artifact-level authority requires a separate Department Lead designation.

**Purpose & Scope**
- Assigns and revokes RBAC roles (User, Department Lead, Administrator) for all actors
- Grants or revokes Department Lead designations for specific Departments
- Accesses platform-wide audit and compliance reports
- Does not perform Artifact creation, review, approval, or privileged lifecycle operations in their capacity as Administrator

**Key Characteristics**
- Exclusively responsible for RBAC management across the platform
- Holds no Artifact operation privileges beyond those of a standard User unless also designated as a Department Lead
- Can access platform-wide audit logs and compliance reports
- Does not override review decisions, modify sensitivity classifications, archive, or restore Artifacts unless also a Department Lead for the relevant Department

**Business Rules**
- Administrator designation is granted at the Tenant level (not per-Department)
- An Administrator acting on Artifacts must do so in their User or Department Lead capacity, not as Administrator
- There must be at least one Administrator per Tenant at all times
- Administrator actions on RBAC assignments are recorded in the Audit Log

**Relationship to Other Concepts**
- Administrators grant and revoke Department Lead designations
- Administrators grant and revoke User access to Departments
- Administrator activity in RBAC management is captured in the Audit Log
- Administrators can access compliance reports but do not generate Artifacts in this capacity

---

# 2. Department & Project Management {#department--project-management}

## **Department**

**Definition:** A logical, hierarchical container within a Tenant that segments organizational structure, artifact storage, access control, and AI Teammate scope. Represents a department, functional team, or project domain requiring similar professional expertise.

**Purpose & Scope**
- Represents a logical subdivision of a company, typically aligned with departments, functional teams, or project domains (e.g., Human Resources, Marketing, Accounting, Engineering, Product Management)
- Serves as the primary organizational boundary for RBAC enforcement, ensuring users can only access artifacts and interact with AI Teammates within their assigned departments
- Provides hierarchical nesting capability, allowing parent-child department relationships for multi-level organizational structures (maximum nesting depth: 10 levels)
- Groups related workflows, artifacts, artifact templates, and AI Teammate assignments that require similar professional expertise and domain knowledge
- Enables scoped access control, privacy classification inheritance, and isolated artifact management

**Technical Characteristics**
- Each Department is uniquely identified within a Tenant and has a name unique within its parent Department
- Maintains a reference to optional parent Department (null for root departments)
- All artifacts created within a Department inherit that Department's sensitivity classification policies and access control rules
- AI Teammates can be scoped to one or more Departments, restricting their data access and artifact visibility to those designated spaces
- Departments store metadata including creation timestamp, last modification timestamp, description, and archival status
- Status (Active, Inactive, Archived) controlling whether new artifacts and workflows can be created

**Key Business Characteristics**
- Organizational alignment: structure mirrors company departments
- Access boundary: RBAC enforced at department level
- Artifact container: holds all artifacts produced in that functional domain
- Workflow host: contains workflows aligned to that department's responsibilities
- Privacy boundary: artifacts inherit department-level sensitivity classification

**Business Rules**
- A Department must belong to exactly one Tenant; cross-tenant department access is prohibited at all levels
- Each Department contains independent workflows, artifacts, templates, and access policies
- Department membership is controlled via role-based access control (RBAC); users access only Departments for which they have explicit assignment
- Archived Departments prevent creation of new artifacts and workflow executions but preserve historical audit records
- Sensitivity classifications (Public, Internal, Confidential, Restricted) are enforced at the Department level, affecting all contained artifacts unless overridden per-artifact
- Department names must be unique within parent Department (or Tenant if root)
- Hierarchical nesting limited to 10 levels maximum
- Root departments have NULL parent; all non-root departments must reference valid parent

**Relationship to Other Concepts**
- Departments are contained within Tenants (1:N relationship)
- Departments contain Artifacts, Workflows, Artifact Templates
- Define scopes for AI Teammate access
- Can be Primary (owning) or Contributing in Projects
- Connected to Users through User Department Access (M:N relationship)

**Example Implementations**
- **Engineering Department** — Contains API documentation workflows, code review automation, architecture decision documentation; Engineers access and interact with AI Teammates scoped to this department
- **Marketing Department** — Contains campaign planning workflows, asset generation, social media scheduling; Marketers work with specialized AI Teammates
- **Finance Department** — Contains financial analysis, forecasting, budget review; Financial analysts interact with Finance-focused AI Teammates
- **Product Management Department** — Contains requirements documentation, roadmap planning, competitive analysis; Product managers coordinate cross-functional work

---

## **Project**

**Definition:** A formal container entity that organizes and coordinates cross-functional work across multiple Departments, aggregating related artifacts, workflows, Release Packages, and AI Team assignments to achieve cohesive business objectives that transcend individual departmental boundaries.

**Purpose & Scope**
- Represents a discrete, time-bounded or scope-bounded initiative requiring coordination and collaboration across multiple Departments and professional disciplines
- Enables centralized governance, tracking, and management of complex multi-department initiatives while preserving individual Department autonomy and access control
- Examples include: launching a new product (requiring Marketing, Engineering, Product, Design, and Sales coordination), company-wide compliance audit (requiring HR, Finance, Legal, and Operations), organizational restructuring (requiring all departmental participation), or cross-functional capability development program
- Serves as the primary organizational unit for multi-department artifact aggregation, Release Package versioning across phases, and cross-department accountability
- Provides semantic grouping and lineage tracking for artifacts, workflows, and release cycles across organizational boundaries, enabling complete project traceability

**Technical Characteristics**
- Each Project has a unique identifier within a Tenant and maintains a name, description, objectives, and status (Active, Completed, Archived)
- Projects maintain temporal metadata including creation date, target completion date, actual completion date, and milestone tracking for phased deliverables
- Projects are assigned a **Primary Department** (the owning/coordinating department) while remaining explicitly linked to all **Contributing Departments** involved in the initiative
- Projects maintain a collection of assigned **Workflows** (both department-specific and cross-functional workflows orchestrating inter-department collaboration)
- Projects aggregate multiple **Release Packages** to track versioned deliverables across project phases (discovery, planning, execution, refinement, delivery)
- Each Project maintains an **AI Team Assignment** defining which AI Teammates participate in Project execution, with department access granted across contributing Departments for project duration
- Projects record **Project Metadata**:
  - Objectives and success criteria (business goals the project aims to achieve)
  - Stakeholders and their roles (users, teams, or departments involved)
  - Timeline and milestones (planned phases and completion targets)
  - Budget allocation (cost tracking and authorization limits across departments)
  - Risk register (identified cross-department risks and mitigation strategies)
  - Dependencies (artifacts, data, or approvals required from specific Departments)
  - Completion Criteria (explicit checklist of objectives that must be satisfied before project can close)

**Key Business Characteristics**
- Cross-functional coordination: spans multiple departments/departments
- Unified governance: single approval structure for multi-department artifacts
- Phase-based versioning: Release Packages versioned across discovery, planning, execution, delivery phases
- Integrated timeline: manages milestones and dependencies across departments
- Clear ownership: designated Primary Department owns coordination
- Bounded scope: explicit completion criteria define project boundaries

**Access Control & Cross-Department Governance**
- Projects define a unified **Project Access Policy** that extends RBAC across contributing Departments for the project duration:
  - **Project Coordinators**: Department Leads from the Primary Department have project management authority and can coordinate across all contributing Departments
  - **Department Contributors**: Users and Department Leads retain their original Department RBAC roles but gain extended permissions to contribute Artifacts to the shared Project
  - **Cross-Department Visibility**: Project members have read access to Project-level artifacts and Release Packages regardless of department membership (subject to sensitivity classification)
- Projects enforce **Cross-Department Approval Gates**: Artifacts from multiple Departments may require coordinated approval at the Project level before inclusion in a Release Package
- All cross-department data access within Project context is logged to audit trail with explicit attribution to the Project and contributing Department

**Artifact & Release Package Organization**
- Projects aggregate artifacts from multiple Departments into logically grouped **Project Release Packages** that represent deliverable bundles for specific phases or iterations
- Each **Project Release Package** maintains:
  - Phase or milestone identification (e.g., "Product Launch v1.0 - Discovery Phase", "Annual Compliance Report 2026 - Final")
  - Contributing Artifacts from all Departments with department-of-origin tracking
  - Contributors and approvers from each Department
  - Cross-department approval status (coordinated approval completion from all contributing Departments)
- Projects support **Semantic Versioning** of Release Packages across phases (v1.0 discovery, v1.1 planning refinement, v2.0 execution, v3.0 delivery) enabling clear version history and point-in-time reference

**Business Rules**
- A Project must reference at least two Departments (primary + at least one contributing); single-department initiatives should be managed as Workflows or Artifacts rather than Projects
- Each Project is owned by exactly one Tenant; cross-tenant projects are not supported
- Project creation requires Department Lead authority from the Primary Department plus acknowledgment from Department Leads in other contributing Departments
- Artifacts contributed to a Project retain their original Department sensitivity classification and underlying access control rules; Project membership does not override Department-level restrictions
- Projects maintain a "Completion Criteria" checklist: explicit objectives that must be satisfied before project can transition to Completed status
- Projects can be archived but retain full audit trail and Release Package history for future reference
- Deletion of a completed Project requires audit approval and renders associated data inaccessible (except through compliance recovery procedures)
- Project status lifecycle: Draft → Active → On-Hold → Completed → Archived

**Relationship to Other Entities**
- **Tenant → Project** (1:N): Projects are owned by a Tenant; all project data is tenant-isolated
- **Department → Project** (N:M): Each Project has one Primary Department and multiple Contributing Departments
- **Project → Workflow** (1:N): Projects contain one or more Workflows; some Workflows may be department-specific, others cross-functional
- **Project → Artifact** (1:N): Projects aggregate Artifacts from contributing Departments through Release Packages
- **Project → Release Package** (1:N): Each Project generates one or more Release Packages corresponding to phases or iterations
- **Project → AI Team** (1:1): Each Project is assigned an AI Team (potentially spanning experience levels) for coordinated execution
- **User → Project** (N:M): Multiple Users can be assigned to Projects with various roles; users maintain concurrent Department RBAC assignments

**Example Implementations**

1. **Product Launch Project**
   - **Primary Department**: Product Management
   - **Contributing Departments**: Engineering, Marketing, Design, Sales
   - **Objective**: Launch new SaaS offering with coordinated go-to-market
   - **Release Packages**: 
     - "Launch v1.0 - Requirements & Design" (Product spec + Design mockups approved)
     - "Launch v2.0 - Engineering Complete" (API docs + Design system + Feature list)
     - "Launch v3.0 - Marketing Ready" (Campaign assets + Sales deck + Landing page copy)
     - "Launch v4.0 - Final Delivery" (All artifacts + Customer success materials)
   - **AI Team Assignment**: Specialized AI Teammates from each discipline working across department boundaries
   - **Completion Criteria**: All phase Release Packages approved, marketing campaign live, engineering deployment complete

2. **Annual Compliance Audit Project**
   - **Primary Department**: Compliance/Legal
   - **Contributing Departments**: Finance, HR, Operations, IT, Marketing
   - **Objective**: Comprehensive SOC 2 Type II audit compliance across all departments
   - **Release Packages**:
     - "Audit v1.0 - Evidence Collection" (Financial records, HR policies, IT logs)
     - "Audit v2.0 - Gap Analysis" (Identified deficiencies and remediation plans)
     - "Audit v3.0 - Final Report" (Audit findings, remediation evidence, approval signoff)
   - **Cross-Department Approval**: Each contributing Department must approve audit findings affecting their domain before final Release Package
   - **Completion Criteria**: All department leads signed off, audit report finalized, remediation items tracked

3. **Organizational Restructuring Project**
   - **Primary Department**: Human Resources
   - **Contributing Departments**: All departmental departments
   - **Objective**: Company-wide organizational restructuring with role realignment and process updates
   - **Release Packages**:
     - "Restructure v1.0 - Proposal" (New org chart, role definitions, FAQs)
     - "Restructure v2.0 - Department Plans" (Implementation plans from each department)
     - "Restructure v3.0 - Final Documentation" (Updated process docs, onboarding materials, communication plans)
   - **AI Team Assignment**: Cross-functional AI Teammates coordinating documentation, impact analysis, and communication across all departments
   - **Stakeholders**: All department heads plus cross-functional working groups
   - **Timeline**: 90-day structured transition with weekly milestone reviews

---

# 3. Workflow & Execution Concepts {#workflow--execution-concepts}

## **Department-Workflow**

**Definition:** A structured, repeatable sequence of artifact transformation steps orchestrated by AI Teammates and gated by human approval within a single Department. Department-Workflows define a flow of artifacts consumed and produced by an execution of a set of AI Teammates, aligned to departmental operations and responsibilities.

**Purpose & Scope**
- Represents a department-level business process where AI Teammates sequentially or collaboratively transform input artifacts into output artifacts
- Aligned to corporate departments or functional teams
- Automates repetitive departmental work like report generation, analysis, documentation, and recommendations
- Enables predictable, high-quality artifact production with human oversight within a department's domain
- Serves as the foundational unit of workflow execution in Alongside

**Technical Characteristics**
- Defined visually through the Visual Workflow Editor with drag-and-drop configuration (no coding required)
- Assigned an AI Team (collection of AI Teammates) that collaboratively execute the workflow steps
- Configured with triggers (On-Demand, Event-Driven, Scheduled) determining how workflow executions are initiated
- Each execution produces an Execution Run with complete cost, duration, and token utilization metadata
- All artifacts produced by Department-Workflow executions are gated by human approval before becoming Approved
- Belongs to exactly one Department and produces artifacts within that Department
- Cannot span multiple Departments; cross-department coordination handled by Project-Workflows

**Key Business Characteristics**
- **Department-aligned**: Represents a single department's business process
- **Trigger-flexible**: on-demand, scheduled (daily/weekly/monthly), or event-driven (when new input artifact created)
- **Collaborative**: multiple AI Teammates can work sequentially or in parallel within department context
- **Human-gated**: all outputs require explicit human approval before use
- **Reusable**: same workflow can be executed multiple times; outputs accumulate in Release Packages
- **Traceable**: complete execution history with cost and timestamp tracking
- **Bounded scope**: limited to single department's responsibilities and data access

**Business Rules**
- Department-Workflow belongs to exactly one Department (and Tenant)
- Trigger configuration validated against trigger type
- AI Team must have active members
- Execution creates immutable Execution Run record
- Cost tracking per step and aggregated per run
- Workflow name must be unique within its Department
- Artifacts produced retain Department origin and sensitivity classification
- Cannot be directly assigned to Projects (Project-Workflows coordinate across departments instead)

**Example Implementations**

- **Weekly Financial Close Workflow** (Finance Department)
  - Department: Finance
  - Input: Last week's transaction data
  - Step 1: Accounting Lead generates accounting summary
  - Step 2: Finance Lead analyzes and produces forecast
  - Step 3: VP Finance approves
  - Output: Financial close report and forecast
  - Trigger: Scheduled weekly on Monday 9am
  - Release Package: "Weekly Close v47" (Department-scoped)

- **Marketing Campaign Asset Generation** (Marketing Department)
  - Department: Marketing
  - Input: Campaign brief and brand guidelines
  - Step 1: Content Creator generates copy
  - Step 2: Designer creates visuals
  - Step 3: Editor reviews and refines
  - Step 4: Manager approves
  - Output: Complete campaign asset package
  - Trigger: On-demand when campaign brief created
  - Release Package: "Q2 Campaign Assets v1.0" (Department-scoped)

- **Customer Onboarding Documentation** (Operations Department)
  - Department: Operations
  - Input: Customer information and requirements
  - Step 1: Operations Manager creates onboarding plan
  - Step 2: Support Lead generates welcome materials
  - Step 3: Training Lead creates training schedule
  - Output: Complete onboarding package
  - Trigger: Event-driven when new customer activated
  - Release Package: "Customer X Onboarding v1.0" (Department-scoped)

**Relationship to Artifacts & Release Packages**
- Department-Workflows are the primary source of artifacts aggregated into Department-scoped Release Packages
- Artifacts produced by Department-Workflows can be consumed as input by other Department-Workflows or by Project-Workflows
- Department-Workflow lineage is preserved in Release Package metadata
- Multiple Department-Workflow executions can contribute artifacts to a single Release Package

---

## **Project-Workflow**

**Definition:** A coordinating sequence that orchestrates multiple Department-Workflows across different Departments to produce the necessary artifacts for a multi-departmental Project. Project-Workflows combine the outputs of Department-Workflows into cohesive, cross-functional deliverables.

**Purpose & Scope**
- Represents a cross-functional business initiative requiring coordination of artifact flows across multiple Departments
- Combines Department-Workflows from different Departments into a unified execution sequence for Project objectives
- Enables complex, multi-department initiatives like product launches, compliance audits, organizational restructuring
- Orchestrates dependencies and sequencing between Department-Workflows
- Aggregates Department-Workflow artifacts into Project-scoped Release Packages

**Technical Characteristics**
- Defined visually through the Visual Workflow Editor with drag-and-drop configuration (no coding required)
- Assigned to exactly one Project and references that Project's contributing Departments
- Composed of multiple Department-Workflows, each from a different contributing Department
- Configured with coordination triggers determining Project execution initiation (On-Demand, Event-Driven, Scheduled)
- Each Project-Workflow execution orchestrates multiple Department-Workflow executions
- Tracks cross-department dependencies and execution sequencing
- Each execution produces an aggregated Execution Run with combined cost, duration, and token utilization metadata
- All artifacts produced by constituent Department-Workflows are gated by human approval before Project aggregation
- Produces artifacts across multiple Departments; aggregates into Project-scoped Release Package

**Key Business Characteristics**
- **Cross-functional**: Spans multiple Departments coordinated by a single Project
- **Orchestrating**: Manages sequencing and dependencies between Department-Workflows
- **Aggregating**: Combines Department-Workflow outputs into unified Project deliverables
- **Trigger-flexible**: on-demand, scheduled, or event-driven at Project level (which triggers constituent Department-Workflows)
- **Human-gated**: all Department-Workflow outputs require explicit human approval; Project-level approval gates for cross-department aggregation
- **Traceable**: complete execution history with Department and Project-level cost tracking
- **Bounded scope**: limited to Project's contributing Departments and defined objectives

**Business Rules**

**Project-Workflow Structure:**
- Assigned to exactly one Project
- References all contributing Departments in the Project
- Composed of Department-Workflows, one per contributing Department (or multiple if department has multiple roles)
- Trigger configuration validated against trigger type at Project level

**Execution Orchestration:**
- Project-Workflow execution triggers coordinated execution of constituent Department-Workflows
- Department-Workflow executions can be sequential, parallel, or conditional based on dependencies
- Handles cross-department artifact hand-offs and dependencies
- Tracks which Department-Workflow produced which artifacts

**All Project-Workflows:**
- AI Teams assigned at Project level with cross-department participation
- Cost tracking aggregated across all constituent Department-Workflows
- Artifacts produced retain their Department origin and sensitivity classification
- Project-level approval gates enforce cross-department coordination
- Project-Workflow name must be unique within its Project

**Example Implementations**

**Product Launch Project-Workflow**
- Project: "Product Launch v2.0"
- Primary Department: Product Management
- Contributing Departments: Engineering, Marketing, Design, Sales
- Department-Workflow sequence:
  - Step 1: Product Management DW → defines requirements (Product Requirements artifact)
  - Step 2: Design DW → creates visual assets (Mockups, Design System artifacts)
  - Step 3: Engineering DW → creates API documentation (API Docs, Architecture artifacts)
  - Step 4: Marketing DW → creates promotional copy (Campaign Assets, Sales Deck artifacts)
  - Step 5: Sales DW → creates sales materials (Sales Playbook artifacts)
  - Step 6: Project-Workflow → aggregates all artifacts for approval
- Trigger: On-demand when project initiated
- Release Package: "Product Launch v1.0 - Discovery Phase" (Project-scoped, cross-department)
- Output: Complete launch package with artifacts from 5 departments

**Annual Compliance Audit Project-Workflow**
- Project: "Annual Audit 2026"
- Primary Department: Compliance/Legal
- Contributing Departments: Finance, HR, Operations, IT, Marketing
- Department-Workflow sequence:
  - Step 1: Finance DW → collects financial records (Financial Statements artifacts)
  - Step 2: HR DW → compiles personnel policies (HR Policies artifacts)
  - Step 3: Operations DW → documents procedures (Process Documentation artifacts)
  - Step 4: IT DW → provides security logs (Security Logs artifacts)
  - Step 5: Compliance/Legal DW → synthesizes into audit report (Audit Report artifact)
  - Step 6: Project-Workflow → coordinates cross-department approvals
- Trigger: Event-driven when audit window opens
- Release Package: "Audit v1.0 - Evidence Collection" (Project-scoped, cross-department)
- Output: Comprehensive audit documentation from all departments with cross-department sign-off

**Organizational Restructuring Project-Workflow**
- Project: "Company Restructuring 2026"
- Primary Department: Human Resources
- Contributing Departments: All organizational departments
- Department-Workflow sequence:
  - Step 1: HR DW → creates new org chart and role definitions (Org Chart artifact)
  - Step 2: Each Department DW → creates implementation plans for their department (Department Plans artifacts)
  - Step 3: Communications DW → creates communication plan (Communications Plan artifact)
  - Step 4: HR DW → synthesizes into final restructuring documentation (Final Documentation artifact)
  - Step 5: Project-Workflow → coordinates all-hands approval
- Trigger: Event-driven when restructuring initiative approved
- Release Package: "Restructure v1.0 - Implementation Plan" (Project-scoped, cross-department)
- Output: Complete restructuring documentation with all department sign-off

**Relationship to Department-Workflows & Release Packages**
- Project-Workflows orchestrate multiple Department-Workflows from different Departments
- Each constituent Department-Workflow produces Department-scoped artifacts
- Project-Workflow aggregates Department-scoped artifacts into Project-scoped Release Packages
- Department-Workflow lineage preserved in Project Release Package metadata (showing which department produced which artifact)
- Project-Workflow execution is itself composed of multiple Department-Workflow executions with tracked dependencies
- Single Project-Workflow may execute across multiple coordinated Release Package creation cycles

---

## **Artifact**

**Definition:** A discrete, versioned unit of content (document, report, template, analysis, or any structured output) produced by an AI Teammate through Workflow execution or manual creation. Artifacts progress through a lifecycle state machine (Draft → AI Polishing → In Review → Consistency Review → Approved → Archived) and serve as the primary unit of work in Alongside's artifact management system.

**Purpose & Scope**
- Represents any tangible work product: reports, analyses, recommendations, documents, summaries, templates, or structured data
- Stores in persistent document storage with version history, audit logs, and privacy controls
- May transition through states corresponding to approval workflow and publication
- Serves as input to other workflows (artifact hand-off)
- Becomes queryable via RAG system once Approved
- Can be aggregated into Release Packages for distribution and auditability

**Technical Characteristics**
- Each Artifact has a unique title within its Department
- Maintains a version history tracking changes and iterations
- Lifecycle state: Draft, AI Polishing, In Review, Consistency Review, Approved, Archived
- Sensitivity classification: Public, Internal, Confidential, Restricted
- Creator and approver attribution with timestamps
- Only Approved artifacts are indexed in RAG and become queryable
- Artifacts retain original Department classification even when aggregated in Projects or Release Packages
- Can optionally be associated with parent Workflow and Release Package

**Key Business Characteristics**
- Versioned: each modification increments version number; full history retained
- Governed: explicit approval gates before publication
- Classified: privacy level enforced through access controls
- Attributed: clear record of who created, modified, and approved
- Traceable: audit trail of all state transitions
- Queryable: Approved artifacts searchable via RAG for context retrieval

**Artifact Lifecycle States**

- **Draft** — AI Teammate is generating or human is manually creating/revising. AI Polish Cycles execute here. Not published or queryable.
- **AI Polishing** — The Owner has initiated the first AI Polish Cycle from Draft. All AI Polish Cycles run within this state. The Owner may run multiple cycles, return to Draft for direct content edits, or submit for human review once at least one cycle has been completed. Not published or queryable.
- **In Review** — Submitted for human review from AI Polishing state; designated reviewers providing feedback; artifact waiting for modifications or approval.
- **Approved** — Human has approved; artifact becomes eligible for publication, RAG indexing, and inter-AI Teammate hand-off
- **Archived** — No longer active; retained for audit and compliance; not queryable or used in new workflows

**Business Rules**
- Artifact title unique within Department per version
- Lifecycle state transitions follow state machine: Draft → AI Polishing → In Review → Consistency Review → Approved → Archived
- Only Approved artifacts indexed in RAG
- No AI Teammate can self-approve artifacts
- All lifecycle transitions RBAC-gated and audited
- Draft and In Review artifacts are never queryable via RAG
- Artifacts retain Department classification in Release Packages and Projects

**Example Implementations**

- **Weekly Sales Report** — Artifact type: Report
  - Created by Sales Analytics AI Teammate
  - State progression: Draft (AI generates) → In Review (Sales Manager reviews) → Approved (Director approves) → Published (team can access)
  - Classified as Internal (visible to sales and leadership)
  - Queryable once Approved for trend analysis

- **Customer Success Playbook** — Artifact type: Documentation
  - Created by Support Operations AI Teammate
  - State progression: Draft → In Review (multiple customer success managers provide feedback) → Approved (Head of Support approves) → Published
  - Classified as Confidential (accessible to support team only)
  - Becomes input to onboarding workflows

- **Product Requirements Document** — Artifact type: Specification
  - Created by Product Manager AI Teammate
  - State progression: Draft → In Review (Engineering, Design, Stakeholders review) → Approved (Product Lead approves) → Published
  - Classified as Internal
  - Triggers downstream engineering workflow

---

## **Release Package**

**Definition:** An aggregated, timestamped, immutable collection of all artifacts produced by one or more workflow executions, bundled together for storage, distribution, version control, and auditability. Release Packages serve as the primary artifact of record for completed work and provide complete execution traceability with governance and compliance metadata.

**Purpose & Scope**
- Aggregates the complete set of artifacts produced during one or more Workflow executions into a single, versioned, auditable deliverable
- Provides a persistent, immutable snapshot of project outputs captured at a specific moment in time, enabling version control, historical reference, and point-in-time audit compliance
- Enables multi-generational release management: Release Packages can be versioned (v1.0, v1.1, v2.0) to track iterations, improvements, and compliance updates over a Project's lifetime
- Serves as the container for Artifacts that become queryable via RAG and accessible to downstream workflows and Analysis AI Teammates
- Provides complete execution metadata, cost accounting, and ownership attribution for governance, billing, and regulatory compliance

**Technical Characteristics**
- **Immutability**: Once created and finalized, a Release Package's contents cannot be modified; any changes require creation of a new Release Package with an incremented version number
- **Timestamping**: Each Release Package is tagged with creation timestamp (when artifacts were generated), approval timestamp (when final human approval was granted), and finalization timestamp (when package became available for distribution)
- **Artifact Aggregation**: Contains a comprehensive collection of all Artifacts produced during workflow execution(s), maintaining lineage tracking to source Workflows, Execution Runs, and AI Teammates responsible for generation
- **Metadata & Attribution**: Records complete execution metadata including:
  - **Execution Information**: Timestamp, trigger type (on-demand, event-driven, scheduled), duration, workflow name and ID
  - **AI Teammate Attribution**: Identities and configurations of all AI Teammates that participated in artifact generation
  - **Cost Tracking**: Complete cost breakdown by execution step, by AI Teammate, by review cycle, and aggregate total cost, enabling accurate billing and cost allocation to projects or departments
  - **Approval Authority**: Identities of all human reviewers and approvers, approval timestamps, and approval decision rationale (comments, requested changes that were accepted)
  - **Trigger Information**: Complete trigger metadata (user who triggered, event name if event-driven, scheduled run timestamp if scheduled)
  - **Performance Metrics**: LLM token utilization, execution duration per step, error rates, retry counts
- **Versioning**: Release Packages are versioned (e.g., v1.0, v1.1, v2.0), allowing tracking of multiple releases from the same Project or Workflow, with clear version precedence and compatibility information
- **Scope**: Can be Department-scoped (single workflow, single department) or Project-scoped (multiple workflows, multiple departments)
- **Access & Distribution**: Persisted in dedicated document storage (cloud storage, database blob store, or document management system) and accessible to authorized viewers via download, sharing links, or API access

**Artifact Eligibility & State Management**
- Only Artifacts in **Approved** state are included in Release Packages; Draft and In Review artifacts are never packaged
- Archived artifacts may optionally be included in Release Packages for historical reference, but are marked as such and excluded from RAG indexing
- Each Artifact included in a Release Package records the specific Version Number of the artifact content, enabling precise historical reconstruction

**Compliance & Audit Characteristics**
- Release Packages are designed with SOC 2 Type II and HIPAA compliance in mind, providing:
  - **Audit Trail**: Complete, immutable log of all Release Package operations (creation, approval, access, export)
  - **Access Logging**: All downloads, shares, or viewings of Release Package contents are recorded with actor identity, timestamp, and purpose (if recorded)
  - **Retention Policies**: Configurable data retention rules ensuring Release Packages are retained according to regulatory requirements (e.g., 7-year retention for financial artifacts)
  - **Encryption & Security**: All Release Packages encrypted at rest (AES-256) and in transit (TLS 1.3)
- Release Packages serve as the primary evidence artifact for audit compliance, regulatory inspections, and governance reviews

**Cost Accounting & Billing Integration**
- Release Packages capture granular cost breakdown enabling accurate cost allocation:
  - **Per-Execution Costs**: Cost of each Workflow execution that contributed artifacts to the package
  - **Per-Review-Cycle Costs**: If artifacts underwent multi-reviewer feedback cycles, costs are tracked per reviewer and per revision
  - **Per-AI-Teammate Costs**: Attribution of costs to specific AI Teammates enables department or project-level cost allocation
  - **Per-Token Costs**: Detailed LLM token utilization and associated costs for transparency and optimization
- Cost data in Release Packages is immutable after 30-day adjustment window, ensuring accurate historical billing records

**Relationship to Other Entities**
- Release Packages are created from one or more **Execution Runs**, with lineage tracking to source Workflows and triggering Users
- Each Release Package contains one or more **Artifacts** in Approved state, preserving the Department and sensitivity classification of each artifact
- Release Packages may be **Project-scoped** (aggregated within a specific Project for cross-department coordination) or **Department-scoped** (aggregating artifacts from a single Workflow or Department execution)
- Projects maintain a 1:N relationship with Release Packages, enabling versioned Release Packages across project phases (e.g., Discovery v1.0 → Planning v2.0 → Execution v3.0 → Delivery v4.0)
- Release Packages are stored in **Document Storage** with metadata indexing for discovery and compliance reporting
- Release Packages may be distributed through the **Marketplace** as premium offerings or templates for other Tenants

**Example Release Package Structures**

1. **Single-Workflow Release Package**: Aggregates all artifacts from one Workflow execution
   - Example: Marketing campaign automation produces social media posts, email templates, landing page copy, and brand guidelines—all packaged as "Q1 Campaign v1.0"
   - Contents: 12 approved artifacts, 42 KB total size, generated in 15 minutes, cost $2.47, approved by 2 reviewers

2. **Multi-Workflow Release Package**: Aggregates artifacts from multiple interdependent Workflow executions
   - Example: Product launch requires Engineering (API docs), Product (spec docs), Marketing (promotional copy), and Design (visual assets)—all in a single "Product Launch v1.0" Release Package
   - Contents: 47 approved artifacts across 4 Departments, 185 KB, generated over 2 hours, cost $18.94, approved by 5 reviewers, requires 2 approvals to finalize

3. **Versioned Project Release Package**
   - "Annual Compliance Report v1.0" (initial draft, 156 artifacts)
   - "Annual Compliance Report v1.1" (post-audit corrections, 159 artifacts)
   - "Annual Compliance Report v2.0" (next year's update, 162 artifacts, retains v1.0 and v1.1 for historical comparison)

**Lifecycle & State Transitions**
- **Created**: Release Package is instantiated when Workflow execution completes; initially in "Draft" state
- **Finalized**: Upon human approval (or auto-approval if enabled by governance policy), Release Package transitions to "Finalized" state and becomes immutable
- **Archived**: After retention period expires or manual archival request, Release Package transitions to "Archived" and is moved to cold storage (with retrieval possible for compliance purposes)
- **Deleted**: After retention policy expiration, Release Packages can be permanently deleted with full audit trail recording the deletion request, approver, and timestamp

---

## **Execution Trigger**

**Definition:** Mechanism initiating Workflow execution, determining how and when a workflow runs. Three trigger types enable flexible automation: on-demand (manual), scheduled (time-based), and event-driven (condition-based).

**Purpose & Scope**
- Enables automated workflow execution without manual intervention
- Supports multiple trigger patterns for different business needs
- Provides flexible automation aligned to operational requirements

**Trigger Types**

1. **On-Demand Trigger**
   - User manually initiates workflow execution
   - Typical use: One-off analysis, special requests, ad-hoc report generation
   - Example: Manager clicks "Generate Report Now" button for immediate financial analysis

2. **Scheduled Trigger**
   - Workflow executes automatically at specified times
   - Recurrence options: Daily, Weekly, Monthly
   - Typical use: Routine reporting, regular analyses, predictable processes
   - Example: Weekly financial close workflow runs every Monday at 9:00 AM

3. **Event-Driven Trigger**
   - Workflow executes automatically when specific event occurs
   - Events: New artifact version created, API webhook received, specific data condition met
   - Typical use: Dependent workflows, cascading processes, real-time responses
   - Example: When customer data uploaded, automatically trigger onboarding workflow

**Business Rules**
- Each Workflow has exactly one Trigger configuration
- Trigger configuration validated against trigger type at workflow creation
- Trigger metadata recorded in Execution Run for compliance and analysis
- Event-driven triggers can filter on specific conditions (e.g., "if artifact marked as urgent")
- Scheduled triggers use cron-like syntax for recurrence specification

---

## **Execution Run**

**Definition:** A discrete instance of a Workflow execution with complete tracking of inputs, outputs, costs, duration, and status. Every workflow execution creates an Execution Run recording what happened, who/what triggered it, and what resources were consumed.

**Purpose & Scope**
- Tracks individual workflow executions for compliance and cost accounting
- Records execution metadata for debugging and optimization
- Provides complete lineage from trigger to output artifacts
- Enables billing and cost analysis per execution

**Technical Characteristics**
- Unique identifier (UUID) for tracking
- Execution status: Running, Completed, Failed, Cancelled
- Complete metadata: start time, end time, duration
- Cost tracking: per-step costs, AI Teammate costs, total execution cost
- Token tracking: LLM tokens used (input + output)
- Output artifacts: list of all artifacts created in this execution
- Error tracking: error messages if execution failed
- Trigger information: what initiated the execution (user, schedule, event)

**Business Rules**
- One Execution Run created per workflow trigger
- Execution status progresses: Running → (Completed/Failed/Cancelled)
- Completed date must be >= Started date
- Total cost immutable after finalization
- Output artifacts associated with Release Package for aggregation

---

# 4. Artifact Management {#artifact-management}

## **Artifact Template**

**Definition:** Defines the schema, structure, validation rules, and example format for generated artifacts. Templates ensure consistent output format across iterations and enable compatibility checking between AI Teammate capabilities and artifact requirements.

**Purpose & Scope**
- Specifies required fields, data types, and validation rules for artifacts
- Enables AI Teammates to generate artifacts in consistent format
- Supports compatibility checking (can this AI Teammate generate this artifact type?)
- Provides examples and defaults for artifact generation
- Enables template-based artifact creation

**Technical Characteristics**
- JSON schema defining required fields and types
- Validation rules (length, pattern, value ranges, required vs. optional)
- Example artifact for reference and testing
- Version tracking for template evolution
- Compatible AI Roles documented

**Business Rules**
- Templates belong to Departments (or organizational library)
- Can be published to Marketplace for reuse
- AI Teammates must be configured with compatible templates
- Template modifications versioned; old versions retained

**Example Templates**
- "Weekly Financial Report" — Fields: revenue, expenses, margin, forecast
- "Customer Success Plan" — Fields: customer name, goals, timeline, success metrics
- "Engineering Architecture" — Fields: system overview, components, data flow, deployment

---

## **Artifact Version**

**Definition:** Historical record of artifact content changes, enabling version control and point-in-time reconstruction. Each artifact modification creates a new version.

**Purpose & Scope**
- Tracks artifact evolution over time
- Enables rollback to previous versions
- Provides audit trail of modifications
- Supports version comparison and analysis

**Technical Characteristics**
- **Version number:** a plain integer, not a semantic-versioning (major.minor.patch) scheme. Starts at **1** for a given Artifact within its Release Package, and is incremented by exactly 1 on every content change — regardless of the type, size, or significance of the change (a typo fix and a full rewrite both advance the counter by 1). The integer alone establishes ordering and identity for a specific revision; it carries no other meaning (it does not encode "major" vs "minor" changes).
- Content snapshot
- Modification timestamp
- Modifier identity
- Change description (optional)

---

## **Artifact Dependency**

**Definition:** Relationship tracking between artifacts, indicating when one artifact depends on or references another. Enables workflow coordination and dependency management.

**Purpose & Scope**
- Documents artifact hand-offs in workflows
- Enables dependency tracking for complex initiatives
- Supports automated dependency detection and conflict resolution

**Types of Dependencies**
- Input dependency: Artifact A requires Artifact B as input
- Reference dependency: Artifact A references data from Artifact B
- Approval dependency: Artifact A cannot be approved until Artifact B is approved

---

## **Textual Artifact**

**Definition:** An Artifact whose content is intended to be read and understood by humans, regardless of the underlying file format. The classification criterion is the **primary purpose** of the content — whether it is designed for human consumption — not whether the file is technically stored as plain text bytes. Any Artifact whose content is primarily intended for human reading qualifies, including markup and plain text formats, word processor documents, rich text documents, and presentation files. Artifacts whose content is not intended for direct human reading — such as compiled binaries, raw image data files, audio/video media, or pure machine-readable data streams — do not qualify.

**Significance**
Textual Artifacts are required to include an embedded version history table within their content body (see ALS-RP1-00015-REQ REQ-VER-007). This table records both Version events (Owner-initiated content changes) and Review Sequence events (new review cycle initiations) in chronological order, providing a human-readable history of the Artifact's evolution directly within the document.

**Content Format Classification**

| Content Format | Qualifies as Textual Artifact |
|---|---|
| Markdown (`.md`) | Yes |
| Plain text (`.txt`) | Yes |
| YAML (`.yaml`, `.yml`) | Yes |
| JSON (`.json`) | Yes |
| XML (`.xml`) | Yes |
| PDF (`.pdf`) | Yes |
| Word processor (`.doc`, `.docx`, `.odt`) | Yes |
| Rich Text Format (`.rtf`) | Yes |
| Presentation (`.ppt`, `.pptx`, `.odp`) | Yes |
| Images (`.png`, `.jpg`, `.svg`, etc.) | No |
| Audio / Video files | No |
| Compiled binaries or machine-readable data streams | No |

**Key Rules**
- Classification is based on the **intended purpose** of the content — human reading — not on the Artifact type code (`REQ`, `SDD`, `FEAT`, etc.) or the low-level encoding of the file.
- If an Artifact Template is designed to produce a human-readable format output, all Artifacts produced from that Template are Textual Artifacts.
- The Artifact Template **should** declare the expected content format so that the system can enforce the embedded history table requirement at creation time.

**Relationship to Other Concepts**
- Textual Artifacts are a subset of all Artifacts governed by ALS-RP1-00015-REQ.
- All Textual Artifacts **shall** maintain an embedded version history table (REQ-VER-007), which is automatically updated by the system on Version events and Review Sequence events (REQ-VER-008).
- Non-textual Artifacts are exempt from the embedded history table requirement; their version and review history is tracked exclusively in the system metadata (PostgreSQL) and in Review Packages.

---

## **Artifact Lifecycle Personas** {#artifact-lifecycle-personas}

**Definition:** The four roles that a Platform Actor assumes within the lifecycle of a specific Artifact. Personas are distinct from Actor Categories: an Actor Category is who you are on the platform (permanent identity type), while a Persona is the role you play within a particular Artifact's lifecycle (contextual assignment). The same actor may hold different personas on different Artifacts simultaneously.

**The Four Artifact Lifecycle Personas**

| Persona | Responsibility | Eligible Actor Categories |
|---|---|---|
| **Initiator** | Creates and revises the Artifact | User, Department Lead |
| **Reviewer** | Evaluates content and provides structured feedback | User, Department Lead |
| **Owner** | Accountable for quality and final approval decision | User (Public/Internal), Department Lead (any) |
| **Consumer** | Reads and uses Approved Artifacts | User, Department Lead, Administrator |

**Relationship to Other Concepts**
- Personas are assigned per Artifact and are scoped to the Department in which the Artifact resides
- All persona actions are captured in the Audit Log with both actor category and persona role
- The Artifact Review Wizard orchestrates the interaction between Initiator, Reviewer, and Owner personas
- Department Leads may override decisions regardless of their assigned persona on a given Artifact

---

## **Initiator** *(Artifact Lifecycle Persona)*

**Definition:** The human actor (User or Department Lead) who creates (authors) a human-authored Artifact and holds primary authorship responsibility throughout the Draft phase. The Initiator is accountable for the Artifact's initial content and for incorporating Reviewer feedback during revision cycles.

**Important Distinction:** The Initiator persona applies **only to human-authored Artifacts**. For AI-authored Artifacts created via Workflow execution, the AI Teammate is the content author (recorded in `ai_teammate_id`), and there is no Initiator persona. The entity that triggered the Workflow (if applicable) is not the Initiator and is tracked separately in Release Package execution metadata — it shall not be conflated with artifact authorship.

**Responsibilities** (for human-authored Artifacts only)
- Author the Artifact's initial content
- Submit the Artifact for review (transitions Draft → In Review)
- Revise the Artifact content in response to Reviewer comments when returned to Draft
- Re-submit the Artifact after revisions are complete

**Key Rules**
- The Initiator **shall** be a human actor (User or Department Lead) who manually authors the Artifact
- The Initiator **shall** be a member of the Department in which the Artifact is being produced
- An Initiator cannot act as Owner for `Confidential` or `Restricted` Artifacts (separation of duties)
- The Initiator cannot modify Artifact content while it is In Review
- The Initiator persona does **not** apply to AI-authored Artifacts; for such artifacts, `initiator_id` **shall** be null and `ai_teammate_id` identifies the content generator

**Relationship to Other Concepts**
- Initiator identity is recorded in the Artifact metadata (`initiator_id`) only for human-authored Artifacts
- For AI-authored Artifacts, `initiator_id` is null; the AI Teammate author is recorded in `ai_teammate_id`
- Initiator is notified when the Owner returns the Artifact to Draft for revision
- Workflow triggering is distinct from artifact authorship and is tracked in Release Package execution records

---

## **Reviewer** *(Artifact Lifecycle Persona)*

**Definition:** A User or Department Lead designated to independently evaluate an Artifact's content and provide structured feedback during the In Review phase. Multiple Reviewers may be assigned to a single Artifact and operate concurrently. Reviewers are assigned by the Owner at the time of review initiation.

**Responsibilities**
- Evaluate the Artifact's content against quality, correctness, and compliance criteria
- Submit an approval vote (`Approve` or `Reject`) with written justification
- Provide structured modification suggestions, requested additions, and requested removals

**Key Rules**
- A Reviewer cannot modify Artifact content directly while it is in review
- A Reviewer cannot act as the Initiator of the same Artifact they are reviewing
- Reviewer assignments are immutable once the review is in progress
- AI Teammates cannot be designated as Reviewers
- Reviewer feedback is collected in parallel (not sequentially) across all designated Reviewers

**Relationship to Other Concepts**
- Reviewer feedback is processed by the Artifact Review Wizard, which aggregates votes, detects conflicts, and synthesizes modification requests
- Reviewer actions are recorded as Approval Events in the immutable audit trail
- Structured feedback (JSONB format) can be consumed by an AI Teammate to assist the Initiator in incorporating changes

---

## **Owner** *(Artifact Lifecycle Persona)*

**Definition:** The human actor accountable for the overall quality, integrity, and lifecycle progression of a specific Artifact. The Owner oversees the review process, verifies that Reviewer feedback has been properly addressed, makes the final approval or rejection decision, and is responsible for ensuring that comments are applied before final approval is granted. For `Confidential` and `Restricted` Artifacts, the Owner must be a Department Lead of the Artifact's Department.

**Responsibilities**
- Assign Reviewers and configure the approval policy (Unanimous or Majority) when initiating a review
- Monitor review progress and verify that all designated Reviewers have responded
- Make the final approval decision once the required Reviewer votes are received
- Return the Artifact to the Initiator when feedback requires revision
- Archive Artifacts at the end of their active lifecycle

**Key Rules**
- The Owner must be a human actor; an AI Teammate cannot serve as Owner
- For `Public` and `Internal` Artifacts: Owner may be a User or Department Lead
- For `Confidential` Artifacts: Owner must be a Department Lead of the Artifact's Department
- For `Restricted` Artifacts: final approval requires the Owner (Department Lead) plus one additional Department Lead of the same Department (dual approval)
- The Owner cannot be the same person as the Initiator for `Confidential` and `Restricted` Artifacts (separation of duties)

**Relationship to Other Concepts**
- Owner identity is recorded in the Artifact metadata (`owner_user_id`) and in Approval Events
- The Owner is the primary actor notified when the Reviewer vote threshold is reached
- A Department Lead of the Artifact's Department may override the Owner's decision in exceptional circumstances
- Owner approval is the final gate before an Artifact becomes RAG-indexed and accessible to Consumers

---

## **Consumer** *(Artifact Lifecycle Persona)*

**Definition:** Any authenticated actor who accesses published (Approved) Artifacts in a read-only capacity without participating in their creation, review, or approval. Any actor category (User, Department Lead, or Administrator) may act as a Consumer within their access scope. Consumers interact with Artifacts through search, RAG queries, and direct navigation.

**Responsibilities**
- Read, search, and reference Approved Artifacts within permitted scope
- Provide optional consumption feedback (ratings, usage flags) where the platform supports it

**Key Rules**
- Consumers can only access Artifacts in the `Approved` state, subject to sensitivity classification restrictions
- Consumers cannot access Draft or In Review Artifacts unless also assigned as Initiator, Reviewer, or Owner for that specific Artifact
- Access to `Confidential` Artifacts requires Department membership or an explicit scope grant
- Access to `Restricted` Artifacts requires an explicit scope grant authorized by a Department Lead
- Consumers do not appear in the Artifact's version history or approval records unless they also hold another persona on that Artifact

**Relationship to Other Concepts**
- Consumer access is governed by sensitivity classification and Department membership (enforced via RBAC)
- Only Approved Artifacts are RAG-indexed and therefore retrievable by Consumers via RAG queries
- Consumer access events (View, Download, Share) are recorded in the Audit Log
- Archived Artifacts are removed from RAG indexing and become inaccessible to Consumers

---

# 5. Tools & Features {#tools--features}

## **AI-Prompt Wizard**

**Definition:** Guided interface for creating or refining AI Teammate instructions (system prompts). Presents role-specific question flows and synthesizes responses into precise, well-structured system prompts. Validates compatibility with assigned artifact templates.

**Purpose & Scope**
- Enables non-technical users to create high-quality AI Teammate prompts
- Ensures consistency and quality across prompt creation
- Validates prompt compatibility with templates
- Tracks prompt versions and performance metrics

**Technical Characteristics**
- Role-specific question flows (questions tailored to role like Finance Lead)
- Natural language input synthesized into structured system prompt
- Template compatibility validation
- Version tracking with execution history
- Performance metrics: approval rate, revision frequency, average review cycle time

**How It Works**
1. User selects AI Role
2. AI-Prompt Wizard presents targeted questions about role expectations
3. User answers questions in natural language
4. Wizard synthesizes responses into structured system prompt
5. Prompt validated against assigned artifact templates
6. Prompt approved and versioned
7. History maintained for future refinements

**Benefits**
- Non-technical users can create precise prompts
- Consistency across organization
- Compatibility validation prevents template mismatches
- Version tracking enables continuous improvement

---

## **Template Wizard**

**Definition:** Interface for artifact template creation and customization. Ensures template compatibility with assigned AI Teammate Prompts. Stores template versions with usage analytics.

**Purpose & Scope**
- Enables template design aligned to AI Teammate capabilities
- Ensures producer-consumer compatibility
- Tracks template usage and adoption
- Supports data-driven template refinement

**Technical Characteristics**
- Visual template designer (fields, types, validation rules)
- AI Teammate compatibility checking
- Usage analytics (how often template used, modification patterns)
- Version tracking with change history
- Adoption metrics

**How It Works**
1. User defines template structure (fields, types, validation)
2. Wizard analyzes compatible AI Teammates
3. Compatibility issues flagged and resolved
4. Template versioned and published
5. Usage tracked: how many artifacts created, modification patterns, adoption rate
6. Analytics inform template refinement

**Benefits**
- Templates designed for AI Teammate capabilities
- Reduced iteration due to compatibility alignment
- Data-driven template improvements
- Version control for template evolution

---

## **Visual Workflow Editor**

**Definition:** No-code drag-and-drop interface for Workflow composition. Maps artifact inputs/outputs, assigns AI Teammates to tasks, configures execution triggers, and validates Workflow integrity. Provides real-time cost estimation during composition.

**Purpose & Scope**
- Enables non-technical users to design complex workflows
- Provides visual workflow design without code
- Enables real-time cost estimation and optimization
- Validates workflow integrity before deployment

**Technical Characteristics**
- Drag-and-drop interface for workflow design
- Visual mapping of artifact inputs and outputs
- AI Teammate assignment to workflow steps
- Trigger configuration (on-demand, scheduled, event-driven)
- Cost calculation per step and total workflow
- Validation rules for workflow integrity
- Deployment and versioning

**How It Works**
1. User creates new workflow
2. Adds steps (AI Teammate tasks) to workflow
3. Connects artifact inputs and outputs between steps
4. Configures trigger (on-demand, scheduled, event-driven)
5. System calculates cost per step and total
6. Validates workflow (all inputs defined, no orphaned steps, etc.)
7. Deploys workflow
8. System monitors execution and provides feedback

**Benefits**
- No coding required
- Visual design enables complex workflows
- Real-time cost feedback enables optimization
- Validation prevents deployment errors

---

## **Artifact Review Wizard**

**Definition:** System managing multi-reviewer feedback workflows. Collects review comments (modifications, additions, removals) and approval votes from designated reviewers. Aggregates all feedback before artifact regeneration, synthesizing comments into coherent modification sets. Manages approval state transitions based on reviewer votes.

**Purpose & Scope**
- Streamlines multi-reviewer feedback collection
- Aggregates feedback into coherent modification sets
- Reduces iteration cycles through batch feedback
- Provides clear approval/rejection decision management
- Batching feedback reduces iteration by 70-80% vs. sequential single-reviewer loops

**Technical Characteristics**
- Multi-reviewer assignment for single artifact
- Parallel feedback collection from all reviewers
- Comment aggregation and synthesis
- Modification request compilation
- Approval voting with configurable thresholds (unanimous, majority, etc.)
- Conflict detection when reviewers request incompatible modifications
- State transition management (In Review → Draft for revisions, In Review → Approved for final approval)
- Complete audit trail of all review actions

**How It Works**
1. Artifact submitted for review in "In Review" state
2. Designated reviewers assigned and notified
3. Reviewers provide feedback in parallel (not sequential)
4. Comments, modification requests, and approval votes collected
5. Artifact Review Wizard aggregates all feedback
6. Conflicts flagged if reviewers request incompatible changes
7. Modification suggestions synthesized into coherent set
8. Approval status determined by votes (configurable: unanimous, majority, etc.)
9. If approved: artifact transitions to Approved state
10. If rejected: artifact returns to Draft with aggregated feedback
11. AI Teammate regenerates artifact based on aggregated feedback
12. Complete review cycle repeated if needed

**Benefits**
- Parallel reviews reduce feedback time vs. sequential reviews
- Batch feedback synthesis reduces revision cycles
- Clear approval criteria prevent ambiguity
- Conflict detection prevents incompatible changes
- Complete audit trail maintains compliance

**Review Workflow Example**
- Artifact: "Q1 Financial Forecast"
- Reviewers: CFO, Controller, Finance Manager
- Feedback collected in parallel:
  - CFO: "Add sensitivity analysis for interest rate changes"
  - Controller: "Include transaction-level detail in appendix"
  - Finance Manager: "Forecast looks good, approve"
- Artifact Review Wizard aggregates: "Add sensitivity analysis and transaction detail"
- Synthesizes into single coherent modification set
- AI Teammate regenerates forecast with all modifications
- Unanimous approval → Artifact transitions to Approved

---

## **Marketplace**

**Definition:** Curated library of pre-built Workflows, artifact Templates, and AI Roles, organized by department. Premium offerings available for high-value items. Supports community contributions with usage analytics and dependency management.

**Purpose & Scope**
- Accelerates workflow and role creation through pre-built components
- Enables organizational knowledge sharing
- Supports commercial opportunities (premium Workflows and Templates)
- Provides quality-vetted components to reduce development time

**Categories**
- **Workflows**: Complete workflows for common business processes
- **Templates**: Artifact templates for standard outputs
- **AI Roles**: Role blueprints for standard organizational functions

**Pricing**
- **Standard Marketplace**: Free components (base Workflows, Templates, Roles)
- **Premium Workflows**: $25/month for specialized, high-value workflows
- **Premium Templates**: $5 one-time for specialized templates

**Benefits**
- Accelerates implementation by providing pre-built components
- Quality-vetted items reduce errors and rework
- Community contributions expand library
- Premium items create revenue opportunities

---

# 6. Privacy & Access Control {#privacy--access-control}

## **Sensitivity Classification**

**Definition:** Privacy level controlling artifact access and visibility. Classifications determine who can view, modify, and use artifacts based on role-based access control (RBAC).

**Classification Levels**

1. **Public** — Visible to all company members; anyone can access and use
   - Typical artifacts: General announcements, publicly available reports, organizational policies
   - Access: All employees
   
2. **Internal** — Visible to specific teams/departments; requires team membership
   - Typical artifacts: Department reports, team guidelines, internal analyses
   - Access: Team members and their managers
   
3. **Confidential** — Visible to leadership and specific roles
   - Typical artifacts: Executive summaries, sensitive financial data, strategic plans
   - Access: C-suite, department heads, designated roles
   
4. **Restricted** — Visible to named individuals only
   - Typical artifacts: Personal data, medical information, highly sensitive plans
   - Access: Explicitly named individuals only

**Business Rules**
- Classification assigned at artifact creation (inherited from department default)
- Can be overridden per-artifact
- Enforced through role-based access controls (RBAC)
- Release Packages inherit highest classification of constituent artifacts
- Archived artifacts retain original classification

**Example Classifications**
- "Weekly Sales Report" — Internal (sales team + management)
- "Customer Success Metrics" — Confidential (leadership only)
- "Company Holiday Schedule" — Public (all employees)
- "Executive Compensation" — Restricted (CEO, CFO, board members only)

---

## **Artifact Access Rule**

**Definition:** Row-level access control governing who can view and modify specific artifacts. Rules are applied based on RBAC role, Department membership, and sensitivity classification.

**Purpose & Scope**
- Enforces fine-grained access control beyond broad department-level permissions
- Supports exceptions and special access cases
- Tracks access history for compliance

**Types of Rules**
- **Actor-category-based**: Access based on Platform Actor Category (AI Teammate, User, Department Lead, Administrator)
- **Persona-based**: Access based on the Artifact Lifecycle Persona assigned to the actor for a specific Artifact (Initiator, Reviewer, Owner, Consumer)
- **Department-based**: Access based on Department membership
- **Classification-based**: Access based on Artifact sensitivity classification (Public, Internal, Confidential, Restricted)
- **Individual-based**: Access granted to specific named individuals (Restricted Artifacts)

---

# 7. Human Oversight & Approval {#human-oversight--approval}

## **Human-in-the-Loop**

**Definition:** Architectural principle requiring explicit human approval before sensitive decisions execute. All AI Teammate work stages for review; humans remain in control and accountable. Actions logged with attribution.

**Purpose & Scope**
- Maintains human control and accountability for AI-generated outputs
- Prevents unvetted AI decisions from affecting business
- Provides safety gate before publication or inter-AI handoff
- Ensures traceability and accountability

**Key Principles**
1. **Explicit Approval**: Every artifact must receive explicit human approval before use
2. **Gated Execution**: AI Teammates cannot auto-execute decisions; humans control timing
3. **Clear Attribution**: All approvals logged with approver identity, timestamp, rationale
4. **Accountability**: Humans remain responsible for approved outputs
5. **Auditability**: Complete history of approval decisions retained

**Implementation**
- Artifacts staged in "In Review" state pending human approval
- Humans review, provide feedback, approve or reject
- AI Teammates modify based on feedback
- Approved artifacts marked with approver signature
- All approvals logged to immutable audit trail

**Benefits**
- Maintains human control while leveraging AI efficiency
- Prevents risky AI decisions from executing
- Ensures organizational accountability
- Supports regulatory compliance

---

## **Approval Gate**

**Definition:** Workflow stage requiring explicit human review and approval before artifact publication or inter-AI Teammate handoff. Approvals logged with approver identity, timestamp, and rationale. Rejection includes mandatory feedback enabling asynchronous improvement loops.

**Purpose & Scope**
- Prevents unapproved artifacts from being used or published
- Ensures quality gate before inter-AI handoffs
- Provides structured feedback mechanism for improvements
- Creates auditability of approval decisions

**Approval Process**
1. Artifact submitted for review (Draft → In Review)
2. Designated approvers notified
3. Approvers review and either approve or request changes
4. If approved: artifact transitions to Approved state
5. If rejected: artifact returns to Draft with feedback
6. AI Teammate modifies artifact based on feedback
7. Resubmitted for approval (cycle repeats)

**Approval Decision Criteria**
- Quality check: Artifact meets quality standards
- Accuracy check: Information is correct and complete
- Compliance check: Artifact meets regulatory/policy requirements
- Appropriateness check: Content is appropriate for intended audience

**Business Rules**
- Only humans can approve artifacts (never automated)
- Approvals require explicit action (not implicit)
- All approvals logged with timestamp and approver identity
- Rejection includes mandatory feedback explaining why
- Approval threshold configurable (unanimous, majority, any reviewer)

---

## **Approval Event**

**Definition:** Record of artifact approval action including approver identity, timestamp, decision (approved/rejected), and rationale. Part of immutable audit trail.

**Technical Characteristics**
- Timestamp of approval decision
- Approver identity (user ID)
- Approval decision (approved/rejected)
- Rationale or comments (optional)
- Previous artifact state
- Next artifact state after approval

**Business Rules**
- One approval event per approval decision
- Events immutable after creation
- Logged for all approval transitions
- Supports audit compliance and historical analysis

---

# 8. Billing & Execution {#billing--execution}

## **Execution Cost**

**Definition:** Dollar amount charged for each Workflow execution. Execution costs vary based on LLM model used, prompt size, output size, AI Teammate experience level, and number of review cycles.

**Cost Structure**
- Base execution cost: $0.10 per workflow execution (AI Teammate generates artifact)
- LLM model cost: Varies by model (GPT-4, Claude, etc.)
- AI Teammate experience multiplier: 1.0x (Junior) to 3.5x (Expert)
- Review cycle cost: Additional cost for each review iteration
- Token cost: Detailed cost per 1K tokens consumed

**Cost Calculation**
```
Execution Cost = Base Cost + (LLM Cost × Model Multiplier × Experience Multiplier × Token Count / 1000) + Review Cycle Costs
```

**Example Cost Calculation**
- Base: $0.10
- LLM tokens (5,000 at $0.01 per 1K): $0.05
- Experience multiplier (Senior = 2.5x): $0.05 × 2.5 = $0.125
- Review cycles (2 reviewers × $0.02): $0.04
- **Total: $0.315**

**Cost Visibility**
- Real-time cost estimation in Visual Workflow Editor
- Per-step cost tracking during execution
- Final cost recorded in Release Package
- Monthly cost reporting and analysis

---

## **Monthly Recurring Revenue (MRR)**

**Definition:** Subscription revenue structure based on organizational users and AI Teammates.

**Pricing Model**
- **Base User Tier**: $10/month per company user (approval authority)
- **AI Teammate Tier**: $5/month per instantiated AI Teammate
- **Execution Credits**: $50/month execution credit (includes ~500 executions)
- **Premium Add-ons**: Premium Workflows ($25/month), Premium Templates ($5 one-time)

**Example Monthly Bill**
- Organization: Acme Corp
- Users: 50 × $10 = $500
- AI Teammates: 15 × $5 = $75
- Execution credit: $50 (included)
- Premium Workflow subscription: 3 × $25 = $75
- **Total Monthly: $700**

**Billing Model**
- Monthly invoice generated on subscription anniversary date
- Itemized by user, AI Teammate, and execution costs
- Overage charges if execution usage exceeds credit
- Adjustments within 30-day window; costs immutable after

---

## **Marketplace Pricing**

**Definition:** Revenue model for curated pre-built components (Workflows, Templates, Roles).

**Pricing Tiers**
- **Standard Marketplace**: Free base components
- **Premium Workflows**: $25/month subscription for specialized workflows
- **Premium Templates**: $5 one-time purchase for specialized templates
- **Premium Roles**: $10/month for specialized AI Roles

**Revenue Sharing**
- Community contributors receive percentage of premium sales
- Incentivizes quality contributions to library

---

# 9. Compliance & Governance {#compliance--governance}

## **Audit Log**

**Definition:** Complete, immutable record of all system actions including artifact creation, modification, approval, rejection, access, export, and user actions. Logs include timestamp, actor identity, action type, affected artifact, and change details. Exportable in compliance-ready formats.

**Purpose & Scope**
- Enables complete traceability of all system actions
- Supports regulatory compliance (SOC 2, HIPAA, etc.)
- Provides forensics capability for investigating issues
- Records attribution for all decisions

**Logged Events**
- Artifact lifecycle transitions (Draft → In Review → Approved → Archived)
- Approval decisions (approved/rejected with reason)
- Access events (artifact viewed, downloaded, exported)
- Modification events (artifact content changed)
- User actions (login, logout, permission changes)
- Project events (creation, status changes, Release Package finalization)
- Workflow executions (start, completion, cost)

**Audit Trail Contents**
- **Timestamp**: UTC timestamp of action
- **Actor**: User or system identity
- **Action Type**: What was done (e.g., ARTIFACT_APPROVED)
- **Affected Entity**: Artifact ID, Project ID, etc.
- **Change Details**: What changed (before/after states)
- **Reason/Comments**: Why (approval rationale, etc.)
- **IP Address**: Source IP for security analysis

**Compliance Formats**
- Exportable in SOC 2 Type II compliance format
- Exportable in HIPAA compliance format
- Supports audit-ready reporting
- 7-year retention for historical compliance

**Business Rules**
- All actions logged automatically (no opt-out)
- Logs are immutable (cannot be modified or deleted)
- Logs retained per data retention policy (minimum 7 years for compliance)
- Access to audit logs requires Administrator or Department Lead actor category

---

## **SOC 2 Type II Certification**

**Definition:** Third-party security audit confirming Alongside's security controls for data protection and availability. Certification validates access control, encryption, audit logging, and operational security practices.

**Purpose & Scope**
- Demonstrates commitment to information security
- Provides customer assurance for enterprise adoption
- Enables compliance with customer security requirements
- Supports regulatory requirements

**Controls Validated**
- **Access Control**: Role-based access control (RBAC) preventing unauthorized data access
- **Encryption**: AES-256 at rest, TLS 1.3 in transit
- **Audit Logging**: Complete, immutable audit trail
- **Availability**: System uptime and disaster recovery capabilities
- **Monitoring**: Real-time security monitoring and alerting
- **Incident Response**: Procedures for security incident investigation and response

**Alongside Target**
- Target achievement: Month 6 of product launch
- Maintained annually through continued compliance

---

## **HIPAA Readiness**

**Definition:** Compliance with Health Insurance Portability and Accountability Act requirements including data encryption, access controls, audit logging, and business associate agreements. Enables healthcare market entry.

**HIPAA Requirements Supported**
- **Data Encryption**: PHI encrypted at rest and in transit
- **Access Controls**: RBAC restricting access to authorized users
- **Audit Logging**: Complete audit trail of PHI access
- **Business Associate Agreement**: Legal agreement with healthcare customers
- **Data Minimization**: Only necessary PHI collected and retained
- **Data Retention**: Configurable retention policies for compliance
- **Breach Notification**: Procedures for notifying users of security breaches

**Alongside Implementation**
- All data encrypted by default (no opt-out)
- Audit logging captures all PHI access
- Access controls enforced at database and application level
- BAA available for healthcare customers
- Enables safe handling of health information

---

## **Data Retention Policy**

**Definition:** Archive and deletion rules per entity type ensuring compliance with regulatory requirements and organizational policies.

**Retention Rules**
- **Artifacts**: Retain indefinitely unless explicitly deleted; Archived artifacts kept for 7+ years for compliance
- **Release Packages**: Retain indefinitely for audit trail; cold storage after 3 years
- **Audit Logs**: Retain 7+ years minimum for compliance; searchable for first 3 years
- **Execution Runs**: Retain 3 years for analysis and debugging; archive beyond 3 years
- **User Sessions**: Retain 90 days for security analysis; delete beyond 90 days
- **Deleted Data**: Soft-delete only (status = Archived); no hard deletion except after compliance window

**Configurable Retention**
- Organizations can extend retention beyond minimums
- Industry-specific retention (e.g., 10-year retention for financial services)
- GDPR right-to-be-forgotten support with audit trail retention

---

## Document History

**v1.4.5 (2026-04-23):**
- **Clarification for Issue 2.1**: Separated **artifact authorship** from **Workflow triggering** to eliminate ambiguity. Updated **Initiator** persona definition to clarify it applies only to human-authored Artifacts; for AI-authored Artifacts, the AI Teammate is the content author (`ai_teammate_id`), not the Initiator. Updated the definition to explicitly state that "the entity that triggered the Workflow... shall not be conflated with artifact authorship." Emphasized that Workflow triggers (human, schedule, event) are tracked separately in Release Package execution metadata. Updated **Artifact** and **Initiator** definitions to reinforce this distinction. This prevents the confusion of "who triggered the workflow" with "who authored the artifact."

**v1.4.4 (2026-04-23):**
- **Consistency Fix for Issue 1.1**: Removed AI Teammate from Initiator persona eligibility to align with ALS-RP1-00016-REQ binding requirements (REQ-ACT-001, REQ-PERS-002). AI Teammates cannot serve as Initiators; only humans (User, Department Lead) can trigger Workflows and create Artifacts. Updated Platform Actor Categories definition, Artifact Lifecycle Personas table, Initiator section definition and key rules, and Document History v1.4.0 entry. This change reinforces the Human-in-the-Loop (HITL) principle: humans remain the primary actors who initiate work, while AI Teammates generate content under human delegation.

**v1.4.3 (2026-04-20):**
- Broadened **Textual Artifact** definition: classification criterion changed from "text-based file format" to "content intended for human reading." Word processor formats (PDF, DOC, DOCX, ODT), Rich Text Format (RTF), and presentation formats (PPT, PPTX, ODP) now qualify alongside Markdown, plain text, YAML, JSON, and XML. Non-human-readable content (compiled binaries, image data, audio/video media) remains excluded. Updated classification table and Key Rules accordingly.

**v1.4.2 (2026-04-20):**
- Added **Textual Artifact** definition to §4 Artifact Management. Defines a Textual Artifact as any Artifact whose content is stored in a human-readable, text-based format (Markdown, plain text, YAML, JSON, XML). Binary formats are excluded. Textual Artifacts are required to include an embedded version history table (ALS-RP1-00015-REQ REQ-VER-007). Classification is format-based, not type-code-based.

**v1.4.0 (2026-03-13):**
- Added **Platform Actor Categories** section within Section 1 (Core Organizational Concepts), defining the four actor types that exist in the Alongside platform:
  - **AI Teammate** — AI agent actor; can generate Artifact content through Workflow execution; cannot serve as Initiator, Owner, Reviewer, Department Lead, or Administrator. Existing entry updated to note its actor category.
  - **User** — Regular human with standard access; Initiator, Reviewer, or Owner for Public/Internal Artifacts.
  - **Department Lead** — Human with elevated authority scoped to designated Departments; performs restricted Artifact operations and can override review decisions within their scope.
  - **Administrator** — Responsible exclusively for RBAC privilege assignment; no additional Artifact operation authority beyond a User.
- Added overview term **Platform Actor Categories** with actor-to-persona mapping table and key scoping rule (Department Lead authority is Department-scoped).
- Added **Artifact Lifecycle Personas** section within Section 4 (Artifact Management), defining the four roles an actor assumes within a specific Artifact's lifecycle:
  - **Initiator** — Creates and revises the Artifact; submits for review.
  - **Reviewer** — Evaluates content; provides structured concurrent feedback.
  - **Owner** — Final approval authority; must be a Department Lead for Confidential/Restricted Artifacts.
  - **Consumer** — Read-only access to Approved Artifacts.
- Added overview term **Artifact Lifecycle Personas** with persona-to-actor-category mapping table.
- Updated **Artifact Access Rule** entry: replaced "Administrator, Contributor, Viewer" role model with actor-category-based and persona-based access rule types.
- Updated **Project** entry: replaced "Administrator permission" with "Department Lead authority" for project creation.
- Updated **Audit Log** entry: broadened audit log access to Administrator or Department Lead.

**v1.3.0 (2026-02-19):**
- Major restructuring: Split unified "Workflow" concept into two distinct terms:
  - **Department-Workflow**: Represents department-level business processes with a single department scope. Defines flow of artifacts consumed and produced by execution of a set of AI Teammates within departmental boundaries.
  - **Project-Workflow**: Represents cross-functional initiatives that orchestrate multiple Department-Workflows across different departments. Combines Department-Workflow outputs into cohesive project-level deliverables.
- Updated Table of Contents to reflect Department-Workflow and Project-Workflow as separate entries under Workflow & Execution Concepts
- Department-Workflow definition: 350+ words covering purpose, scope, technical characteristics, business rules, and 3 detailed examples
- Project-Workflow definition: 380+ words with comprehensive orchestration details, business rules, and 3 detailed project examples
- Both definitions maintain internal consistency: Department-Workflows produce Department-scoped Release Packages; Project-Workflows orchestrate these into Project-scoped Release Packages
- Enhanced business rules for both: Department-Workflows limited to single department; Project-Workflows coordinate across multiple departments with dependencies tracking

**v1.2.0 (2026-02-19):**
- Terminology update: Replaced "Workspace" with "Department" throughout document (88 instances)
- All variations updated: **Department**, Department-scoped, Departments, department, departments
- Definitions remain unchanged; terminology standardized for consistency
- Maintains all content from v1.1.0

**v1.1.0 (2026-02-19):**
- Corrected Workflow definition to reflect dual-scope architecture
- Clarified that workflows can be Department-scoped (single department) or Project-scoped (cross-functional)
- Expanded Business Rules into three categories: Department-Scoped Workflows, Project-Scoped Workflows, All Workflows
- Enhanced examples to show both Department-scoped and Project-scoped workflow scenarios
- Updated Release Package relationship documentation for both scope types
- Added 53 lines of detail to clarify cross-functional workflow capabilities

**v1.0.0 (2026-02-19):**
- Initial comprehensive terminology document
- Combined detailed definitions from organizational hierarchy document with Product Concept Section 1.3
- Organized into 9 conceptual categories for clarity
- Maintained consistent depth and detail level across all terms
- Added real-world examples for each major concept
- Included business rules, technical characteristics, and relationships
- Covers all Core Organizational Concepts, Department & Project Management, Workflow & Execution, Artifact Management, Tools & Features, Privacy & Access Control, Human Oversight & Approval, Billing & Execution, and Compliance & Governance
- Document serves as authoritative reference across all Alongside documentation

---

**End of Terminology & Glossary Document v1.4.0**

