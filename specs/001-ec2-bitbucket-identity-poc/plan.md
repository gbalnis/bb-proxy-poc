# Implementation Plan: AWS EC2 Bitbucket Identity PoC

**Branch**: `001-ec2-bitbucket-identity-poc` | **Date**: 2026-12-12 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-ec2-bitbucket-identity-poc/spec.md` and the POC-only decision handoff.

## Summary

Validate the proposed AWS EC2 to NGINX reverse-proxy mTLS path for clone and fetch to one approved non-production Bitbucket Data Center repository. The Git workload must not be able to retrieve the Bitbucket HTTP access token; the separate proxy retrieves a repository-scoped token from SSM Parameter Store and adds the upstream Bearer authorization header. The POC also tests rejection of untrusted clients and out-of-scope repositories, and whether new access can be disabled within four hours after breach detection. This is a technical-feasibility experiment, not production selection or rollout.

## Technical Context

**Language/Version**: Terraform HCL and Bash for provisioning/bootstrap and smoke tests. Terraform is pinned to 1.17.3 by the dev-container configuration. NGINX, Git, and OS package versions are recorded from the selected AWS Linux AMI at POC setup; no minimum version is imposed by the request.

**Primary Dependencies**: AWS EC2, IAM instance profiles, Systems Manager Parameter Store, KMS for SecureString decryption, NGINX, Git CLI, and Bitbucket Data Center HTTP access tokens.

**Storage**: One repository clone on the test workload; test certificates and NGINX runtime configuration on their respective instances; the upstream test token in SSM Parameter Store as SecureString. The Bitbucket base URL and repository path are supplied through a local `infra/terraform/terraform.tfvars` file, excluded by `.gitignore`; the token value is provisioned outside Terraform state and is never a Terraform output. Terraform state uses the approved protected backend.

**Testing**: `terraform fmt`, `terraform validate`, reviewed plan, then repeatable integration smoke tests for clone, fetch, unauthorized repository denial, untrusted certificate rejection, token isolation, and breach-response timing. No load or performance suite.

**Target Platform**: Two Linux EC2 instances in AWS: one Git workload and one NGINX reverse proxy. The proxy must have approved network reachability to the Bitbucket Data Center test service.

**Project Type**: Infrastructure and security-integration proof of concept.

**Performance Goals**: None. Performance, load, scale, and resilience are explicitly out of scope unless a failure blocks the feasibility question.

**Constraints**: Non-production Bitbucket Data Center repository and disposable repository-scoped read token; mTLS from Git workload to proxy; only proxy identity can retrieve the upstream token; clone/fetch only; no credential in workload files, environment, output, or logs; new access denied within four hours after detection. Active-session behavior is measured separately.

**Scale/Scope**: Two EC2 instances, one client workload, one NGINX proxy, one approved test repository, one client certificate, and clone/fetch. Azure and production rollout are excluded.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Constitution principle | Gate | Plan result |
|---|---|---|
| I. Feasibility Before Optimization | Define observable success/failure; avoid perf/load/scale/resilience work unless required. | PASS: criteria are in the spec; those nonfunctional tests are excluded. |
| II. Decision Traceability | Record material choices, assumptions, alternatives, and outcomes. | PASS: research, plan, and POC outcome/decision records are planned. |
| III. Infrastructure as Code | Terraform, pinned provider/module versions, fmt/validate, reviewed plan, protected state. | PASS: Terraform is the only provisioning path; state and plan are treated as sensitive. |
| IV. Minimum Security Baseline | Least privilege, protected secrets, no public exposure by default, approved SSH. | PASS: proxy-only SSM permission, non-production token, bounded network paths, and approved SSH access are required. |
| V. Scope-Appropriate Validation | Repeatable smoke tests and limitations; no production-readiness claim. | PASS: clone/fetch, authorization, token isolation, certificate rejection, and containment are tested; limitations are reported. |

**Pre-research gate**: PASS. No constitution violations are proposed. The NGINX/mTLS/token-injection choices are explicit POC test constraints from the approved spec, not a production architecture selection.

**Known risk to validate**: A compromised live Git workload may still use its active client identity to send requests through the proxy. The POC proves token isolation from that host, not immunity to live-host use. A long-lived token may remain on the proxy; this must be recorded rather than described as system-wide elimination.

## Project Structure

### Documentation (this feature)

```text
specs/001-ec2-bitbucket-identity-poc/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output (/speckit-plan command)
├── data-model.md        # Phase 1 output (/speckit-plan command)
├── quickstart.md        # Phase 1 output (/speckit-plan command)
├── contracts/           # Git/proxy, upstream, and secret-access boundaries
└── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

### Source Code (repository root)
<!--
  ACTION REQUIRED: Replace the placeholder tree below with the concrete layout
  for this feature. Delete unused options and expand the chosen structure with
  real paths (e.g., apps/admin, packages/something). The delivered plan must
  not include Option labels.
-->

```text
infra/terraform/             # EC2, IAM, network rules, and SSM parameter reference
proxy/
└── nginx.conf.tmpl          # NGINX mTLS and upstream-header configuration (no token value)
scripts/
├── bootstrap-proxy.sh       # Runtime secret retrieval and ephemeral NGINX include
├── setup-client.sh          # Test-only client certificate and Git configuration
└── test-poc.sh              # Clone/fetch, denial, and containment smoke checks
```

**Structure Decision**: There is no existing Terraform, NGINX, or Git test layout. Use one compact Terraform root, one proxy configuration template, and a few focused scripts. Do not introduce an application service, reusable module framework, or production platform for this POC. Keep durable decision and test-result records under this feature's `specs/` directory.

## Complexity Tracking

No constitution violations or extra projects are proposed.

## Phase 0 and Phase 1 Outputs

- Phase 0 research decisions and evidence: [research.md](research.md)
- Phase 1 entity/state model: [data-model.md](data-model.md)
- Git/proxy and upstream boundaries: [contracts/git-proxy.md](contracts/git-proxy.md)
- Secret retrieval and authorization boundary: [contracts/secret-access.md](contracts/secret-access.md)
- Runbook for validation: [quickstart.md](quickstart.md)

## Post-Design Constitution Check

| Principle | Result | Design evidence |
|---|---|---|
| Feasibility Before Optimization | PASS | Design limits tests to declared functionality and records limitations; no performance program. |
| Decision Traceability | PASS | Research decisions and runtime outcomes are version-controlled. |
| Infrastructure as Code | PASS | Two-instance environment is managed by Terraform with reviewed plan and protected state. |
| Minimum Security Baseline | PASS | Test-only credentials, proxy-only token role, client isolation, no public exposure by default, and approved SSH. |
| Scope-Appropriate Validation | PASS | Repeatable smoke tests, negative tests, containment timing, and cleanup are included. |

No post-design constitutional violation is identified. The proxy remains a sensitive component and any retained upstream credential is an explicit POC limitation, not a production risk acceptance.
