# Decision: Short-Lived CI/CD Access to Bitbucket Data Center

- **Slug**: bb-proxy
- **Decided**: 2026-12-12
- **Verdict**: go
- **Artifacts reviewed**: intake.md, research.md, problem.md, concept.md, `.specify/memory/constitution.md`

## Scorecard

| Criterion | Rating | Justification |
|-----------|--------|---------------|
| Problem validity | adequate | The user reports current long-lived Bitbucket Data Center token use and requests a technical-feasibility test for an EC2 workload; sufficient to frame this POC, not to justify production adoption. [source: user-provided clarification, problem.md] |
| Evidence strength | adequate | User-reported current practice and a concrete feasibility question support a limited experiment; evidence remains uncorroborated and is insufficient for selecting a production solution. [source: research.md, user-provided clarification] |
| Value vs. inaction | unknown | The POC is intended to answer whether the approach is technically possible; token inventory, breach likelihood, current containment time, and business impact remain unquantified. [source: problem.md, research.md] |
| Feasibility / appetite | adequate | A one-workload AWS EC2 POC is a bounded way to test the central technical uncertainty; Bitbucket Data Center credential behavior and compatibility remain unverified. [source: concept.md, user-provided clarification] |
| Strategic fit | unknown | The project constitution contains template placeholders rather than ratified principles or goals. [source: `.specify/memory/constitution.md`] |
| Risk posture | weak | A compromised live EC2 host may still exercise active workload authority, and it is not yet known whether the POC would merely move a long-lived Bitbucket credential elsewhere. These risks are not yet mitigated or tested. [source: intake.md, research.md, concept.md] |

## Verdict & Rationale

The verdict is **go for a technical-feasibility POC only**. The user reports current long-lived Bitbucket Data Center token use and explicitly requests a test on one AWS EC2 workload to determine whether the approach is technically possible, with solution selection deferred. That bounded question and stated current practice are adequate evidence for a POC, but not for a production decision: demand and impact are uncorroborated, the research confidence remains low, credential relocation and Bitbucket Data Center compatibility are unresolved, and the live-host risk remains. This go authorizes specification of the POC only; it does not select an architecture or approve production rollout.

## If go — Handoff to `/speckit-specify`

- **Problem**: Determine whether an AWS EC2 CI/CD workload can access the required Bitbucket Data Center Git-over-HTTPS resource using workload identity, without placing a long-lived Bitbucket access token on the workload. [source: problem.md, user-provided clarification]
- **Chosen approach**: Option B — Bounded workload-identity pilot, limited to one representative AWS EC2 workload for technical feasibility; defer comparison and production solution selection.
- **In scope / out of scope**: In scope: one AWS EC2 workload, one approved Bitbucket Data Center test repository, and the representative Git-over-HTTPS operations agreed for the POC. Out of scope: Azure, production rollout, selecting the best long-term solution, and assuming that moving a long-lived credential off the workload satisfies the goal.
- **Success metrics**: Demonstrate whether the selected Git-over-HTTPS operation succeeds from the EC2 workload through the candidate identity path; verify whether a long-lived Bitbucket token is present on that workload and whether any long-lived credential remains elsewhere; document whether access can be disabled within the hours-scale objective. Exact operations and containment threshold must be fixed in the spec.
- **Carried-forward open questions**:
  - [NEEDS CLARIFICATION: Which EC2 instance type, AMI, and Git/TLS stack will represent the POC workload?]
  - [NEEDS CLARIFICATION: Which Bitbucket Data Center version, test repository, and authorized Git-over-HTTPS operation will be used?]
  - [NEEDS CLARIFICATION: What approved test credential and isolation boundaries prevent exposure of production credentials during the POC?]
  - [NEEDS CLARIFICATION: What exact event starts the hours-scale containment clock, what counts as access disabled, and what maximum duration will be tested?]
  - [NEEDS CLARIFICATION: Does the candidate path eliminate long-lived Bitbucket credentials from the workload, or merely relocate one to an intermediary?]
  - [NEEDS CLARIFICATION: What POC evidence is sufficient to answer technical feasibility while explicitly deferring production selection?]