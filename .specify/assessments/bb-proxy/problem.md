# Problem Definition: Secure Git access from EC2 workloads

- **Slug**: bb-proxy
- **Created**: 2026-12-12
- **Inputs used**: intake.md, research.md

## Problem Statement

EC2 workloads that access Bitbucket repositories over HTTPS are the potentially affected users, but the available materials do not describe what currently fails or causes harm. The current access method, affected scope, impact, and urgency are unknown, so the existence and importance of a present-day problem remain to be established. [source: intake.md, research.md]

## Affected Users & Stakeholders

- **Users**: EC2 workloads running Git over HTTPS — potentially affected when accessing Bitbucket repositories; specific workloads and their operators are unknown. [source: intake.md]
- **Stakeholders**: [NEEDS CLARIFICATION: workload owners, platform/security decision-makers, repository administrators, and the person or group funding or prioritizing this work.]

## Goals

- Establish which workloads and repositories are affected, what access method is used today, and the specific security or operational harm, if any. [source: research.md]
- Candidate outcome to confirm: authorized workloads can perform the Git operations they require while repository access and credential exposure remain within acceptable limits. [source: intake.md]
- Candidate outcome to confirm: the impact and response expectations for compromised workloads or credentials are understood. [source: intake.md]

## Non-Goals

- This definition does not select a proxy architecture, vendor, credential mechanism, or TPM implementation; those decisions belong to later solution shaping.
- Whether to include source-control systems, protocols, workloads, or repositories beyond the Git-over-HTTPS-to-Bitbucket context is [NEEDS CLARIFICATION].
- Implementation planning and proof-of-concept execution are outside this problem definition.

## Success Metrics

- Inventory of in-scope workload/repository pairs and their current access method (baseline: unknown; target: scope documented and confirmed).
- Required clone/fetch operations that complete for authorized workload/repository pairs (baseline: unknown; target: set with stakeholders after current behavior is measured).
- Unauthorized or out-of-scope repository reads denied in agreed validation scenarios (baseline: unknown; target: set with stakeholders).
- Exposure of upstream credentials on workloads and time to contain a compromised workload or terminate affected sessions (baseline and acceptable targets: unknown; confirm with stakeholders).
- Git access failure rate and latency for in-scope operations (baseline and acceptable targets: unknown; confirm with workload owners).

## Cost of Inaction

[ASSUMPTION] If the concern in the intake reflects a real current problem, not addressing it leaves that problem and its associated exposure or operational burden unchanged. The current access model, incident likelihood, impact, and cost are not documented, so the cost of inaction cannot yet be quantified. [source: intake.md, research.md]

## Open Questions

- [NEEDS CLARIFICATION: What current event, complaint, risk, or operational burden prompted this idea, and who raised it?]
- [NEEDS CLARIFICATION: Which EC2 workloads, teams, Bitbucket repositories, and Git operations are in scope?]
- [NEEDS CLARIFICATION: How do those workloads authenticate and access repositories today, and what specifically is inadequate about that approach?]
- [NEEDS CLARIFICATION: What evidence demonstrates impact or demand, such as incidents, support requests, usage volume, or audit findings?]
- [NEEDS CLARIFICATION: Which stakeholders own security, workload operations, repository permissions, and prioritization?]
- [NEEDS CLARIFICATION: Which candidate success metrics matter, and what baselines and acceptable targets should apply?]
- [NEEDS CLARIFICATION: What credential exposure, workload compromise, revocation, and session-termination risks must be bounded, and what response time is acceptable?]
- [NEEDS CLARIFICATION: What current performance, availability, audit, or compliance requirements apply?]
- [NEEDS CLARIFICATION: Are submodules, Git LFS, redirects, or access to other source-control systems in scope?]