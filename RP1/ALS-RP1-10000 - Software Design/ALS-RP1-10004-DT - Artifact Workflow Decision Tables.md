# Artifact Workflow Decision Tables

**Document ID:** ALS-RP1-10004-SDD
**Version:** 1.0.1
**Status:** Draft
**Date:** 2026-04-10
**Audience:** Engineering, Architecture

**Related Documents:**
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements
- ALS-RP1-00019-REQ — Alongside Artifact Access Control Requirements
- ALS-RP1-00005-DATA — Alongside Data Model
- ALS-RP1-10003-SDD — Artifact State Machine Specification
- ALS-RP1-90011-STD — Activity Specification Standard for Code Generation

> **Layer 4 — Decision Logic**
> This document is Layer 4 of the five-layer specification defined in ALS-RP1-90011-STD. It provides
> complete and exclusive decision tables for every conditional in the Artifact workflow that involves
> more than two input variables or whose logic is non-trivial. Each table is:
> - **Complete:** every valid input combination has exactly one matching row.
> - **Exclusive:** no two rows match the same input combination.
> - `—` in an input cell means "don't care" (matches any value for that input).

---

## Table of Contents

1. [DT-01: Owner Eligibility](#dt-01-owner-eligibility)
2. [DT-02: Reviewer Eligibility](#dt-02-reviewer-eligibility)
3. [DT-03: Approval Threshold — Unanimous Policy](#dt-03-approval-threshold--unanimous-policy)
4. [DT-04: Approval Threshold — Majority Policy](#dt-04-approval-threshold--majority-policy)
5. [DT-05: Impasse Detection](#dt-05-impasse-detection)
6. [DT-06: Review Outcome Routing](#dt-06-review-outcome-routing)
7. [DT-07: Comment Disposition — Discussion Required](#dt-07-comment-disposition--discussion-required)
8. [DT-08: Sensitivity Classification — Consumer Access](#dt-08-sensitivity-classification--consumer-access)
9. [DT-09: DL Override Eligibility](#dt-09-dl-override-eligibility)

---

## DT-01: Owner Eligibility

**Purpose:** Determines whether a given actor is eligible to be assigned as Owner for an Artifact, based on the Artifact's sensitivity classification and the actor's category.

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

---

## DT-02: Reviewer Eligibility

**Purpose:** Determines whether an actor may be assigned as a Reviewer for a specific Artifact.

**Inputs:**
- `actor_category`: User | Department Lead | Administrator | AI Teammate
- `sensitivity_classification`: Public | Internal | Confidential | Restricted
- `actor_in_allowed_users`: true | false (only relevant for Restricted)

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

---

## DT-03: Approval Threshold — Unanimous Policy

**Purpose:** Determines the vote threshold outcome when `approval_policy = 'Unanimous'`.

**Inputs (counts are over active Reviewers only — `is_active = true`):**
- `N`: total number of active Reviewers
- `approved_count`: number of Reviewers who submitted `Approved`
- `re_review_count`: number of Reviewers who submitted `Request Re-Review`
- `rejected_count`: number of Reviewers who submitted `Rejected`
- `all_sheets_submitted`: true | false (all active Reviewers have submitted)

> Invariant: `approved_count + re_review_count + rejected_count = N` when `all_sheets_submitted = true`.

| all_sheets_submitted | approved_count | re_review_count | rejected_count | Threshold Met | REQ |
|---|---|---|---|---|---|
| false | — | — | — | None (evaluation deferred) | — |
| true | = N | 0 | 0 | **Approved** | REQ-REV-012 |
| true | 0 | = N | 0 | **Re-Review** | REQ-REV-014 |
| true | 0 | 0 | = N | **Rejected** | REQ-REV-015 |
| true | > 0, < N | ≥ 1 | 0 | **Re-Review** | REQ-REV-014 |
| true | > 0, < N | 0 | ≥ 1 | **Impasse** | REQ-REV-016 |
| true | > 0, < N | ≥ 1 | ≥ 1 | **Impasse** | REQ-REV-016 |
| true | 0 | ≥ 1 | ≥ 1 | **Impasse** | REQ-REV-016 |

> **Re-Review row note (row 5):** Applies when all non-rejected Reviewers voted Approved or
> Re-Review and at least one voted Re-Review. Unanimous policy requires all Reviewers to agree;
> since there is no unanimous agreement, and at least one wants Re-Review, Re-Review threshold
> is met only if no Rejected votes exist.
>
> **[REVIEW-TODO]** Confirm exact Unanimous policy threshold rules with product for mixed
> Approved + Re-Review cases versus mixed Approved + Rejected cases.

---

## DT-04: Approval Threshold — Majority Policy

**Purpose:** Determines the vote threshold outcome when `approval_policy = 'Majority'`.

**Definition of majority:** strictly greater than 50% of active Reviewers (`count > N / 2`).

| all_sheets_submitted | approved_count > N/2 | re_review_count > N/2 | rejected_count > N/2 | Threshold Met | REQ |
|---|---|---|---|---|---|
| false | — | — | — | None (evaluation deferred) | — |
| true | true | false | false | **Approved** | REQ-REV-012 |
| true | false | true | false | **Re-Review** | REQ-REV-014 |
| true | false | false | true | **Rejected** | REQ-REV-015 |
| true | false | false | false | **Impasse** | REQ-REV-016 |

> Only one outcome can have a majority at a time; the cases above are mutually exclusive by
> definition when counts sum to N.

---

## DT-05: Impasse Detection

**Purpose:** Determines whether a review cycle is in impasse, requiring Department Lead intervention.

This table is evaluated after every Review Sheet submission and after each Comment Disposition is recorded.

| all_sheets_submitted | all_comments_disposed | unanimous_threshold_met | majority_threshold_met | Result | REQ |
|---|---|---|---|---|---|
| false | — | — | — | Continue (not yet evaluable) | — |
| true | false | — | — | Continue (wait for comment dispositions) | — |
| true | true | true | — | Threshold met — proceed to outcome routing (DT-06) | REQ-REV-020 |
| true | true | false | true | Threshold met — proceed to outcome routing (DT-06) | REQ-REV-021 |
| true | true | false | false | **Impasse** — escalate to Department Lead | REQ-REV-016 |

> `all_comments_disposed`: true when every `review_sheet_comment` row across all submitted Review
> Sheets for the current review cycle has a non-null `disposition`.

---

## DT-06: Review Outcome Routing

**Purpose:** Given that a threshold has been met (from DT-03 or DT-04), routes the workflow to the correct outcome path.

**Input:** `threshold_met`: Approved | Re-Review | Rejected | DL Override Approve | DL Override Archive

**Additional input for Approved path:** `has_accepted_or_modified_comments`: true | false

| threshold_met | has_accepted_or_modified_comments | Outcome Path | Artifact Action | REQ |
|---|---|---|---|---|
| Approved | false | Approve as-is | artifact T-03: approve_as_is | REQ-REV-012-a |
| Approved | true | Approve with revision | artifact T-04: approve_with_revision | REQ-REV-012-b |
| Re-Review | — | Re-Review | artifact T-06: initiate_re_review | REQ-REV-014 |
| Rejected | — | Auto-archive | artifact T-05: auto_archive_on_rejection | REQ-REV-015 |
| DL Override Approve | — | DL approve | artifact T-07: dl_override_approve | REQ-REV-017 |
| DL Override Archive | — | DL archive | artifact T-08: dl_override_archive | REQ-REV-017 |

---

## DT-07: Comment Disposition — Discussion Required

**Purpose:** Determines whether the Owner must open a Comment Discussion before recording a disposition.

| intended_disposition | discussion_entries_exist | eligible_to_record_disposition | REQ |
|---|---|---|---|
| Accepted | — | true | REQ-PERS-010 |
| Modified | false | false — must initiate discussion first | REQ-PERS-010 |
| Modified | true | true | REQ-PERS-010 |
| Refused | false | false — must initiate discussion first | REQ-PERS-010 |
| Refused | true | true | REQ-PERS-010 |

> `discussion_entries_exist`: true if at least one `comment_discussion_entry` row exists for
> this `comment_id`.

---

## DT-08: Sensitivity Classification — Consumer Access

**Purpose:** Determines whether a given actor may access an Approved Artifact as a Consumer, based on the Artifact's sensitivity classification and the actor's department relationship.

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

## DT-09: DL Override Eligibility

**Purpose:** Determines whether an actor may invoke a Department Lead override on a given Artifact.

**Inputs:**
- `actor_category`: User | Department Lead | Administrator | AI Teammate
- `actor_is_dl_for_artifact_dept`: true | false
- `artifact_state`: In Review | Draft | Approved | Archived
- `review_status`: Open | Impasse | Closed | N/A

| actor_category | actor_is_dl_for_artifact_dept | artifact_state | review_status | override_permitted | REQ |
|---|---|---|---|---|---|
| Department Lead | true | In Review | Open | true | REQ-REV-017 |
| Department Lead | true | In Review | Impasse | true | REQ-REV-017 |
| Department Lead | true | In Review | Closed | false | — |
| Department Lead | false | — | — | false | REQ-ACT-007 |
| Department Lead | true | Draft | — | false | — |
| Department Lead | true | Approved | — | false | — |
| Department Lead | true | Archived | — | false | — |
| User | — | — | — | false | REQ-ACT-004 |
| Administrator | — | — | — | false | REQ-ACT-010 |
| AI Teammate | — | — | — | false | REQ-ACT-001 |

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
