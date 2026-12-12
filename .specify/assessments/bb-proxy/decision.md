# Decision: Secure Git access from EC2 workloads

- **Slug**: bb-proxy
- **Decided**: 2026-12-12
- **Verdict**: needs-clarification
- **Artifacts reviewed**: intake.md, research.md, problem.md, concept.md, `.specify/memory/constitution.md`

## Scorecard

| Criterion | Rating | Justification |
|-----------|--------|---------------|
| Problem validity | unknown | The problem definition says the current access method, harm, scope, and urgency are not established. [source: problem.md] |
| Evidence strength | weak | No requester, user signal, usage data, incident evidence, or independently verified external claims are available. [source: research.md, intake.md] |
| Value vs. inaction | unknown | The cost of inaction is explicitly unquantified, and no baseline or current-state data is recorded. [source: problem.md, research.md] |
| Feasibility / appetite | unknown | The concept offers a small validation option, but feasibility and appetite for a build depend on unverified platform, workload, and integration constraints. [source: concept.md, research.md] |
| Strategic fit | unknown | The project constitution contains template placeholders rather than ratified principles or goals. [source: `.specify/memory/constitution.md`] |
| Risk posture | weak | Credential exposure, workload compromise, authorization, revocation, session termination, and compatibility risks are identified but not shown to be mitigated. [source: intake.md, research.md, concept.md] |

## Verdict & Rationale

The verdict is **needs-clarification**, not go or kill. The idea has a shaped validation-first option, but the evidence does not establish that there is a real, valuable problem to solve; evidence strength is weak, which independently blocks a go under this gate. Proceed only with the small validation effort in Option A. Do not authorize a proxy build or treat the proposed access pattern as approved. Reassess after the blocking questions below are answered.

## If needs-clarification

- **Blocking questions**:
  - [NEEDS CLARIFICATION: Who raised the idea, and what incident, request, audit concern, or operational event prompted it? Revisit intake/research.]
  - [NEEDS CLARIFICATION: Which workloads, teams, repositories, and Git operations are affected, and how do they access Bitbucket today? Revisit research/define.]
  - [NEEDS CLARIFICATION: What evidence demonstrates the current problem and its impact, such as support requests, incidents, usage volume, or credential exposure? Revisit research.]
  - [NEEDS CLARIFICATION: What are the current baseline and acceptable targets for access success, unauthorized-read denial, credential exposure, response time, and performance? Confirm stakeholders and revisit define.]
  - [NEEDS CLARIFICATION: Which security, platform, workload, and repository stakeholders own the decision, and what project goal should this support? Revisit define.]
  - [NEEDS CLARIFICATION: If a technical pilot remains justified, what exact Bitbucket product, instance types, AMIs, Git/TLS/key-provider versions, and Git traffic requirements apply, and which external capability claims can be verified? Revisit research.]
- **Revisit stage**: research, then define; revisit intake if the origin or triggering event is still unknown