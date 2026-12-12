# Concept: Secure Git access from EC2 workloads

- **Slug**: bb-proxy
- **Created**: 2026-12-12
- **Recommended option**: Option A — Validate the need first

## Options

### Option A — Validate the need first
- **Sketch**: Confirm which workloads and repositories are affected, how they access Bitbucket today, and whether there is a concrete security or operational problem. Compare the observed situation with the candidate outcomes and measures in `problem.md`; stop without building if the problem or demand cannot be substantiated.
- **Appetite**: small (days; a budget, not an estimate)
- **Trade-offs**: Minimizes premature investment and directly addresses the largest evidence gap. It does not change current access or reduce any existing exposure while validation is underway; it depends on access to workload, repository, and security stakeholders.
- **Rabbit holes**: Expanding discovery into a broad access-control audit, exhaustive vendor survey, or detailed architecture design.

### Option B — Bounded access pilot
- **Sketch**: If a concrete need is confirmed, test the proposed experience for a narrowly selected workload and repository: the workload performs required read operations, access is limited to the intended repository, and the upstream credential is not given to the workload. Keep the pilot limited to agreed success measures and treat it as validation, not a production commitment.
- **Appetite**: medium (weeks; a budget, not an estimate; high uncertainty until workload and platform constraints are known)
- **Trade-offs**: Could produce direct evidence about Git compatibility, access boundaries, and operational response. Requires building and operating a high-value access boundary, and a narrow pilot may not reveal production-scale behavior or all Git traffic requirements.
- **Rabbit holes**: NitroTPM compatibility across instance types and software stacks; full certificate lifecycle and session termination; submodules, Git LFS, redirects, and direct-access bypasses; expanding a pilot into production readiness.

### Option C — Reuse or buy an existing capability
- **Sketch**: If an already-approved internal platform or managed service can satisfy the confirmed workload identity, repository authorization, and upstream credential needs, use or procure that capability rather than creating a bespoke one. If no suitable capability exists, return to the pilot option for comparison; do not assume client-certificate termination alone covers the full access problem.
- **Appetite**: medium (weeks; a budget, not an estimate; fit and procurement could change it)
- **Trade-offs**: May reduce the amount of custom capability the team must own. Availability, Bitbucket integration, repository-level controls, credential handling, cost, and operational fit are all unverified; depending on a service may introduce vendor or platform constraints.
- **Rabbit holes**: Treating a generic identity or mTLS feature as complete repository authorization; procurement and policy review before the need is established; adapting the problem to a product's limitations.

## Recommendation

Recommend Option A and do not proceed to a build yet. The available research establishes neither a current access failure nor user demand, impact, or baseline measures. A small validation effort best advances the stated goal of identifying affected workloads and the actual harm, while allowing a no-build decision if there is no substantiated problem. Reconsider Options B or C only after stakeholders confirm scope, outcomes, and acceptable measures. [source: problem.md, research.md]

## Out of Scope (for the recommended option)

- Building or deploying a proxy, agent, or other access product.
- Selecting a vendor, protocol, credential mechanism, or TPM implementation.
- Detailed architecture, API, policy, or implementation planning.
- Treating the proposed access pattern as approved or as a production commitment.

## Assumptions to Validate

- There is a current security or operational problem affecting at least one EC2 workload's Git-over-HTTPS access to Bitbucket; the current evidence does not establish this.
- Workload owners, repository administrators, and security/platform stakeholders can describe the current access path and provide evidence about its impact.
- Candidate outcomes and measures in `problem.md` reflect stakeholder priorities; targets and baselines remain unknown.
- If a pilot is later considered, the target workload, Bitbucket product, repositories, Git operations, and any submodule or Git LFS requirements can be identified.
- Any claims about external product capabilities and NitroTPM support will be verified against current authoritative sources before they inform a build decision.