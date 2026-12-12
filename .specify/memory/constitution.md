<!--
Sync Impact Report
Version change: 1.0.0 -> 1.0.1 (ratification metadata clarification; no policy changes)
Modified principles: none
Added sections: none
Removed sections: none
Follow-up TODOs: none
This report is temporary and must be removed before the amendment is committed.
-->

# BB Proxy PoC Constitution

## Core Principles

### I. Feasibility Before Optimization

Every proof of concept MUST test a stated technical feasibility question and record its
limitations. Before implementation, define observable success and failure criteria. POCs MUST NOT
spend effort optimizing performance, load, scale, or resilience unless a specific concern blocks
the feasibility test or the scope is explicitly changed. This keeps experiments small and their
results useful for later solution selection.

### II. Decision Traceability

Material technical and scope choices MUST be recorded in version-controlled decision records.
Records MUST state the context, alternatives considered, decision, rationale, assumptions, known
trade-offs, and evidence or outcome. This preserves the reasoning needed to compare options and
revisit decisions later.

### III. Infrastructure as Code

AWS infrastructure for this project MUST be managed with Terraform. Changes MUST be formatted,
validated, and reviewed through a Terraform plan before application. Provider and module versions
MUST be pinned. State and plan files MUST be access-controlled and treated as sensitive. Manual
changes are limited to authorized troubleshooting and MUST be reconciled back into Terraform.

### IV. Minimum Security Baseline

All environments MUST use least-privilege identity and network access, protect credentials, and
avoid unnecessary public exposure. Secrets MUST NOT be hard-coded, committed, or written to logs;
AWS Systems Manager is the designated secret store, and access to secret values MUST be limited to
the identities that need them. SSH administration MUST use authorized individual access and be
restricted to approved paths. The PoC's target value does not waive these controls.

### V. Scope-Appropriate Validation

Each POC MUST include repeatable smoke tests for the behavior it claims to prove, and MUST record
observed limitations and unmet criteria. Validation MUST cover the relevant integration boundaries
without implying production readiness. Performance, load, scaling, and resilience testing are out
of scope unless required to answer the stated feasibility question or separately approved.

## Platform and Tooling Constraints

- The project deploys to AWS using Terraform.
- Compute for the POC is limited to Linux EC2 instances.
- NGINX is the reverse proxy and the Git CLI is the client for Git operations.
- AWS Systems Manager is used as the secret store; secrets are consumed at runtime and are not
	embedded in Terraform configuration or outputs.
- SSH is used for administrative access to EC2 instances and MUST follow Principle IV.

## Workflow and Quality Gates

- Changes to Terraform MUST pass `terraform fmt` and `terraform validate`; reviewers MUST inspect
	the plan before resources are applied.
- A POC MUST document its feasibility question, test criteria, smoke-test results, limitations,
	cleanup status, and material decisions.
- Test scope MUST remain proportionate to the POC. Performance, load, scaling, and resilience
	gates are not required unless explicitly added to the feasibility question.

## Governance

This constitution governs project work and MUST be reviewed alongside material project changes.
Organizational security requirements take precedence where they are stricter. Exceptions MUST be
documented with their scope, rationale, risk owner, and expiry or review date, and approved by the
project owner and security engineering.

Amendments MUST be proposed and reviewed as version-controlled changes. Reviewers MUST check
principle compliance and document any impact on active work. Versioning follows semantic
versioning: MAJOR for incompatible governance changes, MINOR for added principles or material
policy expansions, and PATCH for clarifications that do not change obligations.

**Version**: 1.0.1 | **Ratified**: 2026-12-12 | **Last Amended**: 2026-12-12
