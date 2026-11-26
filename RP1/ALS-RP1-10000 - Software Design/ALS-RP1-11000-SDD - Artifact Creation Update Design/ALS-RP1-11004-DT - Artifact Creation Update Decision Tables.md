# Artifact Creation and Update — Decision Tables

**Document ID:** ALS-RP1-11004-SDD  
**Version:** 1.0.0  
**Status:** Draft  
**Date:** 2026-04-14  
**Audience:** Engineering, Architecture  

**Related Documents:**
- ALS-RP1-00005-DATA — Alongside Data Model
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements
- ALS-RP1-00019-REQ — Alongside Artifact Access Control Requirements
- ALS-RP1-11001-REQ — Artifact Creation Update Requirements
- ALS-RP1-11003-SDD — Artifact Creation Update State Machine Specification
- ALS-RP1-11005-SDD — Artifact Creation Update Operation Contracts
- ALS-RP1-90011-STD — Activity Specification Standard for Code Generation
- ALS-RP1-10004-SDD — Artifact Workflow Decision Tables *(full decision table source)*

> **Layer 4 — Decision Logic (Component Scope)**
> This document is Layer 4 of the five-layer specification defined in ALS-RP1-90011-STD, scoped
> to the **Artifact Creation and Update** component. It provides complete and exclusive decision
> tables for every conditional in Phases 1, 2, and 2b of the Artifact workflow that involves
> more than two input variables or whose logic is non-trivial.
>
> - **Complete:** every valid input combination has exactly one matching row.
> - **Exclusive:** no two rows match the same input combination.
> - `—` in an input cell means "don't care" (matches any value for that input).
>
> Tables governing the human review cycle (DT-03 through DT-07, DT-09) and Consumer access
> checks are out of scope for this component and are specified in ALS-RP1-10004-SDD.

---

## Table of Contents

1. [DT-Sens: Sensitivity Classification Cascade](#dt-sens-sensitivity-classification-cascade)
2. [DT-01: Owner Eligibility](#dt-01-owner-eligibility)
3. [DT-02: Reviewer Eligibility](#dt-02-reviewer-eligibility)
4. [DT-08: Sensitivity Classification — Consumer Access](#dt-08-sensitivity-classification--consumer-access)
5. [DT-POL: AI Polish Cycle Next-Action Routing](#dt-pol-ai-polish-cycle-next-action-routing)

---

## DT-Sens: Sensitivity Classification Cascade

**Purpose:** Resolves the `sensitivity_classification` for each Artifact produced by a Workflow execution. This is the authoritative precedence order for the cascade. Applied in OP-01 / OP-02 (ALS-RP1-11005-SDD).

**Input:** The first source in priority order that has a non-null value wins. All subsequent sources are ignored.

| Priority | Source | Column / Field | Condition for Use |
|---|---|---|---|
| 1 | Initiator-supplied explicit value | `artifact_config.sensitivity_classification` | Provided in the OP-01 request body (non-null) |
| 2 | blueprint_step default | `blueprint_step.default_sensitivity_classification` | Explicit value absent; column is non-null |
| 3 | artifact_template default | `artifact_template.default_sensitivity_classification` | Priorities 1–2 absent; column is non-null |
| 4 | Platform default | literal `'Internal'` | No other source provides a non-null value |

**Validation:** After resolution, the resolved value must be a valid enum member: `Public`, `Internal`, `Confidential`, `Restricted`. Any other value returns HTTP 422 `INVALID_SENSITIVITY`.

**Post-resolution constraint:** The resolved `sensitivity_classification` governs Owner and Reviewer eligibility (DT-01, DT-02). If the Initiator supplies an explicit value that restricts eligibility beyond the owners already designated, the OP-01 call must fail with `OWNER_NOT_ELIGIBLE` before the execution record is created.

---

## DT-01: Owner Eligibility

**Purpose:** Determines whether a given actor is eligible to be assigned as Owner for an Artifact, based on the Artifact's sensitivity classification and the actor's category.

**Referenced by:** OP-01 (Trigger Workflow), OP-03 (Assign Owner), FSM T-01 guard, FSM T-02 guard.

**Inputs:**
- `sensitivity_classification`: Public | Internal | Confidential | Restricted
- `actor_category`: User | Department Lead | Administrator | AI Teammate

**Output:** `eligible`: true | false

| sensitivity_classification | actor_category | eligible | REQ |
|---|---|---|---|
| Public | User | true | REQ-ACT-005 |
| Public | Department Lead | true | REQ-ACT-005 |
| Public | Administrator | false | REQ-ACT-010 |
| Public | AI Teammate | false | REQ-ACT-001 |
| Internal | User | true | REQ-ACT-005 |
| Internal | Department Lead | true | REQ-ACT-005 |
| Internal | Administrator | false | REQ-ACT-010 |
| Internal | AI Teammate | false | REQ-ACT-001 |
| Confidential | User | false | REQ-ACT-005 |
| Confidential | Department Lead | true | REQ-PERS-008 |
| Confidential | Administrator | false | REQ-ACT-010 |
| Confidential | AI Teammate | false | REQ-ACT-001 |
| Restricted | User | false | REQ-ACT-005 |
| Restricted | Department Lead | true | REQ-PERS-009 |
| Restricted | Administrator | false | REQ-ACT-010 |
| Restricted | AI Teammate | false | REQ-ACT-001 |

> **Additional constraint for Department Lead rows:** The Department Lead must hold the DL
> designation for the Artifact's Department specifically. A DL for a different Department is not
> eligible. Enforced at application layer.
>
> **Restricted additional constraint:** The Owner must also hold the Department Lead designation
> for the Artifact's Department. A regular User cannot own a Restricted Artifact under any
> circumstance (REQ-REV-028).

---

## DT-02: Reviewer Eligibility

**Purpose:** Determines whether an actor may be assigned as a Reviewer for a specific Artifact at the time of review setup (OP-09). Applied before T-02 fires.

**Referenced by:** OP-09 (Assign Reviewers), FSM T-02 guard.

**Inputs:**
- `actor_category`: User | Department Lead | Administrator | AI Teammate
- `sensitivity_classification`: Public | Internal | Confidential | Restricted
- `actor_in_allowed_users`: true | false (only relevant for Restricted Artifacts; always false for others)

**Output:** `eligible`: true | false

| actor_category | sensitivity_classification | actor_in_allowed_users | eligible | REQ |
|---|---|---|---|---|
| User | Public | — | true | REQ-PERS-006 |
| User | Internal | — | true | REQ-PERS-006 |
| User | Confidential | — | true | REQ-PERS-006 |
| User | Restricted | false | false | REQ-PERS-004a |
| User | Restricted | true | true | REQ-PERS-004a |
| Department Lead | Public | — | true | REQ-PERS-006 |
| Department Lead | Internal | — | true | REQ-PERS-006 |
| Department Lead | Confidential | — | true | REQ-PERS-006 |
| Department Lead | Restricted | false | false | REQ-PERS-004a |
| Department Lead | Restricted | true | true | REQ-PERS-004a |
| Administrator | — | — | false | REQ-ACT-011 |
| AI Teammate | — | — | false | REQ-PERS-006 |

> **Cross-departmental reviewers:** Users and Department Leads from other Departments are
> permitted as Reviewers for Public, Internal, and Confidential Artifacts. For Restricted
> Artifacts, they must also be in the allowed_users list.
>
> **Owner cannot be Reviewer:** Even if the Owner would pass DT-02 eligibility, the Owner
> **must not** appear in the reviewer list. Enforced by OP-09 and INV-C6.

---

## DT-08: Sensitivity Classification — Consumer Access

**Purpose:** Determines whether a given actor may access an Approved Artifact as a Consumer. Included here as context — the resolved sensitivity_classification at creation time determines the long-term access boundary of the Artifact. The creation component is responsible for setting this correctly; the read/query component enforces it at access time.

**Referenced by:** OP-01/OP-02 (sensitivity cascade documentation context).

**Inputs:**
- `sensitivity_classification`: Public | Internal | Confidential | Restricted
- `actor_in_originating_dept`: true | false
- `actor_in_ancestor_dept`: true | false (any direct ancestor up to Tenant level)
- `actor_in_allowed_users`: true | false (Restricted only)

| sensitivity_classification | actor_in_originating_dept | actor_in_ancestor_dept | actor_in_allowed_users | access_granted | REQ |
|---|---|---|---|---|---|
| Public | — | — | — | true | REQ-PERS-012 |
| Internal | true | — | — | true | REQ-ART-019 |
| Internal | false | true | — | true | REQ-ART-019 |
| Internal | false | false | — | false | REQ-ART-019 |
| Confidential | true | — | — | true | REQ-PERS-014 |
| Confidential | false | true | — | true | REQ-PERS-014 |
| Confidential | false | false | — | false | REQ-PERS-014 |
| Restricted | — | — | true | true | REQ-PERS-015 |
| Restricted | — | — | false | false | REQ-PERS-015 |

> **Confidential note:** Sub-departments of the originating Department do NOT have access.
> Access is strictly the originating Department and its direct ancestors up to Tenant level.
>
> **Restricted note:** Access requires explicit scope grant authorized by a Department Lead,
> regardless of department membership.

---

## DT-POL: AI Polish Cycle Next-Action Routing

**Purpose:** Determines the next action routing after the Owner has decided all AI Review Sheet Comments in a cycle. Governs whether APC-04 or APC-05 fires.

**Referenced by:** OP-05 (AI Polish Cycle progression), FSM APC-04, APC-05.

**Inputs:**
- `all_comments_decided`: true | false (all `ai_review_sheet_comment.decision IS NOT NULL` for this cycle)
- `owner_action`: proceed_to_human_review | request_another_cycle

**Output:** Next FSM transition.

| all_comments_decided | owner_action | FSM Transition | Result | REQ |
|---|---|---|---|---|
| false | — | — | Wait (Owner must decide remaining comments) | REQ-POL-003 |
| true | proceed_to_human_review | APC-04 | Cycle → Completed; proceed to Review Setup | REQ-POL-005 |
| true | request_another_cycle | APC-05 | Cycle → Completed; new cycle initiated (APC-01) | REQ-POL-005 |

> **Minimum cycle requirement:** T-02 (submit for review) requires at least one `ai_polish_cycle`
> record with `status = 'Completed'` for the Artifact. The system must enforce this at the
> OP-11 guard level (INV-C8).

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
