# Alongside AI Teammate Execution Requirements

**Document ID:** ALS-RP1-00020-REQ  
**Version:** 1.0.0  
**Status:** Draft  
**Date:** 2026-04-23  
**Audience:** Engineering, Architecture, Product Leadership  

**Purpose:** This document specifies the requirements for AI Teammate execution within Release Package steps, including failure detection, retry policies, timeout configuration, recovery procedures, and observability.

**Related Documents:**
- ALS-RP1-00001-TERM — Alongside Terminology
- ALS-RP1-00003-FEAT — Alongside Feature Description
- ALS-RP1-00004-SWAD — Alongside Service Architecture
- ALS-RP1-00015-REQ — Alongside Artifact Requirements
- ALS-RP1-00016-REQ — Alongside Product Actor Requirements
- CLAUDE.md — AI Teammate Experience Level Definitions

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Execution Failure Classification](#2-execution-failure-classification)
3. [Retry Policy by AI Teammate Experience Level](#3-retry-policy-by-ai-teammate-experience-level)
4. [Timeout Thresholds](#4-timeout-thresholds)
5. [Terminal Failure States and Recovery](#5-terminal-failure-states-and-recovery)
6. [Execution Tracing and Observability](#6-execution-tracing-and-observability)
7. [Cost Tracking and Calculation](#7-cost-tracking-and-calculation)
8. [Rollback and Compensating Transactions](#8-rollback-and-compensating-transactions)

---

## 1. Purpose & Scope

This document specifies the requirements for execution of AI Teammate steps within Release Package Process Blueprints. It covers:
- Failure classification (transient vs. permanent)
- Retry strategies by AI Teammate experience level (Junior, Intermediate, Senior, Custom)
- Timeout thresholds and circuit breaker behavior
- Recovery procedures and artifact state management
- Execution tracing and cost tracking

The Artifact lifecycle, state machine, and approval process are governed by **ALS-RP1-00015-REQ**. Workflow design and Release Package orchestration are specified in **ALS-RP1-00003-FEAT** and **ALS-RP1-00004-SWAD**.

### Requirement Terminology

| Term | Meaning |
|---|---|
| **shall** | Mandatory requirement. Non-compliance constitutes a defect. |
| **should** | Recommended requirement. Deviation requires documented justification. |
| **could** | Optional capability. Desirable but not required for MVP. |

---

## 2. Execution Failure Classification

- **REQ-EXEC-001:** AI Teammate step execution failures **shall** be classified into two categories: **transient failures** (retriable with backoff) and **permanent failures** (terminal, non-retriable).

- **REQ-EXEC-002:** The following failure types **shall** be classified as **transient** and trigger an automatic retry with exponential backoff:
  - LLM API rate limiting (HTTP 429 Too Many Requests)
  - LLM API temporary unavailability (HTTP 503 Service Unavailable, timeout, connection reset)
  - MCP server temporary unavailability (connection timeout, transient error, temporary 5xx response)
  - Token limit exceeded on primary LLM (triggers Abacus AI fallback, then retry from fallback)
  - Network timeout during API calls (< 30 second cumulative timeout per attempt)
  - Temporary service degradation (detect via circuit breaker; after recovery, retry queued requests)

- **REQ-EXEC-003:** The following failure types **shall** be classified as **permanent** and **shall not** be retried:
  - Authentication failure (invalid API keys, expired credentials, unauthorized scope)
  - Invalid input to LLM (malformed prompt, incompatible artifact template, token validation error)
  - MCP server not found (404 Not Found, persistent DNS failure)
  - Artifact parent dependency missing or unresolvable (REQ-ART-028 through REQ-ART-030)
  - Execution timeout exceeded (step takes longer than configured timeout threshold)
  - Unsupported artifact format or encoding
  - Business logic validation error (e.g., required input field is null, conflicting parameters)

- **REQ-EXEC-004:** When the primary LLM (Anthropic Claude API) experiences persistent failure after all configured retries are exhausted, the system **shall** automatically switch to the fallback LLM (Abacus AI) without explicit user intervention. The fallback attempt **shall** use the same inputs and receive the same retry budget as the initial attempt. If both primary and fallback fail, the execution **shall** terminate as a permanent failure.

- **REQ-EXEC-005:** All failure detection and classification **shall** be performed by the Workflow Orchestration service and logged with full context (error code, error message, HTTP status, service name) to the Audit & Compliance service (see REQ-EXEC-030).

---

## 3. Retry Policy by AI Teammate Experience Level

- **REQ-EXEC-006:** AI Teammate experience levels (Junior, Intermediate, Senior, Custom) **shall** each have a defined retry budget and backoff strategy applied to all Release Package step executions.

- **REQ-EXEC-007:** The retry policy **shall** be configured as follows:

| Experience Level | Max Retries | Backoff Strategy | Max Total Duration |
|---|---|---|---|
| **Junior** | 2 | 2s, 4s (linear) | ~6 seconds |
| **Intermediate** | 3 | 2s, 4s, 8s (exponential) | ~14 seconds |
| **Senior** | 5 | 2s, 4s, 8s, 16s, 32s (exponential) | ~62 seconds |
| **Custom** | Configurable (1–10) | Configurable | Configurable |

- **REQ-EXEC-008:** The **backoff strategy** **shall** apply the following algorithm:
  - **Initial attempt:** immediate, no backoff
  - **Retry 1:** wait `backoff[0]` seconds, then attempt
  - **Retry 2:** wait `backoff[1]` seconds, then attempt
  - ..., continuing for all configured retries
  - **Jitter:** Add random ±10% jitter to each backoff duration to prevent thundering herd (e.g., if backoff is 4s, actual wait is 3.6–4.4s)

- **REQ-EXEC-009:** The **total execution duration** (initial attempt + all retries, including all backoff waits) **shall not** exceed the per-step timeout threshold (REQ-EXEC-017). If a backoff-and-retry sequence would exceed the timeout, the retry **shall not** be attempted and the execution **shall** terminate as a timeout failure.

- **REQ-EXEC-010:** For **Custom** experience level AI Teammates, the Department Lead who creates the custom teammate **shall** configure: `max_retries` (1–10 inclusive), `backoff_strategy` (`linear`, `exponential`, or `fixed`), `backoff_values` (array of durations in seconds), and `total_timeout_seconds` (absolute maximum duration for the step). These values **shall** be stored on the `ai_teammate_config` record and applied to all executions of that teammate.

- **REQ-EXEC-011:** Retries **shall** be automatic and transparent to the user. The Release Package initiator (Department Lead) **shall not** manually trigger retries; the system **shall** manage all retry logic internally. However, if all retries are exhausted and the execution fails terminally, the user **may** manually retry the step (see REQ-EXEC-025).

---

## 4. Timeout Thresholds

- **REQ-EXEC-012:** Every step execution **shall** have two timeout boundaries: (a) **per-step timeout** (maximum duration for a single step, including all retries), and (b) **Release Package overall timeout** (optional, for the entire Release Package execution).

- **REQ-EXEC-013:** The **per-step timeout** **shall** be configured as follows by default:

| Experience Level | Timeout | Rationale |
|---|---|---|
| **Junior** | 30 seconds | 2 retries × ~5s avg LLM latency + 10s overhead |
| **Intermediate** | 60 seconds | 3 retries × ~5s avg latency + 15s overhead |
| **Senior** | 120 seconds | 5 retries × ~5s avg latency + 20s overhead |
| **Custom** | Configurable | Department Lead specifies in teammate config |

- **REQ-EXEC-014:** If a step execution does **not** complete within its per-step timeout, the execution **shall** be immediately terminated and classified as a **timeout failure** (permanent, non-retriable). The timeout applies to the **total duration** of all attempts (initial + retries + backoff waits), not to individual API calls.

- **REQ-EXEC-015:** For **MCP server calls**, a separate timeout **shall** be enforced: 10 seconds per MCP call. If an MCP server does not respond within 10 seconds, it **shall** be classified as a transient failure and trigger a retry. If all retries are exhausted, the execution fails terminally.

- **REQ-EXEC-016:** A **circuit breaker** **shall** be implemented for the primary LLM (Anthropic API) with the following states:
  - **Closed (normal):** Primary LLM is available; all requests use primary LLM
  - **Open (degraded):** Primary LLM is unavailable; all requests immediately fall back to Abacus AI without attempting primary LLM
  - **Half-open (recovery):** Periodically attempt primary LLM to detect recovery
  - **Transition trigger:** If 5 consecutive transient failures occur within a 5-minute window on the primary LLM, open the circuit
  - **Recovery trigger:** After the circuit is open for 5 minutes, transition to half-open; if the next attempt succeeds, close the circuit
  - **Fallback during open state:** All requests immediately use Abacus AI; retries are attempted via Abacus AI with the configured retry budget

- **REQ-EXEC-017:** A Release Package **could** have an optional **overall timeout** configured by the Department Lead, specifying the maximum duration for the entire Release Package execution from start to complete. If not configured, there is no overall timeout and Release Packages may run indefinitely (subject to per-step timeouts). If configured and exceeded, all running steps **shall** be terminated and the Release Package **shall** be marked as **timed out** (failed).

---

## 5. Terminal Failure States and Recovery

- **REQ-EXEC-018:** When a step execution fails permanently (all retries exhausted, timeout exceeded, or permanent failure classification), the system **shall** record the failure and determine the artifact state transition based on the execution phase:

| Execution Phase | Artifact State After Failure | Release Package State |
|---|---|---|
| Before artifact creation | No artifact created; step marked as failed | Release Package execution **paused** |
| After artifact creation (content generation) | Artifact transitions to **Failed** state (new state or metadata flag) | Release Package execution **paused** |
| After artifact modification (revision/polish) | Existing artifact reverts to pre-modification state; step marked as failed | Release Package execution **paused** |

- **REQ-EXEC-019:** An Artifact in **Failed** state **shall** have the following properties and behavior:

  - **REQ-EXEC-019a:** The Artifact **shall** be immutable — no further modifications **shall** be permitted to the artifact content.

  - **REQ-EXEC-019b:** The Artifact **shall not** be eligible for human review or approval while in **Failed** state.

  - **REQ-EXEC-019c:** The system **shall** display a clear failure indicator to the Artifact Owner, showing the reason for failure.

  - **REQ-EXEC-019d:** The system **shall** retain the failure reason and complete execution trace for debugging purposes, accessible to the Owner and Department Leads.

  - **REQ-EXEC-019e:** A Department Lead **shall** be permitted to either: (a) manually edit the artifact content to fix the failure (triggering transition to **Draft** state per REQ-EXEC-022), or (b) restart the failed step execution.

- **REQ-EXEC-020:** When a Release Package step fails and the execution is **paused**, the following shall occur:

  - **REQ-EXEC-020a:** All **sequential steps** (steps that depend on the failed step) **shall** remain unscheduled pending resolution.

  - **REQ-EXEC-020b:** All **parallel steps** (steps that are independent of the failed step) **shall** continue executing.

  - **REQ-EXEC-020c:** The Release Package **shall** transition to **Execution Paused** state.

  - **REQ-EXEC-020d:** The system **shall** send a notification to the Release Package initiator (Department Lead) with failure details and available recovery options.

- **REQ-EXEC-021:** The Department Lead who initiated the Release Package **shall** have the following recovery options when a step fails:

  - **REQ-EXEC-021a (Retry):** The Department Lead **may** retry the failed step immediately. The step **shall** be re-executed with the same inputs, and the full retry budget **shall** be reset (prior retry attempts **shall not** count against the new budget).

  - **REQ-EXEC-021b (Manual resolution):** The Department Lead **may** manually edit the Artifact content to fix the failure, mark the step as manually resolved, and trigger Release Package execution to resume from the next step.

  - **REQ-EXEC-021c (Abort):** The Department Lead **may** abort the entire Release Package. All Artifacts created to date **shall** remain in their current state, and no further steps **shall** execute.

- **REQ-EXEC-022:** When a Department Lead manually edits an Artifact in **Failed** state to recover from a step failure, the following shall occur:

  - **REQ-EXEC-022a:** The Artifact **shall** transition from **Failed** to **Draft** state.

  - **REQ-EXEC-022b:** The step that produced the Artifact **shall** be marked as **Manually Resolved**.

  - **REQ-EXEC-022c:** The Release Package execution **shall** resume from the next step (or complete if no further steps remain).

  - **REQ-EXEC-022d:** The audit log **shall** record the manual intervention, capturing the Department Lead's identity and a justification note provided by the Department Lead.

---

## 6. Execution Tracing and Observability

- **REQ-EXEC-023:** Every AI Teammate step execution **shall** produce a detailed execution trace capturing:
  - **Execution Metadata:** Execution ID (UUID), Release Package ID, step ID, AI Teammate ID, Release Package initiator (Department Lead)
  - **Timeline:** Start timestamp, end timestamp, total duration
  - **Result:** Success, Transient Failure (retry count), Permanent Failure (reason code)
  - **LLM Selection:** Which LLM was used (Anthropic or Abacus AI fallback)
  - **Token Usage:** Input tokens, output tokens, completion tokens
  - **Cost:** Amount calculated from token usage and pricing (see REQ-EXEC-032)
  - **Retry History:** For each retry attempt: attempt number, failure reason, backoff duration applied, timestamp
  - **Error Details:** Exception message, HTTP status code, service name, error codes, stack trace (if applicable)

- **REQ-EXEC-024:** Execution traces **shall** be immutably stored in the PostgreSQL audit schema and accessible via the **Artifact Execution History API** (endpoint: `GET /v1/release-packages/{release_package_id}/execution-trace`):
  - Release Package Owner can retrieve the full execution trace for all steps in their Release Package
  - Department Leads can retrieve execution history for Release Packages in their department
  - Traces **shall** be archived for 7 years (matching audit retention requirements, REQ-AUD-005)
  - API response **shall** be paginable and filterable by step ID, execution result, timestamp range

- **REQ-EXEC-025:** Execution traces **shall** be integrated into the Release Package status UI and provided to Department Leads for debugging failed steps. Each trace entry **shall** display:
  - Step name and sequence number
  - Execution status (Success, Failed, In Progress, Paused)
  - Duration and timestamp
  - Number of retries (if any)
  - LLM used and token counts
  - Error reason (if failed)
  - "View Details" link to full trace JSON

---

## 7. Cost Tracking and Calculation

### Overview

Costs in Alongside are incurred at the execution level: each AI Teammate step execution incurs charges based on LLM token usage. The product cost structure is based on **user and AI Teammate monthly subscriptions**, with execution costs contributing to monthly usage metering. **There is no Release Package-level cost aggregation or finalization**. All costs are tracked at the step execution level and immediately recorded to the Billing & Usage service. Release Packages are administrative containers for orchestration; they do not create aggregated cost entities.

### Requirements

- **REQ-EXEC-026:** AI Teammate step execution **shall** incur costs based on LLM token usage. All costs **shall** be tracked and recorded at the individual step execution level. Execution costs contribute to the monthly usage metering for the associated user and AI Teammate but are **not aggregated or rolled up into Release Package-level cost structures**.

- **REQ-EXEC-027:** Cost **shall** be calculated per step execution as follows:
  - **Per execution attempt:** Each attempt (initial and retries) incurs separate cost
  - **Primary LLM:** Cost based on Anthropic Claude token pricing (cost per 1M input tokens + cost per 1M output tokens)
  - **Fallback LLM:** Cost based on Abacus AI token pricing
  - **Multiplicity:** If a step is retried N times before success, all N+1 attempts (initial + N retries) are charged separately
  - **Example:** If a step is executed initially (fails) → retry 1 (fails) → retry 2 (succeeds), the execution incurs cost for all 3 attempts. These costs are recorded separately as three distinct execution charges and contribute to monthly user/AI Teammate usage metering. They are **not** aggregated into a Release Package cost entity.

- **REQ-EXEC-028:** Cost **shall** be recorded to the Billing & Usage service immediately upon completion of each step execution attempt, regardless of overall Release Package state. Each execution attempt generates a discrete billing record with finalized token counts, pricing, and charges. There is **no Release Package-level cost finalization point**. Individual execution costs are finalized and recorded as each execution completes; Release Package completion does not trigger any cost finalization or aggregation.

- **REQ-EXEC-029:** Cost tracking **shall** be integrated with the Billing & Usage service (**ALS-RP1-00008-SRVS** — Billing & Usage Requirements). Each execution trace **shall** include a `usage_record_id` linking to the Billing service record that captures token counts, pricing, and charges for that specific execution attempt. Billing records are created per execution, not per Release Package.

- **REQ-EXEC-030:** Execution cost visibility **shall** be provided to:
  - Release Package Initiator (Department Lead) — visibility into cost breakdown by step execution for the Release Packages they initiated (for transparency and impact understanding)
  - Tenant Administrator — visibility into execution costs aggregated by user, AI Teammate, and time period for billing and budget tracking
  - AI Teammate Owner/Manager — visibility into execution costs attributed to AI Teammates they manage (for performance and cost efficiency analysis)

---

## 8. Rollback and Compensating Transactions

- **REQ-EXEC-031:** If a Release Package execution fails after one or more artifacts have been created, the Department Lead who initiated the Release Package **may** choose to **rollback the entire Release Package** to undo all artifacts created thus far:
  - All artifacts created as part of the Release Package execution **shall** be transitioned to **Archived** state
  - The system **shall** mark them as "rollback candidates" in metadata (for audit trail clarity)
  - All step executions **shall** be marked as rolled back in the execution trace
  - The Release Package **shall** transition to **Rolled Back** state
  - All execution costs already incurred **shall** be retained in the billing records (costs are **not** refunded; they reflect work already performed by the LLM). Individual execution charges remain finalized and recorded in the Billing & Usage service.
  - A comment or note **shall** be recorded by the Department Lead explaining the reason for rollback

- **REQ-EXEC-032:** When a Release Package is rolled back, the Department Lead **may** optionally **re-execute** the Release Package from the beginning. A new Release Package instance **shall** be created with the same Blueprint but a new Release Package ID, and execution begins from step 1. The new execution incurs separate charges for each new step execution attempt; prior execution costs are not refunded. There is no cost relationship between the rolled-back Release Package and the new one; each execution is billed independently.

- **REQ-EXEC-033:** Alternatively, the Release Package may proceed with **selective step retry** without full rollback:
  - The Department Lead selects a previously-failed step to retry
  - The failed step is re-executed; all prior steps remain in their current state
  - Downstream steps are not automatically re-executed; the Department Lead may manually retry them if desired
  - This allows recovery from a specific failure without re-executing successful steps

---

## Approvals

| Name | Role | Approval Date |
|:---|:---|:---:|
| Michel Launier | Co-Founder Alongside | |
| Samah Mansour | Co-Founder Alongside | |
