# Alongside Infrastructure Requirements

**Document ID:** ALS-RP1-00008-REQ  
**Version:** 1.0.1  
**Status:** Draft  
**Date:** 2026-04-21  
**Audience:** Engineering, Architecture, DevOps  

**Related Documents:**
- ALS-RP1-00001-TERM — Alongside Terminology
- ALS-RP1-00003-FEAT — Alongside Feature Description
- ALS-RP1-00004-SWAD — Alongside Service Architecture
- ALS-RP1-00005-DATA — Alongside Data Model

---

The following is a set of requirements for the base infrastructure for building the Alongside product.

## Technology Choices

**Developer Monitoring:** Prometheus & Grafana  
**Product Databases:** PostgreSQL & pgvector  
**Developer Deployment:** Docker Compose  
**Production Deployment:** Kubernetes  
**Event Bus:** Kafka  
**Backend Language:** Go  
**Front-end Technology:** JavaScript and/or TypeScript  
**Audit Technology:** OpenSearch  
