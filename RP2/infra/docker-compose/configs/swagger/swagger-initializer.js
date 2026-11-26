window.onload = function() {
  window.ui = SwaggerUIBundle({
    urls: [
      { url: "/api-docs/specs/identity-auth.yaml",          name: "Identity & Auth" },
      { url: "/api-docs/specs/tenant-department.yaml",      name: "Tenant & Department" },
      { url: "/api-docs/specs/ai-teammate.yaml",            name: "AI Teammate" },
      { url: "/api-docs/specs/workflow-orchestration.yaml", name: "Workflow Orchestration" },
      { url: "/api-docs/specs/artifact-review.yaml",        name: "Artifact & Review" },
      { url: "/api-docs/specs/rag-knowledge.yaml",          name: "RAG & Knowledge" },
      { url: "/api-docs/specs/marketplace.yaml",            name: "Marketplace" },
      { url: "/api-docs/specs/billing-usage.yaml",          name: "Billing & Usage" },
      { url: "/api-docs/specs/audit-compliance.yaml",       name: "Audit & Compliance" },
    ],
    "urls.primaryName": "Identity & Auth",
    dom_id: '#swagger-ui',
    presets: [
      SwaggerUIBundle.presets.apis,
      SwaggerUIStandalonePreset
    ],
    layout: "StandaloneLayout",
    deepLinking: true,
    persistAuthorization: true,
  });
};
