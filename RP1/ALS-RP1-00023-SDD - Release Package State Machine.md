# Release Package State Machine

**Document ID:** ALS-RP1-00023-SDD  
**Version:** 1.0.0  
**Status:** Draft  
**Date:** 2026-04-27  
**Audience:** Engineering, Architecture, Product Leadership

**Purpose:** This document formally specifies the Release Package state machine, including all valid states, transitions, entry/exit conditions, and recovery flows. This specification is the authoritative reference for Release Package lifecycle management and complements **ALS-RP1-00020-REQ — Alongside AI Teammate Execution Requirements**.

---

## Table of Contents

1. [Overview](#1-overview)
2. [State Definitions](#2-state-definitions)
3. [Transitions](#3-transitions)
4. [Entry and Exit Conditions](#4-entry-and-exit-conditions)
5. [Recovery and Failure Flows](#5-recovery-and-failure-flows)
6. [State Machine Diagram](#6-state-machine-diagram)

---

## 1. Overview

A **Release Package** is a concrete instantiation of a **Release Package Process Blueprint** with specified operating parameters. The Release Package state machine governs its lifecycle from creation through completion, failure, rollback, or archival.

### States

There are **seven** valid Release Package states:

| # | State | Type | Description |
|---|---|---|---|
| 1 | **Draft** | Initial | Release Package instantiated but execution not yet started |
| 2 | **In Progress** | Active | Execution has started; one or more steps are executing or completed |
| 3 | **Execution Paused** | Transient | Step execution failed; Release Package awaiting Department Lead recovery decision |
| 4 | **Complete** | Terminal (Success) | All steps executed successfully; Release Package execution complete |
| 5 | **Failed** | Terminal (Failure) | Department Lead aborted Release Package during Execution Paused state; no further steps will execute |
| 6 | **Rolled Back** | Terminal (Rollback) | Department Lead initiated rollback; all artifacts created archived; Release Package terminated |
| 7 | **Archived** | Terminal (Historical) | Release Package archived for historical records; no further operations permitted |

---

## 2. State Definitions

### 2.1 Draft

**Entry Condition:**
- Release Package instantiated from Release Package Process Blueprint by Department Lead with active `rp_blueprint_access` grant (ALS-RP1-00019-REQ REQ-RPTA-001 through REQ-RPTA-005)

**Characteristics:**
- No steps have executed
- No artifacts have been created
- Department Lead may modify Release Package operating parameters (e.g., sensitivity classifications per step) before transitioning to In Progress
- Release Package initiator has not yet initiated execution

**Exit Condition:**
- Department Lead initiates execution → transition to **In Progress**

---

### 2.2 In Progress

**Entry Condition:**
- Release Package transitions from **Draft** when Department Lead initiates execution

**Characteristics:**
- Execution engine (Workflow Orchestration service) is executing scheduled steps
- Steps may be running sequentially or in parallel, depending on the Release Package Process Blueprint DAG
- Artifacts may be created by AI Teammate steps (AI-authored) or human actions (human-authored)
- At least one step is currently executing, or steps are queued for execution
- All parallel steps continue executing even if an independent step fails (REQ-EXEC-020)

**Sub-states (Informal):**
- **In Progress (Executing)** — At least one step is actively executing
- **In Progress (Paused for Manual Input)** — Awaiting human decision on an artifact (e.g., Owner approval before next step), but this is a user-facing pause, not Release Package state pause

**Exit Conditions:**
- All steps execute successfully → transition to **Complete**
- A step fails with permanent failure classification → transition to **Execution Paused**

---

### 2.3 Execution Paused

**Entry Condition:**
- Release Package transitions from **In Progress** when a step execution fails permanently (REQ-EXEC-018):
  - All configured retries exhausted without success
  - Permanent failure classification detected (authentication error, invalid input, artifact dependency missing, timeout exceeded, etc.)
  - Both primary LLM (Anthropic) and fallback LLM (Abacus AI) exhausted

**Characteristics:**
- One or more steps have failed with permanent failure classification
- Sequential steps dependent on the failed step remain unscheduled (REQ-EXEC-020)
- Parallel steps continue executing (REQ-EXEC-020)
- Release Package has recorded failure with full execution trace and error details (REQ-EXEC-023)
- Department Lead is notified with failure details and recovery options (REQ-EXEC-020)
- Release Package awaits Department Lead decision

**Recovery Options (REQ-EXEC-021):**

The Department Lead has three options:

| Option | Action | Next State | Artifact Behavior | Further Steps |
|---|---|---|---|---|
| **(a) Retry Failed Step** | Re-execute the failed step with fresh retry budget | **In Progress** | Failed artifact remains in place; new execution attempt creates new version or revises existing artifact per Release Package design | Resume from next scheduled step after retry succeeds |
| **(b) Manually Resolve** | Department Lead manually edits artifact content to fix failure; marks step as manually resolved | **In Progress** | Artifact transitions from **Failed** to **Draft** state (REQ-EXEC-022); step marked as **Manually Resolved** | Resume execution from next scheduled step |
| **(c) Abort Release Package** | Cancel Release Package execution; no further steps execute | **Failed** | Artifacts created to date remain in their current lifecycle state (REQ-EXEC-021(c)); no state change | Release Package terminates; Department Lead may optionally rollback artifacts (REQ-EXEC-031) |

**Rollback Option (REQ-EXEC-031):**

If Release Package has reached a terminal state or from Execution Paused, the Department Lead may additionally choose to **rollback all artifacts created to date**:
- All artifacts created as part of Release Package execution transition to **Archived** state
- Release Package transitions to **Rolled Back** state
- System marks artifacts as "rollback candidates" in metadata for audit clarity
- Department Lead provides a justification note for the rollback
- Cost incurred is retained in audit log (not refunded)

**Exit Conditions:**
- Department Lead chooses option (a) or (b) → transition to **In Progress**
- Department Lead chooses option (c) to abort → transition to **Failed**
- Department Lead chooses to rollback → transition to **Rolled Back**

---

### 2.4 Complete

**Entry Condition:**
- Release Package transitions from **In Progress** when all steps complete successfully without permanent failures

**Characteristics:**
- All steps have executed successfully (or been skipped per conditional logic in Release Package Process Blueprint)
- All artifacts created have been finalized
- Cost is finalized and recorded (REQ-EXEC-028)
- Release Package execution is finished
- Terminal state — no further step execution

**Exit Condition:**
- (Implicit, optional) Department Lead may archive Release Package for historical records → transition to **Archived**

---

### 2.5 Failed

**Entry Condition:**
- Release Package transitions from **Execution Paused** when Department Lead chooses to abort (option c, REQ-EXEC-021)

**Characteristics:**
- Release Package execution has been terminated by Department Lead decision
- All artifacts created to date remain in their current lifecycle state; no automatic state change (REQ-EXEC-021(c))
- All pending or queued steps are cancelled
- Cost incurred up to point of failure is retained (REQ-EXEC-028)
- Terminal state — no further step execution
- Department Lead may optionally rollback artifacts from this state (REQ-EXEC-031)

**Exit Condition:**
- (Implicit, optional) Department Lead may initiate rollback → transition to **Rolled Back**
- (Implicit, optional) Department Lead may archive Release Package → transition to **Archived**

---

### 2.6 Rolled Back

**Entry Condition:**
- Release Package transitions from **Execution Paused** or **Failed** when Department Lead initiates rollback (REQ-EXEC-031):
  - All artifacts created as part of Release Package execution are transitioned to **Archived** state
  - Artifacts marked as "rollback candidates" in metadata
  - All step executions marked as rolled back in execution trace
  - Department Lead provides written justification

**Characteristics:**
- All artifacts created have been archived
- Release Package execution is complete and undone
- Cost incurred is retained in audit log (not refunded)
- Terminal state — no further step execution on this Release Package instance
- Department Lead may optionally **re-execute** by creating a new Release Package instance from the same blueprint (REQ-EXEC-032)

**Re-execution Flow (REQ-EXEC-032):**
- Department Lead creates a new Release Package instance with the same Release Package Process Blueprint
- New instance has a new Release Package ID (`release_package_id`)
- Execution begins from step 1 (not from step after failure)
- New instance is billed separately; prior rollback cost is not refunded

**Exit Condition:**
- (Implicit, optional) Department Lead may archive Release Package → transition to **Archived**

---

### 2.7 Archived

**Entry Condition:**
- Release Package transitions to **Archived** from any terminal state (**Complete**, **Failed**, **Rolled Back**) for historical record-keeping

**Characteristics:**
- Release Package is immutable; no further operations permitted
- Release Package and all associated artifacts are retained for audit and historical purposes
- Execution traces and artifact versions remain accessible for compliance reporting (7-year retention, REQ-EXEC-024)
- Terminal state

**Exit Condition:**
- None. Archived is the final state.

---

## 3. Transitions

### 3.1 Valid Transitions Summary

| From State | To State | Trigger | Requirements |
|---|---|---|---|
| **Draft** | **In Progress** | Department Lead initiates execution | Release Package fully configured with operating parameters |
| **In Progress** | **Complete** | All steps complete successfully | No permanent step failures |
| **In Progress** | **Execution Paused** | Step fails with permanent failure | Permanent failure classification confirmed; retries exhausted; both LLMs failed |
| **Execution Paused** | **In Progress** | Department Lead chooses option (a) or (b): retry or manually resolve | Failed step re-executed or manually resolved |
| **Execution Paused** | **Failed** | Department Lead chooses option (c): abort | Release Package execution cancelled |
| **Execution Paused** | **Rolled Back** | Department Lead initiates rollback | All artifacts archived; metadata updated |
| **Failed** | **Rolled Back** | Department Lead initiates rollback | All artifacts archived; metadata updated |
| **Complete** | **Archived** | Department Lead archives for historical records | (Optional) |
| **Failed** | **Archived** | Department Lead archives for historical records | (Optional) |
| **Rolled Back** | **Archived** | Department Lead archives for historical records | (Optional) |

### 3.2 Invalid Transitions

The following transitions are **not permitted**:

- **Execution Paused** → **Complete** — Cannot auto-recover and continue; requires explicit Department Lead action
- **Complete** → **In Progress** — Execution cannot resume once complete
- **Failed** → **In Progress** — Failed Release Package cannot resume execution; must create new instance
- **Rolled Back** → **In Progress** — Rolled back Release Package cannot resume; must create new instance
- **Archived** → any other state — Archived is immutable and final
- **Draft** → **Complete**, **Failed**, **Rolled Back** — Must transition through In Progress

---

## 4. Entry and Exit Conditions

### 4.1 Entry Conditions Summary

| State | Entry Condition | Preconditions | Postconditions |
|---|---|---|---|
| **Draft** | Release Package instantiated | (a) Blueprint template exists; (b) Department Lead holds active `rp_blueprint_access` grant; (c) Operating parameters specified (sensitivity classifications, timeout, etc.) | Release Package ID generated; initial state recorded in audit log |
| **In Progress** | Execution initiated by Department Lead | (a) Release Package in Draft state; (b) Operating parameters finalized; (c) Release Package Process Blueprint steps validated | First step scheduled for execution; Release Package state changed in audit log; cost tracking initialized |
| **Execution Paused** | Step fails permanently | (a) Release Package in In Progress; (b) Step execution completes with permanent failure; (c) Retries exhausted; (d) Both primary and fallback LLMs failed (if applicable) | Execution trace recorded with failure details; Department Lead notified; Release Package awaits decision |
| **Complete** | All steps complete successfully | (a) Release Package in In Progress; (b) All steps executed without permanent failures; (c) All parallel/sequential dependencies satisfied | Release Package marked complete in audit log; all artifacts finalized; execution costs recorded individually to Billing & Usage service as each step completed |
| **Failed** | Department Lead aborts | (a) Release Package in Execution Paused; (b) Department Lead explicitly chooses option (c) to abort | Pending steps cancelled; execution trace updated; Release Package marked failed in audit log; all completed execution costs retained in Billing & Usage service (not refunded) |
| **Rolled Back** | Department Lead initiates rollback | (a) Release Package in Execution Paused or Failed; (b) Department Lead explicitly chooses to rollback; (c) Justification provided | All artifacts transitioned to Archived; metadata marked as "rollback candidates"; execution trace updated; audit log records rollback with justification |
| **Archived** | Department Lead archives | (a) Release Package in terminal state (Complete, Failed, or Rolled Back); (b) (Optional) Department Lead chooses to archive; (c) Audit trail exists | Release Package and all associated artifacts immutable; historical state finalized; 7-year retention begins |

### 4.2 Exit Conditions Summary

| State | Exit Condition | Next State | Postconditions |
|---|---|---|---|
| **Draft** | Execution initiated | **In Progress** | First step scheduled; execution engine begins orchestration |
| **In Progress** | All steps complete successfully | **Complete** | Artifacts finalized; execution costs recorded individually to Billing & Usage service |
| **In Progress** | Step fails permanently | **Execution Paused** | Failure trace recorded; Department Lead notified; waiting for decision |
| **Execution Paused** | Option (a): Retry | **In Progress** | Failed step re-executed with fresh retry budget; execution resumes |
| **Execution Paused** | Option (b): Manually resolve | **In Progress** | Artifact transitions to Draft; step marked Manually Resolved; execution resumes |
| **Execution Paused** | Option (c): Abort | **Failed** | Pending steps cancelled; execution trace finalized |
| **Execution Paused** | Rollback initiated | **Rolled Back** | Artifacts archived; metadata updated; no further execution on this instance |
| **Failed** | (Optional) Rollback initiated | **Rolled Back** | Artifacts archived; metadata updated |
| **Failed** | (Optional) Archive | **Archived** | Release Package immutable; historical state |
| **Complete** | (Optional) Archive | **Archived** | Release Package immutable; historical state |
| **Rolled Back** | (Optional) Archive | **Archived** | Release Package immutable; historical state |

---

## 5. Recovery and Failure Flows

### 5.1 Step Failure Recovery Flow

```
[In Progress] 
    ↓ (step fails permanently)
[Execution Paused] 
    ↓ (Department Lead decision)
    ├─→ Option (a): Retry failed step
    │       ↓
    │   [In Progress] (execute step again with fresh retry budget)
    │       ↓ (success)
    │   [In Progress] (resume subsequent steps)
    │       ↓ (all complete)
    │   [Complete]
    │
    ├─→ Option (b): Manually resolve
    │       ↓
    │   (Department Lead edits artifact; artifact transitions Draft → Draft)
    │   [In Progress] (resume from next step)
    │       ↓ (all complete)
    │   [Complete]
    │
    └─→ Option (c): Abort
            ↓
        [Failed] (no artifact state change; artifacts remain as-is)
            ↓ (optional: rollback)
        [Rolled Back] (artifacts archived)
            ↓ (optional: re-execute with new instance)
        (Create new Release Package instance)
```

### 5.2 Rollback and Re-execution Flow

```
[Execution Paused] or [Failed]
    ↓ (Department Lead initiates rollback)
[Rolled Back]
    (All artifacts → Archived)
    (Execution costs retained in Billing service, not refunded)
    ↓ (optional: re-execute)
(Department Lead creates new Release Package instance from same blueprint)
    ↓
[Draft] (new instance)
    ↓
[In Progress] (execution from step 1)
    ↓ (success)
[Complete] (new instance; new execution costs billed separately)
```

### 5.3 Failure Paths

**Path 1: Transient Step Failure → Automatic Retry**
- Step execution encounters transient failure (rate limit, temporary service unavailability)
- Retry mechanism activates (automatic backoff per AI Teammate experience level)
- All retries succeed → **In Progress** continues
- Release Package does not transition to Execution Paused

**Path 2: Permanent Step Failure → Execution Paused**
- Step execution encounters permanent failure (auth error, invalid input, artifact dependency missing, timeout exceeded)
- All retries exhausted → Permanent failure classification confirmed
- Release Package transitions to **Execution Paused**
- Department Lead intervention required (retry, manually resolve, or abort)

**Path 3: Sequential Step Dependency Failure → Execution Paused**
- Step depends on a previous step
- Previous step fails permanently
- Dependent step is never scheduled (REQ-EXEC-020)
- Release Package transitions to **Execution Paused**
- Department Lead must retry or rollback the entire Release Package

**Path 4: Parallel Step Failure → Partial In Progress**
- Release Package has parallel steps (independent of each other)
- One step fails permanently
- Other parallel steps continue executing (REQ-EXEC-020)
- When all steps complete or fail, Release Package transitions to Execution Paused (once all in-flight steps complete) or Complete (if others succeed)

---

## 6. State Machine Diagram

### State Diagram (PlantUML)

```plantuml
@startuml Release Package State Machine

[*] --> Draft: Instantiate from Blueprint

Draft --> InProgress: Department Lead\ninitiate execution

InProgress --> Complete: All steps complete\nsuccessfully
InProgress --> ExecutionPaused: Step fails\npermanently

ExecutionPaused --> InProgress: Option (a): Retry\nfailed step
ExecutionPaused --> InProgress: Option (b): Manually\nresolve artifact
ExecutionPaused --> Failed: Option (c): Abort\nRelease Package
ExecutionPaused --> RolledBack: Initiate rollback

Failed --> RolledBack: Initiate rollback\n(optional)
Failed --> Archived: Archive for\nhistorical records

Complete --> Archived: Archive for\nhistorical records

RolledBack --> Archived: Archive for\nhistorical records

Archived --> [*]

note right of Draft
  Initial state after
  Release Package instantiation
  Operating parameters configured
end note

note right of InProgress
  Steps executing
  Sequential/parallel per Blueprint DAG
  Artifacts being created
end note

note right of ExecutionPaused
  Awaiting Department Lead decision:
  (a) Retry failed step
  (b) Manually resolve
  (c) Abort Release Package
  (d) Initiate rollback
end note

note right of ExecutionPaused
  NOTE: From Execution Paused,
  Department Lead may also choose
  to rollback → RolledBack state
end note

note right of Complete
  Terminal state (success)
  All steps completed without
  permanent failures
  Cost finalized
end note

note right of Failed
  Terminal state (failure)
  Aborted by Department Lead
  Artifacts remain in current state
  Cost finalized
end note

note right of RolledBack
  Terminal state (rollback)
  All artifacts archived
  Cost retained (not refunded)
  May re-execute via new instance
end note

note right of Archived
  Terminal, immutable state
  Retention: 7 years
  Audit trail preserved
end note

@enduml
```

### Rendered Diagram

To render this diagram, use:
- **Kroki (Online):** https://kroki.io/plantuml/svg/[URL-encoded PlantUML]
- **PlantUML (Local):** `plantuml -Tsvg state-machine.puml`
- **Mermaid (Alternative):** Convert to Mermaid syntax if preferred

---

## 8. Relationship to Artifact Lifecycle

Release Package states and Artifact lifecycle states are **orthogonal but coordinated**:

| Release Package State | Artifact Lifecycle Impact |
|---|---|
| **Draft** | No artifacts created |
| **In Progress** | Artifacts created and transitioned through lifecycle (Draft → AI Polishing → In Review → Consistency Review → Approved → Archived) |
| **Execution Paused** | Artifact creation paused; existing artifacts frozen in current state |
| **Complete** | All artifacts finalized (Approved or Archived) |
| **Failed** | Artifacts remain in current state; no further transitions initiated by Release Package |
| **Rolled Back** | All artifacts created → Archived state (override any prior state) |
| **Archived** | All artifacts remain in their transitioned states; Release Package no longer orchestrates changes |

### Important Distinction

A Release Package's state is **independent** of the artifact states it contains. An artifact can be in **In Review** state while the Release Package is in **Complete** state (if the Release Package has no further steps and all artifacts have been submitted for review independently).

---

## 9. Related Documents

- **ALS-RP1-00020-REQ — Alongside AI Teammate Execution Requirements** (authoritative source for failure classification, retry policies, timeout thresholds, cost tracking)
- **ALS-RP1-00015-REQ — Alongside Artifact Requirements** (authoritative source for artifact lifecycle states and transitions)
- **ALS-RP1-00003-FEAT — Alongside Feature Description** (Release Package definition and overall workflow model)
- **ALS-RP1-00004-SWAD — Alongside Service Architecture** (Workflow Orchestration service responsibilities)

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
