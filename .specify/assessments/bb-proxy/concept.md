# Concept: Short-Lived CI/CD Access to Bitbucket Data Center

- **Slug**: bb-proxy
- **Created**: 2026-12-12
- **Recommended option**: Option B — Bounded workload-identity pilot

## Options

### Option A — Reduce current token exposure
- **Sketch**: As a small initial response, inventory in-scope Bitbucket Data Center tokens, remove unused access, narrow remaining permissions, and agree how access is revoked after breach detection. This reduces exposure in the existing access model but does not replace long-lived tokens with workload identity.
- **Appetite**: small (days; a budget, not an estimate)
- **Trade-offs**: Could provide near-term risk reduction while the longer-term objective is evaluated. It does not meet the stated goal of eliminating long-lived tokens and its containment value depends on current token inventory, permissions, and revocation behavior, which are not yet documented.
- **Rabbit holes**: Turning token cleanup into a complete credentials audit; assuming narrower permissions or manual rotation meets the hours-scale containment goal.

### Option B — Bounded workload-identity pilot
- **Sketch**: For representative AWS and Azure CI/CD workloads, test a short-lived, workload-bound way to obtain the Git-over-HTTPS access they require to selected Bitbucket Data Center repositories. Keep the pilot limited to agreed Git interactions and repository scope, and measure whether access can be blocked within the hours-scale objective after a simulated breach detection. Treat this as a validation pilot, not a production commitment.
- **Appetite**: medium (weeks; a budget, not an estimate; high uncertainty across two cloud environments and Bitbucket Data Center)
- **Trade-offs**: Directly tests the stated objective across both cloud environments and can expose whether access can be contained without long-lived credentials on build hosts. Compatibility, policy limits, operational ownership, and Bitbucket Data Center credential semantics are unverified. Workload identity does not prevent an attacker controlling a live build host from using that workload's active authority; it may limit credential exfiltration and persistence only if the resulting credentials and sessions are themselves containable.
- **Rabbit holes**: Attempting every Git-over-HTTPS operation and all repositories in the first pilot; Git LFS, submodules, redirects, and write operations; proving that no long-lived Bitbucket credential is merely moved to a broker; cross-cloud identity lifecycle; session invalidation and direct-access bypass; treating the pilot as production-ready.

### Option C — Reuse or buy an existing capability
- **Sketch**: Determine whether an approved internal service or existing product already provides workload identity for AWS and Azure CI/CD, repository-scoped Bitbucket Data Center access, and revocation within the required window. Reuse it if it satisfies those needs without retaining an unacceptable long-lived Bitbucket credential; otherwise compare its gaps with the pilot option.
- **Appetite**: medium (weeks; a budget, not an estimate; product fit and procurement are unknown)
- **Trade-offs**: May reduce custom operation and shorten the path if a suitable capability already exists. No fitting capability has been evidenced; Bitbucket Data Center support, cross-cloud workload identity, credential lifetime, repository authorization, and containment behavior all require verification.
- **Rabbit holes**: Treating generic SSO or client-certificate termination as repository authorization; accepting a long-lived service token moved off the build host as equivalent to eliminating long-lived credentials; procurement before verifying fit.

## Recommendation

Recommend Option B as a bounded validation pilot, preceded by the token inventory and immediate exposure reduction in Option A. The problem and motivation are now stated: long-lived Bitbucket Data Center tokens are used by unattended AWS/Azure CI/CD workloads, and security engineering wants access contained within hours after detecting compromise of a build host. A narrow pilot can test the goals in `problem.md` across both cloud contexts without committing to production. The recommendation depends on proving that the pilot does not simply relocate a long-lived Bitbucket credential and on agreeing the exact containment clock and accepted Git-operation scope. Current evidence remains self-reported, and no incident impact or technical compatibility has been independently verified. [source: problem.md, research.md]

## Out of Scope (for the recommended option)

- Production-wide migration of every workload or repository.
- Declaring any specific workload identity, proxy, vendor, credential mechanism, or TPM implementation selected.
- Detailed architecture, API, policy, or implementation planning.
- Assuming all Git-over-HTTPS interactions must be supported if agreed restrictions are needed to meet the containment objective.
- Treating pilot success as production approval without separate operational, security, and service-owner review.

## Assumptions to Validate

- The reported long-lived-token use and build-host exfiltration scenario apply to the selected AWS and Azure CI/CD workloads.
- Security stakeholders will define the exact hours-scale interval from breach detection to containment and what counts as contained, including active sessions.
- Bitbucket Data Center access can be provided without leaving an unacceptable long-lived Bitbucket credential at a broker or other intermediary.
- A representative workload and repository in each cloud environment can be selected, and any restrictions to Git-over-HTTPS operations can be agreed with development and repository owners.
- Workload identity can reduce off-host credential reuse, but a compromised live runner may still exercise its active authority; the pilot must test residual risk and session-containment expectations.
- A token inventory and immediate revocation process can be established before the pilot and used as a baseline for comparison.
- Any claims about external product capabilities and required AWS/Azure compatibility will be verified against authoritative sources before they inform a production decision.