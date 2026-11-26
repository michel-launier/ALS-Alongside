# Artifact Review — Decision Tables

**Document ID:** ALS-RP1-12004-SDD
**Version:** 1.0.0
**Status:** Draft
**Date:** 2026-04-16
**Audience:** Engineering, Architecture

**Related Documents:**
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00017-REQ — Alongside Artifact Review Sheet Requirements
- ALS-RP1-12001-RTM — Artifact Review Requirement Traceability Matrix
- ALS-RP1-12002-SDD — Artifact Review Behavioral Design
- ALS-RP1-12003-SDD — Artifact Review State Machine Specification (TBD)
- ALS-RP1-12005-SDD — Artifact Review Operation Contracts (TBD)
- ALS-RP1-10004-DT — Artifact Workflow Decision Tables (parent workflow)
- ALS-RP1-90011-STD — Activity Specification Standard for Code Generation

> **Layer 4 — Decision Logic**
> This document is Layer 4 of the five-layer specification defined in ALS-RP1-90011-STD. It provides
> complete and exclusive decision tables for every conditional in the Artifact Review component
> (Phase 3 — Review & Comment Disposition; Phase 4 — Evaluate Votes & Decide) that involves
> more than two input variables or whose logic is non-trivial. Each table is:
> - **Complete:** every valid input combination has exactly one matching row.
> - **Exclusive:** no two rows match the same input combination.
> - `—` in an input cell means "don't care" (matches any value for that input).
>
> **Scope note:** This document covers DT-01 and DT-02, which replace ALS-RP1-10004-DT DT-03
> and DT-04 for this component. They are corrected to align with the approval score concept
> introduced in REQ-REV-019a. All other conditionals in this component (Comment Disposition path,
> DL Override Eligibility, Impasse Detection, Outcome Routing) are covered by existing tables in
> ALS-RP1-10004-DT — see §3.

---

## Table of Contents

1. [DT-01: Vote Outcome — Unanimous Policy](#dt-01-vote-outcome--unanimous-policy)
2. [DT-02: Vote Outcome — Majority Policy](#dt-02-vote-outcome--majority-policy)
3. [Cross-References to Parent Decision Tables](#3-cross-references-to-parent-decision-tables)

---

## DT-01: Vote Outcome — Unanimous Policy

**Purpose:** Determines the review cycle outcome when `approval_policy = Unanimous`, evaluated
after the AND-gate clears (all Review Sheets submitted and all Comments disposed).

**Referenced by:** Phase 4 [A3] — "Compute Approval Score and Evaluate Against Threshold"
(ALS-RP1-12002-SDD). To be referenced by Operation Contracts (ALS-RP1-12005-SDD, TBD) and
State Machine guard conditions (ALS-RP1-12003-SDD, TBD).

**Replaces:** ALS-RP1-10004-DT DT-03 (Approval Threshold — Unanimous Policy). That table
had a `[REVIEW-TODO]` about mixed Approved + Re-Review cases, which is now resolved by
REQ-REV-019a: the approval score (approved_count + re_review_count) must equal N for the
threshold to be met regardless of the individual split.

**Inputs (counts are over active Reviewers only — `is_active = true`):**
- `all_sheets_submitted`: true | false
- `approval_score`: integer [0..N] — derived as `approved_count + re_review_count`
- `re_review_count`: integer [0..N] — number of Reviewers who submitted `Request Re-Review`
- `rejected_count`: integer [0..N] — number of Reviewers who submitted `Rejected`
- `N`: total number of active Reviewers

**Output:** `vote_outcome`: Deferred | Approved | Re-Review | Rejected | Impasse

> **Invariant when `all_sheets_submitted = true`:** `approval_score + rejected_count = N`
> (the three vote types are exhaustive and mutually exclusive).
>
> **Derived from invariant:** `approval_score = N` implies `rejected_count = 0`, and
> `rejected_count = N` implies `approval_score = 0`. These two conditions are mutually exclusive.

| all_sheets_submitted | approval_score = N | re_review_count ≥ 1 | rejected_count = N | vote_outcome | REQ |
|---|---|---|---|---|---|
| false | — | — | — | Deferred — evaluation not yet possible | — |
| true | true | false | false | **Approved** | REQ-REV-012 · REQ-REV-019a |
| true | true | true | false | **Re-Review** | REQ-REV-014 · REQ-REV-019a |
| true | false | — | true | **Rejected** | REQ-REV-015 |
| true | false | — | false | **Impasse** | REQ-REV-016 |

> **Row notes:**
> - **Approved** (row 2): all Reviewers submitted `Approved` (approval_score = N with no
>   Re-Review requests). Unanimous threshold met; no revision of vote direction required.
> - **Re-Review** (row 3): all Reviewers submitted `Approved` or `Request Re-Review`
>   (approval_score = N) with at least one `Request Re-Review`. Unanimous threshold met;
>   Re-Review is the outcome because at least one Reviewer requires a revision cycle.
> - **Rejected** (row 4): all Reviewers submitted `Rejected` (rejected_count = N, which
>   implies approval_score = 0 by invariant). The `—` in `re_review_count ≥ 1` is always
>   false in this case and is a don't-care.
> - **Impasse** (row 5): approval_score < N (threshold not met) and rejected_count < N
>   (rejection condition not met). A mixed vote split that satisfies no outcome. Owner must
>   attempt resolution; unresolved cases escalate to Department Lead override.
> - The fourth column (`rejected_count = N`) is always `false` when `approval_score = N`
>   (by invariant), so rows 2 and 3 carry `false` there rather than `—` to make exclusivity
>   explicit.

---

## DT-02: Vote Outcome — Majority Policy

**Purpose:** Determines the review cycle outcome when `approval_policy = Majority`, evaluated
after the AND-gate clears (all Review Sheets submitted and all Comments disposed).

**Referenced by:** Phase 4 [A3] — "Compute Approval Score and Evaluate Against Threshold"
(ALS-RP1-12002-SDD). To be referenced by Operation Contracts (ALS-RP1-12005-SDD, TBD) and
State Machine guard conditions (ALS-RP1-12003-SDD, TBD).

**Replaces:** ALS-RP1-10004-DT DT-04 (Approval Threshold — Majority Policy). That table
incorrectly tested `re_review_count > N/2` as an independent threshold. Under REQ-REV-019a,
Re-Review is not a separate threshold — it is the residual outcome when the approval score
meets the majority threshold and at least one Re-Review vote is present.

**Definition of majority:** strictly greater than 50% of active Reviewers (`count > N / 2`).

**Inputs (counts are over active Reviewers only — `is_active = true`):**
- `all_sheets_submitted`: true | false
- `approval_score > N/2`: true | false — where `approval_score = approved_count + re_review_count`
- `re_review_count ≥ 1`: true | false — at least one Reviewer submitted `Request Re-Review`
- `rejected_count > N/2`: true | false — strictly more than half submitted `Rejected`

**Output:** `vote_outcome`: Deferred | Approved | Re-Review | Rejected | Impasse

> **Invariant when `all_sheets_submitted = true`:** `approval_score + rejected_count = N`.
>
> **Exclusivity guarantee:** `approval_score > N/2` and `rejected_count > N/2` cannot both
> be true simultaneously, since their sum would exceed N. The rows below are therefore
> mutually exclusive by construction.

| all_sheets_submitted | approval_score > N/2 | re_review_count ≥ 1 | rejected_count > N/2 | vote_outcome | REQ |
|---|---|---|---|---|---|
| false | — | — | — | Deferred — evaluation not yet possible | — |
| true | true | false | — | **Approved** | REQ-REV-012 · REQ-REV-019a |
| true | true | true | — | **Re-Review** | REQ-REV-014 · REQ-REV-019a |
| true | false | — | true | **Rejected** | REQ-REV-015 |
| true | false | — | false | **Impasse** | REQ-REV-016 |

> **Row notes:**
> - **Approved** (row 2): approval score exceeds 50% and consists entirely of `Approved`
>   votes (re_review_count = 0). Majority threshold met; no revision requested.
> - **Re-Review** (row 3): approval score exceeds 50% and includes at least one
>   `Request Re-Review`. Majority threshold met; Re-Review is the residual outcome within
>   the threshold-met branch because at least one Reviewer requires a revision cycle.
>   Note: approved_count alone may or may not exceed N/2; what matters is that
>   approved_count + re_review_count > N/2 and re_review_count ≥ 1.
> - **Rejected** (row 4): more than half of Reviewers submitted `Rejected`. The `—` in
>   `re_review_count ≥ 1` is a don't-care because `approval_score ≤ N/2` means the
>   approval score did not meet the threshold regardless.
> - **Impasse** (row 5): approval score does not meet the majority threshold and rejected
>   count does not meet the majority threshold either. No outcome condition is satisfied.

---

## 3. Cross-References to Parent Decision Tables

The following conditionals within the Artifact Review component are covered by existing
tables in ALS-RP1-10004-DT. They are not duplicated here.

| Table | Location | Covers | Notes |
|---|---|---|---|
| DT-05: Impasse Detection | ALS-RP1-10004-DT §DT-05 | Whether the AND-gate has cleared and a threshold has been met; routes to outcome evaluation or continues waiting | Compatible with DT-01/DT-02 above; the `threshold_met` output feeds into outcome routing |
| DT-06: Review Outcome Routing | ALS-RP1-10004-DT §DT-06 | Given `vote_outcome` (Approved / Re-Review / Rejected / DL Override), routes to the correct artifact action and FSM transition | `Re-Review` in DT-06's input is the residual outcome produced by DT-01/DT-02 rows 3, not an independent threshold result |
| DT-07: Comment Disposition — Discussion Required | ALS-RP1-10004-DT §DT-07 | Whether the Owner must open a Comment Discussion before recording `Modified` or `Refused` | Covers the "Accept Comment as-is?" branch in [A2] |
| DT-09: DL Override Eligibility | ALS-RP1-10004-DT §DT-09 | Whether an actor may invoke a Department Lead override for an Artifact in `In Review` state | Covers the DL Override path in [A3] |

> **Alignment note for DT-06:** The `Re-Review` row in DT-06 (ALS-RP1-10004-DT) references
> `artifact T-06: initiate_re_review`. This transition identifier will be confirmed and aligned
> when ALS-RP1-12003-SDD (State Machine) is authored.

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| | | |
| | | |
