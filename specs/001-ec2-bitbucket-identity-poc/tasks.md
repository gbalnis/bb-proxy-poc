# Tasks: AWS EC2 Bitbucket Identity PoC

**Input**: Design documents from `/specs/001-ec2-bitbucket-identity-poc/`

**Prerequisites**: `plan.md`, `spec.md`, `research.md`, `data-model.md`, `contracts/`, and `quickstart.md`

**Tests**: Integration and smoke-test tasks are included because the specification requires repeatable clone/fetch, credential-isolation, authorization, certificate-rejection, containment, and cleanup validation.

**Organization**: Tasks are grouped by user story; shared AWS foundations precede all stories.

## Phase 1: Setup

**Purpose**: Establish the minimal Terraform and POC evidence layout.

- [X] T001 [P] Create the Terraform root and pin Terraform/AWS provider constraints in `infra/terraform/versions.tf`; initialize and commit the provider lock file at `infra/terraform/.terraform.lock.hcl`.
- [X] T002 [P] Define Terraform inputs/outputs in `infra/terraform/variables.tf` and `infra/terraform/outputs.tf`; supply the Bitbucket base URL and repository path only through the local, ignored `infra/terraform/terraform.tfvars` file, never through tracked defaults or outputs.
- [X] T003 [P] Confirm `.gitignore` excludes `*.tfvars` and `*.tfvars.json` and add rules for generated certificates/private keys and runtime secret configuration if missing; create the POC decision/test evidence template in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.

---

## Phase 2: Foundational

**Purpose**: Build the least-privilege shared AWS foundation required before Git/proxy behavior can be tested.

- [X] T004 [P] Define security groups and network rules in `infra/terraform/network.tf` so the workload can reach only the proxy HTTPS listener, the proxy can reach the approved Bitbucket HTTPS endpoint, and SSH is restricted to the approved operator access path.
- [X] T005 [P] Define separate workload and proxy instance roles/profiles in `infra/terraform/iam.tf`; grant the proxy role retrieval of only the named SSM parameter and required KMS decryption, and grant the workload role no access to that parameter or key.
- [X] T006 Define the two Linux EC2 instances and attach their distinct instance profiles in `infra/terraform/instances.tf`, using only the non-secret inputs from `infra/terraform/variables.tf`.
- [ ] T007 Run `terraform fmt`, `terraform init`, and `terraform validate` for `infra/terraform/`; review its plan for public exposure, broad IAM, secret values, and resources outside the two-instance scope before applying it.

**Checkpoint**: The reviewed plan provisions only the Git workload and separate NGINX proxy, with the proxy-only SSM permission boundary in place.

---

## Phase 3: User Story 1 - Use Git from an EC2 workload (Priority: P1) - MVP

**Goal**: Clone and fetch through mTLS and proxy-side token injection, without giving the Git workload the Bitbucket token.

**Independent Test**: Clone and fetch the approved non-production repository three times each through the proxy; verify the workload cannot retrieve the token and no token appears in client responses or logs.

### Tests for User Story 1

- [X] T008 [P] [US1] Create `scripts/test-poc.sh` checks for 3/3 clone and fetch success and denied client-role SSM retrieval using an explicit AWS region; emit only sanitized outcomes for the operator to record as `Access Test Record.Operation` and `Access Test Record.Outcome` in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.

### Implementation for User Story 1

- [ ] T009 [US1] Apply the reviewed plan for `infra/terraform/` and record the workload/proxy instance identifiers and environment inputs in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.
- [X] T010 [P] [US1] Add `scripts/generate-test-certs.sh` to create a POC-only CA, proxy server certificate, and workload client certificate/key in an ignored, access-restricted local directory; never write private keys into tracked files.
- [X] T011 [P] [US1] Create `proxy/nginx.conf.tmpl` with an HTTPS listener requiring trusted client certificates, upstream TLS verification, the approved Git path, and an upstream-only Authorization placeholder that contains no token value in the template.
- [X] T012 [US1] Implement `scripts/bootstrap-proxy.sh` to retrieve the exact SSM SecureString using the proxy role and explicit AWS region, render a root-owned ephemeral NGINX configuration under `/run` without putting the value in arguments or logs, run `nginx -t`, and start the custom NGINX configuration.
- [X] T013 [US1] Add `scripts/setup-client.sh` to configure the Git CLI to trust the proxy CA and present the workload client certificate/key, with the remote URL pointing to the proxy and no Bitbucket token configured on the workload.
- [ ] T014 [US1] Run `scripts/test-poc.sh`; inspect workload files, environment, instance permissions, responses, proxy logs, and Terraform state/plan for token exposure, then record results in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.

**Checkpoint**: User Story 1 passes only if clone/fetch work, the workload cannot retrieve the Bitbucket token, and the token is not returned or logged.

---

## Phase 4: User Story 2 - Verify repository access boundaries (Priority: P1)

**Goal**: Reject untrusted clients and prevent the trusted workload from accessing an out-of-scope repository.

**Independent Test**: A trusted client can clone/fetch the approved repository; an untrusted client certificate and a trusted client requesting another repository are denied before unauthorized content is returned.

### Tests for User Story 2

- [X] T015 [P] [US2] Add `scripts/test-access-boundaries.sh` cases for an untrusted client certificate and an out-of-scope repository; emit sanitized results and a test timestamp for the operator to record as `Access Test Record.Operation`, `Access Test Record.Repository target`, and `Access Test Record.Outcome` in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.

### Implementation for User Story 2

- [X] T016 [US2] Restrict repository routing, reject upstream redirects, and replace/reject any client-supplied Authorization header in `proxy/nginx.conf.tmpl`; allow only the approved repository path and the proxy-generated upstream Authorization header.
- [ ] T017 [US2] Run `scripts/test-access-boundaries.sh` and confirm untrusted certificates are rejected before forwarding and out-of-scope repository requests return no repository content; record outcomes in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.

**Checkpoint**: User Story 2 passes only if both negative cases are denied and no client-controlled credential is forwarded as the Bitbucket token.

---

## Phase 5: User Story 3 - Contain access after a simulated breach (Priority: P2)

**Goal**: Measure revocation of new access within four hours and separately observe active-session behavior.

**Independent Test**: Declare a simulated breach, revoke the workload certificate at the proxy trust boundary, and record the first denied new request plus any active-session result.

### Tests for User Story 3

- [X] T018 [P] [US3] Create `scripts/test-containment.sh` to timestamp breach detection, apply the documented revocation action, retry fetch, and emit the denial elapsed time for the operator to record as `Access Test Record.Timing` and `Access Test Record.Outcome` in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`; measure existing-session behavior separately.

### Implementation for User Story 3

- [X] T019 [US3] Add client-certificate CRL verification and reload behavior to `proxy/nginx.conf.tmpl` and `scripts/bootstrap-proxy.sh`; record lifecycle changes using `Client Certificate.Status` from `data-model.md`.
- [ ] T020 [US3] Run `scripts/test-containment.sh`, verify new requests are denied within four hours, record active-session duration, and document whether the live workload could still use its identity before revocation in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.

**Checkpoint**: User Story 3 passes when new access is denied within four hours; active-session termination is reported as an observation, not silently assumed.

---

## Phase 6: User Story 4 - Provision and clean up the test environment (Priority: P2)

**Goal**: Demonstrate repeatable provisioning and complete cleanup of POC resources and credentials.

**Independent Test**: Recreate the two-instance environment using the reviewed Terraform plan, verify only in-scope resources exist, then destroy resources, revoke the disposable Bitbucket token, and remove test keys/runtime files.

### Tests for User Story 4

- [X] T021 [P] [US4] Add cleanup verification steps to `scripts/test-cleanup.sh` for tagged Terraform resources, SSM parameter, and local certificate directory; emit a sanitized status for the operator to record in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.

### Implementation for User Story 4

- [X] T022 [US4] Add `scripts/cleanup-poc.sh` to show the reviewed Terraform destroy command, remove generated local POC certificates and working copies, and print an explicit operator action to revoke/delete the disposable Bitbucket/SSM credentials without echoing their values.
- [ ] T023 [US4] Repeat the reviewed Terraform apply/destroy cycle using `infra/terraform/` and `scripts/cleanup-poc.sh`; verify no POC EC2/security-group resources or active test credentials remain and record the evidence in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.

**Checkpoint**: User Story 4 passes when provisioning is repeatable and all POC resources, credentials, and local secret material are accounted for after cleanup.

---

## Phase 7: Polish & Cross-Cutting Concerns

**Purpose**: Consolidate reproducibility, security evidence, and limitations without expanding into production readiness.

- [X] T024 [P] Update `specs/001-ec2-bitbucket-identity-poc/quickstart.md` with the final paths, prerequisites, commands, expected clone/fetch and denial results, four-hour containment check, and cleanup procedure.
- [ ] T025 Review `.gitignore`, `infra/terraform/`, `proxy/`, `scripts/`, Terraform state/plans, NGINX runtime files, and logs for committed or exposed token/private-key material using checks that do not print secret values; record the check in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.
- [ ] T026 Complete `specs/001-ec2-bitbucket-identity-poc/poc-results.md` with configuration identifiers, test results, token location/lifetime, limitations, active-session behavior, and cleanup status; update `.specify/assessments/bb-proxy/decision.md` with the measured POC outcome while keeping production selection deferred.
- [ ] T027 Run the full `quickstart.md` validation from a clean test state, repeat `terraform fmt` and `terraform validate` for `infra/terraform/`, and reconcile any unmet spec criteria in `specs/001-ec2-bitbucket-identity-poc/poc-results.md`.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies; T001-T003 can start immediately and run in parallel.
- **Foundational (Phase 2)**: Depends on Setup. T004 network rules and T005 IAM roles can run in parallel after T002; T006 depends on both; T007 validates and reviews the complete Terraform plan.
- **User Story 1 (Phase 3)**: Depends on the approved infrastructure baseline. T010-T011 and T008 can be authored in parallel; T012 depends on T005 and T011; T013 depends on T010-T011; T014 depends on the infrastructure and client/proxy setup.
- **User Story 2 (Phase 4)**: Depends on the working mTLS path from US1; boundary tests precede the repository-route restriction, then run against the updated proxy.
- **User Story 3 (Phase 5)**: Depends on US1 access and US2's restricted proxy route; containment test definition can be prepared before CRL enforcement.
- **User Story 4 (Phase 6)**: Depends on all desired behavior tests; it verifies a repeatable apply/destroy cycle and credential cleanup.
- **Polish (Phase 7)**: Depends on all POC stories and cleanup.

### User Story Dependencies

- **US1 (P1)**: Starts after Phase 2; delivers the MVP clone/fetch and token-isolation path.
- **US2 (P1)**: Follows US1 because it tightens the same NGINX route and tests access boundaries.
- **US3 (P2)**: Follows US1/US2 because revocation is meaningful only after the trusted identity and repository route work.
- **US4 (P2)**: Final lifecycle phase after behavior tests; validates repeatable provisioning and cleanup.

### Parallel Opportunities

- Setup tasks T001-T003 operate on distinct files and can run in parallel.
- Foundational T004 and T005 operate on network and IAM files respectively and can run in parallel.
- In US1, certificate generation (T010), smoke-test authoring (T008), and the NGINX template (T011) can be developed concurrently after the base resource inputs are fixed; bootstrap and client setup then depend on these outputs.
- In US2, the test script (T015) can be authored while the NGINX allowlist change (T016) is prepared; execution waits for both.
- In US3, containment test authoring (T018) can proceed independently from CRL/reload implementation (T019).
- Do not parallelize tasks that edit the same NGINX template, bootstrap script, Terraform file, or POC results record.

## Parallel Examples

### Setup

```text
T001: Pin Terraform/AWS provider versions in infra/terraform/versions.tf
T002: Define Terraform inputs/outputs in infra/terraform/variables.tf and outputs.tf
T003: Add secret/plan ignores and create specs/001-ec2-bitbucket-identity-poc/poc-results.md
```

### User Story 1

```text
T008: Author smoke checks in scripts/test-poc.sh
T010: Create test certificate helper in scripts/generate-test-certs.sh
T011: Create NGINX mTLS/upstream-header template in proxy/nginx.conf.tmpl
```

### User Story 3

```text
T018: Author containment measurement in scripts/test-containment.sh
T019: Add CRL verification/reload behavior to proxy/nginx.conf.tmpl and scripts/bootstrap-proxy.sh
```

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Setup and Foundational phases, including reviewed Terraform plan and two-instance provisioning.
2. Complete US1: mTLS client setup, proxy-side token retrieval/header injection, clone/fetch, and token-isolation checks.
3. Stop and validate US1 independently against SC-001 and SC-002; do not claim production credential elimination if the proxy retains a long-lived token.
4. Continue to US2/US3 only after US1 works and its limitations are recorded.

### Incremental Delivery

1. Setup + Foundation: two-instance environment, network, and IAM boundary.
2. US1: authenticated clone/fetch with no Bitbucket token accessible to the workload.
3. US2: untrusted certificate and unauthorized repository denial.
4. US3: four-hour new-request containment measurement and active-session observations.
5. US4: repeatable provisioning and cleanup; then finalize POC results and limitations.

### Dependencies and Constraints

- Before applying Terraform, an operator must supply an approved VPC/subnet route, AMI ID, Bitbucket Data Center host/version, non-production repository, SSM parameter reference, KMS key reference, and approved SSH source.
- The Bitbucket token value and private keys must not be Terraform-managed values or command-line arguments; the test token is provisioned/revoked separately.
- All tests use non-production resources. Azure, production rollout, push, Git LFS, submodules, redirects, load, performance, scaling, and resilience are out of scope.