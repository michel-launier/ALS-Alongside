# ALS — Alongside

The Alongside application product: LogikEdge's collaboration platform for
department-structured organizations (see the PCD in `RP2/design/`). Tenant
zero — the first product designed with the Alongside platform itself.

A git repository of its own since 2026-11-26 (COORD-ML-389), apart from the
Alongside platform's.

**No engine runs it.** Its RP2 design was written under the gate-driven
coordinator (engine RP2, then RP3), which was removed on 2026-11-26
(COORD-ML-388). What only that coordinator used (the DMAP and its engine pin,
the audit log, the Phase 1 interview answers, the empty Phase 2–6 folders and
the product development plan, which planned the coordinator's own build) was
removed with it, and is in the Alongside repository's history. Resuming the
product would start in the RP4 sidekick, from the documents kept here.

| Folder | Contents |
|---|---|
| `RP1/` | Frozen archive — the hand-authored first-generation design baseline (pre-dates any engine; kept for reference, structure intentionally not modernized) |
| `RP2/design/` | Phase 1's documents: the concept (PCD), the features (FEAT-PRD), the preliminary requirements (REQ-PRD), the infrastructure requirements, technologies and architecture, the terminology, and four infrastructure notes |
| `RP2/infra/` | The release's hand-written infrastructure: a Docker Compose environment and its configuration |
| `website/` | Commercial product site — product collateral, outside release packaging |
