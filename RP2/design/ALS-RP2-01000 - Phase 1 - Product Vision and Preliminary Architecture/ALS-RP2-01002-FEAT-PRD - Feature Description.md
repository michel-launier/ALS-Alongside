# Feature Description

**Artifact ID:** ALS-RP2-01002
**Version:** 2
**Last Updated:** 2026-08-07

---

---

## Feature Classification Preamble

The following feature classification is derived from the Product Concept Document (PCD, ALS-RP2-01001). All features listed under **Core Features** are essential to the MVP value proposition and are elaborated in full FEAT-PRD entries below. Features listed under **Secondary Features** are valuable but intentionally deferred to later releases; they receive only a listing here and no full entry.

### Core Features

| Feature ID | Feature Name | Rationale |
|:---|:---|:---|
| FEAT-001 | AI Teammate Workforce | Foundational: enables the entire AI‑role‑based SDLC production. Without it, no artifact generation or coordination is possible. |
| FEAT-002 | Release Package Workflow Engine | Core orchestration: organises the generation of coherent SDLC artifact sets, manages lifecycle, and provides the structural backbone for the platform. |
| FEAT-003 | Human‑in‑the‑Loop Approval Framework | Central to the product's differentiation: every artifact and package transition requires mandatory human approval, ensuring governance and trust. |
| FEAT-004 | Consistency Review Gate | Quality assurance: a pre‑approval analysis that checks cross‑artifact coherence, reducing rework and maintaining the integrity of generated deliverables. |
| FEAT-005 | Template Library & AI‑Prompt Wizard | Content enablement: provides the fixed templates and guided role‑specific question flows that seed and structure artifact generation. |
| FEAT-006 | Cost Visibility Dashboard | Operational visibility: basic monitoring of usage, cost, and trial credits, necessary for MVP adoption and user self‑management. |

### Secondary Features (Deferred)

The following items are explicitly deferred to later releases and are not elaborated in this document. Their deferral is recorded in the PCD (Section 8, Intentionally Deferred to Later Releases).

- AI Roles library with default Prompts
- Release Package Process Blueprints (Marketplace‑distributed)
- Basic Visual Blueprint Editor (drag‑and‑drop)
- Privacy controls (public/internal/confidential)
- Marketplace with ~50 pre‑built Release Packages and ~200 artifact Templates
- Advanced Visual Blueprint Editor (conditional branching, parallel execution)
- Template Wizard (creation/customization interface)
- AI Teams (multi‑AI Teammate project grouping)
- Advanced audit logs with compliance export
- Spending caps & execution monitoring dashboard
- Restricted privacy tier
- Marketplace community contributions (internal to organization)
- Advanced AI‑Prompt Wizard (version management, performance analytics)
- Integrated APIs (Zapier, Make, custom webhooks)
- Role‑based execution permissions
- Advanced approval workflows (escalation, SLA tracking)

---

## Feature: FEAT-001 — AI Teammate Workforce

### Feature ID and Name

**Feature ID:** FEAT-001
**Feature Name:** AI Teammate Workforce
**PCD Reference:** PCD Section 6, Capability 1; PCD Section 8, For This Release (MVP) – AI Teammate workforce applied to the SDLC

### User-Facing Description

The platform allows users to configure AI Roles — blueprints that define the responsibilities and functional scope of an AI worker (e.g., Product Owner, Software Architect). From these roles, users can instantiate named, persistent AI Teammates. Each teammate retains its identity, configuration, and context across sessions, so users can delegate work and build a consistent, accountable AI workforce. The platform manages the lifecycle of these teammates, including creation, viewing, updating, and deactivation. This feature is the bedrock of the entire SDLC workforce: all artifact generation, review, and collaboration is performed by these AI teammates under human governance.

### Primary Actors

| Actor | Role in Feature |
|:---|:---|
| Platform Administrator | Configures AI Roles (defines name, description, responsibilities) and instantiates AI Teammates from roles. |
| Engineering Lead / Project Lead | Views the available AI Teammates, assigns them to Release Packages, and monitors their configuration. |

### Key Use Case Narratives (Happy Path)

**Use Case: UC-001 — Configure a New AI Role**

**Precondition:** The user is authenticated as a Platform Administrator.

1. The administrator navigates to the AI Role management section.
2. The system displays a list of existing roles and an option to create a new role.
3. The administrator selects "Create New Role" and provides a name, a description, and a set of responsibilities (e.g., "Produces Product Concept Documents", "Approves FEAT‑PRD").
4. The system validates the input and saves the new AI Role.
5. The new role appears in the role list and is available for instantiation.

**Postcondition:** The new AI Role is stored and can be used to instantiate AI Teammates.

**Use Case: UC-002 — Instantiate an AI Teammate from a Role**

**Precondition:** At least one AI Role exists.

1. The administrator selects an existing AI Role.
2. The system displays the role details and an "Instantiate Teammate" action.
3. The administrator provides a unique, human‑readable name for the teammate (e.g., "Alice – Product Owner") and optionally customises a subset of role‑specific parameters (e.g., response style).
4. The system creates the AI Teammate instance, linking it to the role blueprint and the provided configuration.
5. The new teammate appears in the Teammate roster with a persistent identity and is ready to be assigned to work.

**Postcondition:** A new, persistent AI Teammate is instantiated and available for use in Release Packages.

**Use Case: UC-003 — Manage an AI Teammate's Configuration**

**Precondition:** An AI Teammate exists.

1. The administrator navigates to the Teammate roster.
2. The administrator selects a teammate and chooses "Edit Configuration".
3. The system presents the current configuration fields (e.g., display name, role‑specific parameters).
4. The administrator modifies one or more fields and saves.
5. The system updates the teammate's configuration; the change takes effect immediately for future work.

**Postcondition:** The AI Teammate's configuration is updated, retaining its identity and history.

### High-Level Acceptance Criteria

- [ ] A Platform Administrator can create a new AI Role by providing a name, description, and at least one responsibility statement.
- [ ] An AI Role can be used to instantiate multiple uniquely named AI Teammates.
- [ ] Each AI Teammate retains its identity and configuration across user sessions and platform restarts.
- [ ] The roster of AI Teammates can be viewed, filtered, and searched.
- [ ] An AI Teammate can be deactivated (soft‑deleted) without losing its historical contributions.

### Known Dependencies on Other Features

| Depends On (FEAT-ID) | Feature Name | Nature of Dependency |
|:---:|:---|:---|
| — | — | No internal dependencies; this feature is foundational. |

### Scope Boundaries

**In Scope:**
- Creation and management of AI Roles (blueprints).
- Instantiation of named, persistent AI Teammates from roles.
- Basic configuration of teammate parameters (name, role‑specific options).
- Lifecycle management: create, view, update, deactivate.
- Association of AI Teammates with Release Packages (assignment is handled by FEAT-002).

**Out of Scope:**
- AI Teams (grouping of multiple AI Teammates) — deferred.
- Role‑based execution permissions (granular access control) — deferred.
- AI Roles library with default Prompts — deferred.
- Advanced AI‑Prompt Wizard features (version management, analytics) — deferred.

**MVP Flag:** true

---

## Feature: FEAT-002 — Release Package Workflow Engine

### Feature ID and Name

**Feature ID:** FEAT-002
**Feature Name:** Release Package Workflow Engine
**PCD Reference:** PCD Section 6, Capability 2; PCD Section 8, For This Release (MVP) – Release Package execution engine, Basic Visual Blueprint visualizer, Artifact generation with version history, Release Package lifecycle management

### User-Facing Description

Users create and manage Release Packages — structured, end‑to‑end workflows — by selecting from a set of pre‑configured workflow engines. Each engine defines a specific sequence of SDLC artifacts to produce (for example, a "Phase 1 concept‑to‑architecture" engine might produce PCD, FEAT‑PRD, REQ‑PRD, and ARCH‑PRD in that order). The engine governs which artifact types are generated and their dependencies, ensuring that every package follows a proven, coherent structure. The user assigns an AI Teammate to each artifact type required by the engine.

A Release Package can be triggered on‑demand or scheduled. As the package executes, the platform generates artifacts according to the engine's definition and tracks each artifact's version history. A basic visual blueprint (read‑only) shows the workflow structure, dependencies, and current status.

The package lifecycle follows two possible paths:
- **Successful completion:** Draft → In Progress → Complete → Archived
- **Abandonment:** Draft or In Progress → Abandoned → Archived

Every transition requires human approval (FEAT-003), except that a package becomes Complete only after passing the Consistency Review (FEAT-004). An abandoned package cannot be restarted; its artifacts and version history are preserved. Once archived, an abandoned package (like any archived package) may be referenced by other Release Packages for audit or comparison purposes.

### Primary Actors

| Actor | Role in Feature |
|:---|:---|
| Release Manager / Engineering Lead | Creates and configures Release Packages, selects a workflow engine, assigns AI Teammates to the engine‑defined roles, triggers execution, and can abandon a package. |
| Team Member (Viewer) | Views the visual blueprint, artifact versions, and overall package progress. |

### Key Use Case Narratives (Happy Path)

**Use Case: UC-004 — Create a New Release Package**

**Precondition:** The user is authenticated, at least one workflow engine exists, and at least one AI Teammate is available for each artifact type required by the selected engine.

1. The Release Manager navigates to the Release Package creation section.
2. The system displays a list of available workflow engines (each with a name and brief description of the artifact set it produces, e.g., "SDLC Concept to Architecture", "SDLC Full Lifecycle").
3. The Release Manager selects a workflow engine. The system shows the defined artifact types and their order of generation derived from the engine.
4. For each artifact type that requires an AI Teammate, the Release Manager assigns an available teammate from the roster.
5. The Release Manager optionally defines scheduling (on‑demand or a specific time) and names the package.
6. The system creates the package in Draft status and displays the basic visual blueprint reflecting the engine's structure.
7. The package is ready for execution.

**Postcondition:** A new Release Package is created in Draft state, visible in the package list.

**Use Case: UC-005 — Execute a Release Package**

**Precondition:** A Release Package exists in Draft or In Progress state.

1. The Release Manager triggers the package execution (either manually or via the scheduled trigger).
2. The system starts the workflow, invoking the assigned AI Teammates to generate artifacts in the order defined by the selected engine.
3. As each artifact is generated, the system records a new version and updates the visual blueprint status.
4. The package moves to In Progress; artifacts are generated sequentially. Required human approvals (FEAT-003) are requested at each gate.
5. Once all artifacts are generated and approved, and the final consistency review (FEAT-004) passes, the package automatically transitions to Complete.

**Postcondition:** The package is in Complete status, all artifacts are generated, approved, and versioned.

**Use Case: UC-006 — View Package Progress and Artifact Version History**

**Precondition:** A Release Package exists (any status).

1. A Team Member opens the Release Package.
2. The system displays the visual blueprint with the current status of each artifact (e.g., pending, in‑review, approved).
3. The Team Member selects an artifact to view its version history.
4. The system shows a list of versions with timestamps, the generating AI Teammate, and the approval status of each version.
5. The Team Member can drill into a specific version to view the artifact content.

**Postcondition:** The user has visibility into the package's progress and artifact history.

**Use Case: UC-007 — Abandon a Release Package**

**Precondition:** A Release Package exists in Draft or In Progress state.

1. The Release Manager opens the package and selects "Abandon".
2. The system prompts for an optional reason and confirmation.
3. The Release Manager confirms the abandonment.
4. The system halts all active artifact generation and moves the package to Abandoned status.
5. The system prevents any further execution — the package cannot be restarted.
6. The package becomes eligible for archiving; an abandoned package can be archived like a completed one, preserving artifacts and history.

**Postcondition:** The package is in Abandoned status, no further generation is possible, and it is available for archiving.

### High-Level Acceptance Criteria

- [ ] A Release Manager can create a Release Package by selecting a workflow engine; the engine defines the artifact types and their dependencies.
- [ ] The system generates a visual blueprint (read‑only) that correctly reflects the chosen engine's artifact structure and dependencies.
- [ ] A package can be triggered on‑demand and, optionally, at a scheduled time.
- [ ] The package lifecycle progresses through Draft → In Progress → Complete → Archived (successful) or through Draft/In Progress → Abandoned → Archived (abandoned), with mandatory human approval before each transition.
- [ ] A Release Package can be abandoned by a Release Manager; the package transitions to Abandoned status and halts further generation.
- [ ] An abandoned package cannot be restarted; the system prevents any attempt to resume generation on an abandoned package.
- [ ] An abandoned Release Package can be archived, preserving its artifacts and version history, with the same archival behaviour as a completed package.
- [ ] Abandoned packages (whether archived or not) may be referenced by other Release Packages (e.g., for audit trail or dependency comparison).
- [ ] Every artifact generated within a package is versioned, and the full version history is viewable.
- [ ] The visual blueprint updates in real time to reflect the completion state of each artifact.
- [ ] For each artifact type required by the engine, the user must assign an AI Teammate before the package can be executed.

### Known Dependencies on Other Features

| Depends On (FEAT-ID) | Feature Name | Nature of Dependency |
|:---:|:---|:---|
| FEAT-001 | AI Teammate Workforce | The workflow engine relies on AI Teammates to generate artifacts. |
| FEAT-003 | Human‑in‑the‑Loop Approval Framework | Package transitions (including abandonment and archiving) require human approval before advancing. |
| FEAT-004 | Consistency Review Gate | The final package completion requires passing the consistency review. |
| FEAT-005 | Template Library & AI‑Prompt Wizard | Artifact templates define the types available in a package. |

### Scope Boundaries

**In Scope:**
- Creation and configuration of Release Packages: selection of a pre‑configured workflow engine and assignment of AI Teammates per engine‑defined roles.
- Read‑only visual blueprint showing workflow structure and status.
- Artifact generation orchestration; version tracking for every artifact.
- Lifecycle management: Draft, In Progress, Complete, Archived, and Abandoned.
- On‑demand and scheduled triggering.
- Abandonment of a package with halt of generation; archiving of abandoned packages.
- Ability for other Release Packages to reference an abandoned (or an archived abandoned) package.

**Out of Scope:**
- Drag‑and‑drop visual blueprint editing — deferred.
- Advanced visual blueprint with conditional branching and parallel execution — deferred.
- Release Package Process Blueprints (Marketplace‑distributed) — deferred.
- Marketplace with pre‑built packages — deferred.
- Advanced workflow automation beyond the basic sequential execution model.

**MVP Flag:** true

---

## Feature: FEAT-003 — Human‑in‑the‑Loop Approval Framework

### Feature ID and Name

**Feature ID:** FEAT-003
**Feature Name:** Human‑in‑the‑Loop Approval Framework
**PCD Reference:** PCD Section 6, Capability 3; PCD Section 8, For This Release (MVP) – Artifact Review Wizard, Simple approval queue with human review & rejection

### User-Facing Description

Every artifact and every Release Package transition requires explicit human review and approval. The platform provides an approval queue where designated reviewers can see pending items, a review wizard that presents the artifact content along with structured feedback forms, and clear state management (in‑review, approved, rejected). Multi‑reviewer feedback is aggregated and displayed to the decision‑maker. The approval action is mandatory: no artifact can be considered final, and no package can advance to the next stage, without a human approving it. This feature is the cornerstone of the platform's governance model.

In addition to the standard **Approve** and **Reject** decisions, an Approver may choose **Request Re‑review**. This disposition sends the artifact back to the AI Teammate for revision, with the expectation that the Approver will re‑review the updated version before final approval. The re‑review cycle preserves the full approval history and keeps the artifact in the approval queue until the revision is completed and re‑approved.

### Primary Actors

| Actor | Role in Feature |
|:---|:---|
| Approver (e.g., Engineering Lead, Product Lead, Stakeholder) | Reviews artifacts, provides feedback, and approves, rejects, or requests re‑review. |
| Reviewer (any team member) | May provide feedback on artifacts via the review wizard, contributing to the aggregated feedback. |

### Key Use Case Narratives (Happy Path)

**Use Case: UC-008 — Review and Approve an Artifact**

**Precondition:** An artifact has been generated by an AI Teammate and is awaiting approval (status = in‑review).

1. The Approver sees the artifact in their approval queue.
2. The Approver opens the artifact, which launches the review wizard.
3. The wizard displays the artifact content (read‑only) and a structured feedback form (e.g., comments, rating, approve/reject/request‑re‑review decision).
4. The Approver optionally reads aggregated feedback from other reviewers.
5. The Approver enters a review disposition:
   - **Approve** — the artifact is marked as approved.
   - **Reject** — the artifact is rejected; a reason is required.
   - **Request Re‑review** — the artifact is sent back to the AI Teammate for revision; the Approver provides comments indicating the desired changes.
6. The system updates the artifact status accordingly and logs the review disposition with timestamp, user, and outcome.
7. If **Request Re‑review** was selected, the artifact status becomes "Revisions Requested", the AI Teammate is notified, and the artifact will re‑enter the approval queue after revision.

**Postcondition:** The artifact's status is updated (approved, rejected, or revisions requested), and the review disposition is recorded in the audit trail.

**Use Case: UC-009 — Multi‑Reviewer Feedback Aggregation**

**Precondition:** An artifact is in‑review and multiple team members have been invited to provide feedback.

1. Each reviewer opens the artifact from the approval queue.
2. The review wizard presents the artifact and a feedback form.
3. Each reviewer submits their comments and a review disposition (approve/reject/request‑re‑review).
4. The system aggregates all feedback into a consolidated view, showing each reviewer's input.
5. The Approver can view the aggregated feedback before making the final decision.

**Postcondition:** All feedback is collected, visible to the Approver, and preserved with the artifact version.

**Use Case: UC-010 — View Approval Queue**

**Precondition:** The user is authenticated.

1. The user navigates to the approval queue.
2. The system displays a list of all pending approval items (artifacts and package transitions) with their current status, due date, and assignee.
3. The user can filter by status (in‑review, approved, rejected, revisions‑requested) and by Release Package.

**Postcondition:** The user has a clear overview of pending approval work.

### High-Level Acceptance Criteria

- [ ] Every artifact generated within a Release Package must be approved by a human before it can be considered final.
- [ ] Every Release Package lifecycle transition (Draft → In Progress, In Progress → Complete) requires human approval.
- [ ] The review wizard presents the artifact content and a feedback form with at least a comment field and an approve/reject/request‑re‑review decision.
- [ ] An Approver can select "Request Re‑review" as a disposition; the artifact is returned to the AI Teammate for revision and re‑enters the approval queue after the update.
- [ ] Reviewers can submit feedback, and the system aggregates feedback from multiple reviewers.
- [ ] The approval queue shows all pending items with status and is filterable, including the "Revisions Requested" state.
- [ ] All approval actions are logged with timestamp, user, and review disposition.

### Known Dependencies on Other Features

| Depends On (FEAT-ID) | Feature Name | Nature of Dependency |
|:---:|:---|:---|
| FEAT-002 | Release Package Workflow Engine | The approval framework acts on artifacts and packages generated by the workflow engine. |

### Scope Boundaries

**In Scope:**
- Approval queue with status and filtering.
- Review wizard with artifact display and structured feedback form supporting **Approve**, **Reject**, and **Request Re‑review** dispositions.
- Aggregation of multi‑reviewer feedback.
- State management: in‑review, approved, rejected, revisions‑requested.
- Mandatory human approval for artifacts and package transitions.
- Re‑review cycle: after a revision, the artifact is re‑submitted for approval.
- Basic audit logging of approval events.

**Out of Scope:**
- Advanced approval workflows (escalation, SLA tracking) — deferred.
- Role‑based approval permissions (e.g., only certain roles can approve certain artifact types) — deferred.
- Configurable multi‑stage approval flows — deferred.
- Automated revision or AI‑assisted revision suggestions — the revision is performed by the AI Teammate, but the decision to re‑review and the revision guidance is entirely human‑driven.

**MVP Flag:** true

---

## Feature: FEAT-004 — Consistency Review Gate

### Feature ID and Name

**Feature ID:** FEAT-004
**Feature Name:** Consistency Review Gate
**PCD Reference:** PCD Section 6, Capability 4; PCD Section 8, For This Release (MVP) – Consistency Review gate

### User-Facing Description

The platform provides a Consistency Review — a pre‑approval analysis that checks cross‑artifact coherence within a Release Package. It identifies conflicts, missing references, or contradictory specifications across the generated artifacts (e.g., a feature listed in the FEAT‑PRD but not covered by any requirement in the REQ‑PRD).

A Consistency Review runs automatically at the end of each engine‑defined phase, once every artifact required for that phase has been generated and individually approved. This ensures coherence is verified before the package moves to the next phase. In addition, a Release Package Manager may request a consistency review on‑demand at any time while the package is In Progress, allowing mid‑phase validation and early detection of issues.

When the Consistency Review runs, the system analyses the specified artifact set and produces a report. For each inconsistency found, the report presents multiple resolution options — ideally three — so the human reviewer can choose the most appropriate path rather than being constrained to a single suggested fix. The results are presented alongside affected artifacts. The human Approver must review the report and resolve any flagged inconsistencies before the package can advance to the next phase (or, for the final phase, before the package can be marked Complete). When an artifact requires changes as a result of the consistency review, the engine restarts the generation process from that artifact forward: the changed artifact is re‑generated by its assigned AI Teammate, and all downstream dependent artifacts (as defined by the engine's dependency order) are re‑generated in sequence to incorporate the changes. This cascading re‑generation ensures that a fix flows through to all dependent outputs, maintaining end‑to‑end coherence.

### Primary Actors

| Actor | Role in Feature |
|:---|:---|
| Release Package Manager | Requests an on‑demand consistency check during In Progress; reviews the report and resolves flagged issues. |
| Approver (Engineering Lead, Product Lead) | Reviews the consistency report and resolves flagged issues before each phase transition. |
| System (automated) | Performs the consistency analysis at phase gates and on‑demand, generating the report with multiple resolution options. |

### Key Use Case Narratives (Happy Path)

**Use Case: UC-011 — Request an On‑Demand Consistency Review**

**Precondition:** A Release Package is In Progress, with at least two artifacts in approved or in‑progress state.

1. The Release Manager opens the Release Package and selects "Run Consistency Review".
2. The system analyses all currently approved and in‑progress artifacts within the package, checking for cross‑references, coverage gaps, and conflicting statements.
3. The system produces a report listing any issues found. For each issue, the report presents multiple resolution options (ideally three), with references to the specific affected artifacts.
4. The report is attached to the package; the package remains In Progress.
5. The Release Manager reviews the report and resolves issues before proceeding with further artifact generation.

**Postcondition:** A consistency report is available; the package remains In Progress. Any mid‑workflow issues are surfaced early.

**Use Case: UC-012 — Trigger Automatic Phase‑Level Consistency Review**

**Precondition:** A Release Package has completed a set of artifacts belonging to an engine‑defined phase (all artifacts for that phase have been generated and individually approved).

1. The system, as part of the phase transition, initiates the Consistency Review automatically.
2. The system analyses all artifacts generated in the current phase, checking for cross‑references, coverage gaps, and conflicting statements.
3. The system produces a report listing any issues found. For each issue, the report presents multiple resolution options (ideally three), with references to the specific affected artifacts.
4. The report is attached to the package, and the package awaits human resolution before advancing to the next phase (or, for the final phase, before the package becomes Complete).

**Postcondition:** A consistency report is available for the Approver; the package cannot move to the next phase until all issues are resolved.

**Use Case: UC-013 — Review and Resolve Consistency Issues**

**Precondition:** A consistency report exists with flagged issues.

1. The Approver opens the consistency report.
2. The report displays each issue with a description, affected artifacts, and multiple resolution options (ideally three per issue).
3. The Approver reviews each issue and selects a resolution option for each. The Approver may also provide a custom resolution with justification.
4. For any artifact requiring changes as a result of the selected resolution, the system identifies the earliest affected artifact in the engine's dependency order.
5. The engine restarts generation from that artifact: the artifact is re‑generated by its assigned AI Teammate, and all downstream dependent artifacts are re‑generated in sequence, incorporating the changes.
6. After all cascading re‑generations complete and the regenerated artifacts pass individual approval (FEAT-003), the Approver returns to the package and can proceed with the phase transition or final completion.

**Postcondition:** All consistency issues are resolved, affected artifacts and their dependents are re‑generated and approved, and the package is ready to advance to the next phase or to be marked Complete.

### High-Level Acceptance Criteria

- [ ] A Release Package Manager can request a Consistency Review on‑demand at any point while the package is In Progress; the review covers all approved and in‑progress artifacts at that moment.
- [ ] A Consistency Review runs automatically at the end of each engine‑defined phase, when all artifacts required for that phase are generated and individually approved, before the package can advance to the next phase.
- [ ] A final Consistency Review runs automatically after the last phase before the package can be marked Complete.
- [ ] The analysis checks for coverage gaps (e.g., a feature in FEAT‑PRD not addressed in REQ‑PRD) and cross‑artifact contradictions.
- [ ] For each inconsistency found, the report presents multiple resolution options — ideally three — with a description and reference to the relevant artifacts.
- [ ] The Approver can view the report and must resolve all issues before the package can advance to the next phase (or complete).
- [ ] When an artifact requires changes following a consistency review resolution, the engine restarts generation from that artifact; all downstream dependent artifacts (as defined by the engine's dependency order) are re‑generated in sequence to incorporate the changes.
- [ ] A resolved issue is marked as closed, and the resolution (selected option and any custom justification) is recorded in the audit trail.

### Known Dependencies on Other Features

| Depends On (FEAT-ID) | Feature Name | Nature of Dependency |
|:---:|:---|:---|
| FEAT-002 | Release Package Workflow Engine | The consistency check is performed on the artifacts generated by the workflow engine; cascading re‑generation follows the engine's dependency order. |
| FEAT-003 | Human‑in‑the‑Loop Approval Framework | The human must act on the consistency report as part of the approval process; re‑generated artifacts must pass individual approval. |

### Scope Boundaries

**In Scope:**
- On‑demand consistency review, requestable by the Release Package Manager at any time while the package is In Progress.
- Automatic consistency review at the end of each engine‑defined phase, and a final review before package completion.
- Cross‑artifact coherence checks (coverage, contradictions) within a single Release Package.
- Generation of a human‑readable report with multiple resolution options per issue (ideally three).
- Human review and resolution of flagged issues.
- Cascading re‑generation: when an artifact is changed, all downstream dependent artifacts are re‑generated in engine‑defined dependency order.
- Integration with the phase transition gates and package completion gate.

**Out of Scope:**
- Cross‑package consistency checks (packages are independent).
- AI‑assisted automatic resolution of issues (only human selection from presented options or custom resolution).
- Consistency checks beyond the SDLC artifact types (e.g., for non‑SDLC packages in future domains).

**MVP Flag:** true

---

## Feature: FEAT-005 — Template Library & AI‑Prompt Wizard

### Feature ID and Name

**Feature ID:** FEAT-005
**Feature Name:** Template Library & AI‑Prompt Wizard
**PCD Reference:** PCD Section 6, Capability 5; PCD Section 8, For This Release (MVP) – Fixed template library, Basic AI‑Prompt Wizard

### User-Facing Description

The platform provides a fixed library of pre‑built artifact templates, which are associated directly with the workflow engines. When a Release Package is configured and an engine is selected (as part of FEAT-002), the engine defines the exact templates and their sequence. Users do not browse or independently choose templates; instead, the AI‑Prompt Wizard is launched from within the Release Package for each artifact type that the engine requires.

The AI‑Prompt Wizard guides users through a role‑specific series of questions to seed the artifact generation. For example, to create a Product Concept Document, the wizard asks the Product Owner for the product name, problem statement, and differentiators. The user’s answers are combined with the engine‑determined template, and the assigned AI Teammate produces a coherent first draft. This feature ensures that every artifact generated for a given engine follows a consistent structure and that the AI Teammate receives the necessary context for high‑quality output, without the user needing to understand or select templates.

### Primary Actors

| Actor | Role in Feature |
|:---|:---|
| Release Manager / Project Lead | Initiates the AI‑Prompt Wizard from within a Release Package for a specific artifact type; may answer wizard questions directly or delegate them. |
| Product Owner / Domain Expert | Answers the wizard's role‑specific questions to provide the context needed for artifact generation. |

### Key Use Case Narratives (Happy Path)

**Use Case: UC-014 — Initiate AI‑Prompt Wizard from a Release Package**

**Precondition:** A Release Package exists with a selected workflow engine, and the user has navigated to the artifact that needs to be generated next (as defined by the engine’s sequence).

1. The user views the Release Package’s visual blueprint, which shows the next artifact type pending generation.
2. The user selects the artifact type and chooses “Start AI‑Prompt Wizard”.
3. The system determines the correct template for that artifact type based on the engine definition and launches the wizard.
4. The wizard displays the role‑specific question flow associated with that template (e.g., for a PCD: “What is the product name?”, “Who is the target user?”).

**Postcondition:** The wizard is active and ready to collect input; the user progresses through the questions.

**Use Case: UC-015 — Complete the AI‑Prompt Wizard to Generate an Artifact**

**Precondition:** The AI‑Prompt Wizard is running for a specific artifact type, and the user has answered all required questions.

1. After answering all questions, the user submits the prompt.
2. The system validates that all mandatory fields are filled.
3. The assigned AI Teammate (from the Release Package’s configuration) generates an artifact draft based on the engine’s template and the user’s answers.
4. The generated artifact is saved to the Release Package with a new version entry and becomes available for human review (FEAT-003).

**Postcondition:** A new artifact version is created, adhering to the engine’s template and incorporating the user’s input.

### High-Level Acceptance Criteria

- [ ] For each workflow engine, the platform automatically selects the correct artifact template when the AI‑Prompt Wizard is launched for an artifact type defined by that engine.
- [ ] The AI‑Prompt Wizard presents a sequence of questions that are relevant to the selected template and the role of the assigned AI Teammate, without requiring template knowledge from the user.
- [ ] The wizard validates that all required questions are answered before submission.
- [ ] The generated artifact is properly structured according to the engine‑supplied template and includes the user’s answers as content.

### Known Dependencies on Other Features

| Depends On (FEAT-ID) | Feature Name | Nature of Dependency |
|:---:|:---|:---|
| FEAT-001 | AI Teammate Workforce | The wizard relies on an assigned AI Teammate to generate the artifact. |
| FEAT-002 | Release Package Workflow Engine | The templates are engine‑specific; the wizard is triggered from within a Release Package that has an engine selected. |

### Scope Boundaries

**In Scope:**
- Fixed library of pre‑built SDLC artifact templates, accessible only through their associated workflow engines.
- AI‑Prompt Wizard with role‑specific question flows, launched from within a Release Package for the next engine‑required artifact.
- Integration with the Release Package’s assigned AI Teammate for draft generation.
- Automatic template selection; users do not browse or independently pick templates.

**Out of Scope:**
- A user‑facing template browser or independent template selection — the templates are always engine‑determined.
- Template Wizard (creation/customization interface) — deferred.
- Advanced AI‑Prompt Wizard (version management, performance analytics) — deferred.
- Templates for non‑SDLC domains (future).

**MVP Flag:** true

---

## Feature: FEAT-006 — Cost Visibility Dashboard

### Feature ID and Name

**Feature ID:** FEAT-006
**Feature Name:** Cost Visibility Dashboard
**PCD Reference:** PCD Section 6, Capability 6; PCD Section 8, For This Release (MVP) – Basic cost visibility dashboard

### User-Facing Description

The platform provides a basic dashboard that shows the user their current execution usage, the cost incurred so far, and the remaining trial credits (or subscription balance). The dashboard surfaces metrics such as the number of artifacts generated, number of AI Teammate interactions, and the associated cost. This gives operational visibility into resource consumption, helping users stay within their budget and understand the value they are receiving. The dashboard is simple and focuses on the metrics most relevant to the MVP pricing model.

### Primary Actors

| Actor | Role in Feature |
|:---|:---|
| Platform Administrator / Account Owner | Views the dashboard to monitor usage and costs. |
| Team Member (Viewer) | May view the dashboard if permissions allow, to see the team's consumption. |

### Key Use Case Narratives (Happy Path)

**Use Case: UC-016 — View Current Usage and Cost**

**Precondition:** The user is authenticated and has access to the dashboard.

1. The user navigates to the cost dashboard.
2. The system displays the total number of artifacts generated, total AI Teammate interaction credits used, and the resulting cost in the account's currency.
3. The dashboard shows the current billing period and the usage trend (e.g., a simple line chart comparing this period to the previous one).

**Postcondition:** The user has a clear, up‑to‑date view of consumption.

**Use Case: UC-017 — Check Remaining Trial Credits**

**Precondition:** The user is on a trial plan with a credit limit.

1. The user opens the cost dashboard.
2. The system prominently displays the remaining trial credits (e.g., "87 of 100 executions remaining") and the trial expiration date.
3. The system provides a link to upgrade to a paid plan if credits are low.

**Postcondition:** The user knows exactly how many free executions are left.

### High-Level Acceptance Criteria

- [ ] The dashboard displays the count of artifacts generated and the number of AI Teammate interactions (or equivalent usage metric) for the current billing period.
- [ ] The dashboard shows the total cost incurred for the current period, calculated from the usage metrics.
- [ ] For trial users, the dashboard prominently displays remaining credits and the trial expiration date.
- [ ] The dashboard data is refreshed at least daily; near‑real‑time updates are acceptable but not required for MVP.
- [ ] The dashboard is accessible to the account owner and optionally to designated team members.

### Known Dependencies on Other Features

| Depends On (FEAT-ID) | Feature Name | Nature of Dependency |
|:---:|:---|:---|
| FEAT-002 | Release Package Workflow Engine | Usage data is derived from the execution of Release Packages and artifact generation. |

### Scope Boundaries

**In Scope:**
- Basic dashboard showing usage counts (artifacts, interactions), cost, and trial credits remaining.
- Simple trend visualisation (current period vs previous).
- Access for account owner.

**Out of Scope:**
- Spending caps and execution monitoring dashboard — deferred.
- Advanced cost analytics (breakdown by AI Teammate, by package, by artifact type) — deferred.
- Customisable dashboards or exportable reports — deferred.
- Integration with external billing systems — deferred.

**MVP Flag:** true

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| | | |
| | | |

---

## Traceability

```trace
schema: 1
artifact: "ALS-RP2-01002"
version: "2"
last_updated_at: "2026-08-07T15:33:48Z"
items:
  - id: FEAT-001
    sources: ["PCD §Section 6 Capability 1", "PCD §Section 8 For This Release (MVP) – AI Teammate workforce"]
  - id: FEAT-002
    sources: ["PCD §Section 6 Capability 2", "PCD §Section 8 For This Release (MVP) – Release Package execution engine, Basic Visual Blueprint visualizer, Artifact generation with version history, Release Package lifecycle management"]
  - id: FEAT-003
    sources: ["PCD §Section 6 Capability 3", "PCD §Section 8 For This Release (MVP) – Artifact Review Wizard, Simple approval queue"]
  - id: FEAT-004
    sources: ["PCD §Section 6 Capability 4", "PCD §Section 8 For This Release (MVP) – Consistency Review gate"]
  - id: FEAT-005
    sources: ["PCD §Section 6 Capability 5", "PCD §Section 8 For This Release (MVP) – Fixed template library, Basic AI‑Prompt Wizard"]
  - id: FEAT-006
    sources: ["PCD §Section 6 Capability 6", "PCD §Section 8 For This Release (MVP) – Basic cost visibility dashboard"]
```

