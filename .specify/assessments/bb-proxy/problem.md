# Problem Definition: Containing CI/CD Bitbucket Access

- **Slug**: bb-proxy
- **Created**: 2026-12-12
- **Inputs used**: intake.md, research.md, user-provided clarification

## Problem Statement

Development teams and security engineering report that unattended CI/CD workloads in AWS and Azure use long-lived access tokens with Bitbucket Data Center for machine-to-machine Git-over-HTTPS access. If an attacker establishes presence on a build machine and exfiltrates Bitbucket credentials, the concern is that access may persist after breach detection; the stated containment objective is hours, not days, though current revocation practice and actual response impact have not been measured. [source: research.md; user-provided clarification, 2026-12-12]

## Affected Users & Stakeholders

- **Users**: Development teams operating CI/CD pipelines and the unattended AWS/Azure workloads that access Bitbucket Data Center over Git HTTPS. Specific pipeline platforms, repositories, and workload owners remain unknown. [source: research.md; user-provided clarification, 2026-12-12]
- **Stakeholders**: Security engineering — seeks containment within hours after detecting a breach; development teams — need reliable machine-to-machine Git access. [source: user-provided clarification, 2026-12-12]
- **Stakeholders**: [NEEDS CLARIFICATION: AWS/Azure platform owners, Bitbucket Data Center administrators, repository owners, and the person or group prioritizing this work.]

## Goals

- Eliminate long-lived Bitbucket access tokens from in-scope unattended CI/CD workloads while preserving required machine-to-machine access. [source: research.md]
- Contain access after a detected breach within hours, not days; agree the precise maximum time with security stakeholders. [source: user-provided clarification, 2026-12-12]
- Support the required Git-over-HTTPS interactions with Bitbucket Data Center while enforcing authorized repository access; restrictions to interactions may be acceptable if needed. [source: intake.md; user-provided clarification, 2026-12-12]
- Establish workload scope, token exposure, current incident response, and measurable success thresholds before selecting an approach. [source: research.md]

## Non-Goals

- This definition does not select a workload identity mechanism, proxy architecture, vendor, credential mechanism, or TPM implementation; those decisions belong to later solution shaping.
- Source-control systems beyond Bitbucket Data Center and use cases beyond the in-scope unattended CI/CD workload access are out of scope unless stakeholders expand the scope.
- No specific Git-over-HTTPS interaction is excluded at this stage; any restrictions require stakeholder agreement. [source: user-provided clarification, 2026-12-12]
- Implementation planning and proof-of-concept execution are outside this problem definition.

## Success Metrics

- Long-lived Bitbucket access tokens remaining in in-scope unattended CI/CD workloads (baseline: tokens are reported to be in use; inventory unknown; target: zero, consistent with the stated goal).
- Time from breach detection to Bitbucket access being revoked or otherwise blocked for the affected workload (baseline: unknown; acceptable target: within hours, not days; define the exact maximum with security stakeholders).
- Successful required Git operations for authorized workload/repository pairs (baseline: unknown; target: set with development and repository owners).
- Successful unauthorized or cross-repository access in agreed validation scenarios (baseline: unknown; target: zero).
- Required Git-over-HTTPS interactions supported, and any accepted restrictions documented (baseline: unknown; target: all currently in scope or explicitly restricted with stakeholder agreement).
- Git access failure rate and latency across in-scope AWS and Azure CI/CD workloads (baseline and acceptable targets: unknown; confirm with workload owners).

## Cost of Inaction

[ASSUMPTION] If the reported scenario occurs and the concern is valid, doing nothing leaves long-lived Bitbucket tokens in CI/CD use and may leave exfiltrated credentials usable until access is blocked or credentials are revoked. The token inventory, breach likelihood, current response delay, and resulting impact are not documented, so the cost of inaction cannot be quantified. [source: research.md; user-provided clarification, 2026-12-12]

## Open Questions

- [NEEDS CLARIFICATION: Which AWS and Azure CI/CD platforms, workload types, teams, repositories, and Git-over-HTTPS interactions are in scope?]
- [NEEDS CLARIFICATION: What Bitbucket Data Center version and deployment context apply, and what token types, scopes, lifetimes, storage locations, and rotation/revocation procedures are used?]
- [NEEDS CLARIFICATION: What event marks breach detection for the containment clock, and what exact maximum number of hours is acceptable?]
- [NEEDS CLARIFICATION: What token inventory or incident/audit evidence can quantify exposure and impact?]
- [NEEDS CLARIFICATION: Which AWS/Azure platform owners, security stakeholders, development teams, and repository administrators own decisions and operations?]
- [NEEDS CLARIFICATION: What access-success, authorization, and performance thresholds should apply?]
- [NEEDS CLARIFICATION: Does the reported standard-issue AWS Linux environment apply to all AWS workloads, and what environments are used by the Azure workloads?]
- [NEEDS CLARIFICATION: What audit, availability, and compliance requirements apply?]
- [NEEDS CLARIFICATION: Are submodules, Git LFS, redirects, and other Git-over-HTTPS interactions required, and which restrictions would stakeholders accept?]