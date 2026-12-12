# Feature Specification: AWS EC2 Bitbucket Identity PoC

**Feature Branch**: `001-ec2-bitbucket-identity-poc`

**Created**: 2026-12-12

**Status**: Draft

**Input**: User description: Technical-feasibility POC from the bb-proxy decision handoff. Test the proposed workload-identity access path with one AWS EC2 Linux workload and Bitbucket Data Center; defer production rollout and long-term solution selection.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Use Git from an EC2 workload (Priority: P1)

A CI/CD workload operator wants a Git CLI on one Linux EC2 workload to clone and fetch from an approved Bitbucket Data Center test repository through a separate NGINX reverse-proxy EC2 instance. The client and proxy establish trust with mutual TLS; only the proxy can access the Bitbucket token and inject it into upstream request headers.

**Why this priority**: This is the core feasibility question. If the required Git interaction cannot work from the workload, the proposed path does not meet the POC objective.

**Independent Test**: From the Git workload, run clone and fetch through the mTLS-authenticated proxy and verify the proxy forwards the required Bitbucket authorization while the workload cannot retrieve the token.

**Acceptance Scenarios**:

1. **Given** the approved Git workload and proxy are available, **When** the Git CLI establishes mutual TLS and performs clone and fetch, **Then** both operations complete through the proxy and their outcomes are recorded.
2. **Given** the Bitbucket token is available to the proxy, **When** the workload attempts to read it from its local configuration or secret store, **Then** the attempt is denied and the token is not returned to the workload.
3. **Given** the proxy forwards an authorized request to Bitbucket Data Center, **When** the downstream response and relevant logs are inspected, **Then** the injected token is not disclosed to the Git workload or written to logs.
4. **Given** the proxy has retrieved the approved token, **When** it forwards a clone or fetch request upstream, **Then** the required authorization header is included only on the upstream request.

---

### User Story 2 - Verify repository access boundaries (Priority: P1)

A repository owner wants confidence that the test workload can access only its approved test repository and that an out-of-scope repository remains inaccessible.

**Why this priority**: Identity-based access is not useful for the POC if authentication succeeds but authorization is broader than intended.

**Independent Test**: Attempt clone and fetch through a trusted mTLS client for both the approved repository and a separate repository not granted to it; record all outcomes.

**Acceptance Scenarios**:

1. **Given** the client certificate is trusted and the requested repository is approved, **When** the client clones and fetches through the proxy, **Then** both operations succeed.
2. **Given** the client certificate is untrusted, **When** the client attempts a Git operation, **Then** the proxy rejects it before forwarding a request to Bitbucket Data Center.
3. **Given** the client certificate is trusted but the repository is outside the approved scope, **When** the client attempts clone or fetch, **Then** access is denied and no unauthorized repository content is returned.

---

### User Story 3 - Contain access after a simulated breach (Priority: P2)

A security responder wants to determine whether access from the test workload can be disabled within the agreed containment window after a simulated build-host compromise is detected.

**Why this priority**: The motivating security objective is to limit the usefulness of credentials after detection; identity must be tested for revocation and active-session behavior, not just initial authentication.

**Independent Test**: Establish test access, trigger the agreed containment action, then retry the agreed Git operation and observe whether new requests and any existing session are denied within the target time.

**Acceptance Scenarios**:

1. **Given** the test workload has working access, **When** the simulated breach is declared and the agreed containment action is applied, **Then** new access is denied within the maximum time agreed for SC-004.
2. **Given** an access session is active at the time containment begins, **When** the containment action is applied, **Then** the test records whether that session is terminated or remains usable and for how long.

---

### User Story 4 - Provision and clean up the test environment (Priority: P2)

A POC operator wants to create the isolated test environment repeatably and remove it when testing is complete.

**Why this priority**: The POC must be safe to run and leave no unintended test infrastructure behind.

**Independent Test**: Provision the approved test environment, verify the in-scope resources, then remove it and check that the POC resources are gone.

**Acceptance Scenarios**:

1. **Given** the POC has not been provisioned, **When** the operator uses the approved infrastructure-as-code workflow, **Then** the Git workload and NGINX proxy are created on separate EC2 instances and only in-scope test resources are created.
2. **Given** the POC test is complete, **When** the operator cleans up the environment, **Then** the POC resources are removed and cleanup status is recorded.

---

### Edge Cases

- The workload identity is invalid, expired, or revoked before a Git operation starts.
- The Bitbucket Data Center test service is unavailable or returns an authentication or authorization error.
- The Git workload EC2 instance is compromised while its client certificate remains usable; the POC must distinguish inability to extract the Bitbucket token from an attacker's possible ability to make authorized requests through the proxy from the live host.
- The proxy is compromised or its token is exposed; record that this requires separate response and is outside the claim that the Git workload cannot extract the token.
- The candidate path uses a long-lived Bitbucket credential outside the EC2 instance; record its location and lifetime, and do not claim that long-lived credentials were eliminated system-wide.
- Git redirects, submodules, Git LFS, write operations, or other HTTPS interactions are needed but were not included in the agreed POC scope.
- A request uses an HTTP method that does not alone identify whether its Git operation is read-only.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The POC MUST be limited to one AWS EC2 Linux workload and approved non-production Bitbucket Data Center test resources.
- **FR-002**: The Git workload MUST NOT be able to read, retrieve, or otherwise obtain the Bitbucket access token from local files, environment, instance identity permissions, or the secret store.
- **FR-003**: The Git CLI and proxy MUST establish a mutually authenticated TLS connection; the proxy MUST reject clients that do not present a trusted client certificate.
- **FR-004**: The reverse proxy MUST run on a separate Linux EC2 instance from the Git workload and MUST use NGINX.
- **FR-005**: The proxy MUST retrieve the Bitbucket access token under the project's secret-management policy and inject it into the upstream Bitbucket request headers; the token MUST NOT be forwarded to the Git client.
- **FR-006**: The POC MUST route the agreed Git-over-HTTPS operations through the authenticated proxy path.
- **FR-007**: The Git client MUST be able to perform clone and fetch against its approved test repository.
- **FR-008**: The POC MUST deny requests from an untrusted client certificate and deny access to a repository outside the approved scope.
- **FR-009**: Credentials MUST NOT be committed, hard-coded, exposed in outputs, returned to the Git client, or written to logs.
- **FR-010**: The POC MUST record whether a long-lived Bitbucket credential remains at the proxy or elsewhere; it MUST NOT represent moving the token as eliminating long-lived credentials system-wide.
- **FR-011**: The POC MUST test revocation or disabling of access after simulated breach detection and record time until new access is denied, plus the outcome for active sessions.
- **FR-012**: POC resources MUST be reproducibly provisioned and removed using the project's approved infrastructure-as-code workflow. Administrative access MUST follow the project's approved access policy.
- **FR-013**: The POC MUST record test criteria, observed results, limitations, and cleanup status so technical feasibility can be reviewed without implying production readiness.
- **FR-014**: The POC MUST test clone and fetch only. Push, Git LFS, submodules, redirects, and other Git-over-HTTPS interactions are excluded and MUST NOT be implied as validated.

### Key Entities

- **Test workload**: One AWS EC2 Linux instance running the CI/CD Git client and presenting the identity used for the POC.
- **Proxy**: A separate Linux EC2 instance running NGINX that verifies client certificates and forwards authorized Git requests to Bitbucket Data Center with its upstream authorization header.
- **Test repository**: An existing non-production Bitbucket Data Center repository approved by its owner, with explicitly bounded permissions. Record the repository identifier and Bitbucket Data Center version before testing.
- **Client certificate**: The certificate presented by the Git workload to establish mutual TLS with the proxy; its trust, rejection, and revocation behavior are evaluated by the POC.
- **Upstream credential**: The Bitbucket access token available to the proxy for upstream requests, including its scope, lifetime, storage location, and revocation method.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Clone and fetch each succeed in 3 out of 3 repeatable smoke-test attempts from the designated workload to the approved test repository.
- **SC-002**: Zero attempts by the Git workload to read the Bitbucket token from its local files, environment, instance permissions, or secret store succeed.
- **SC-003**: The workload is denied access in 3 out of 3 attempts to the designated out-of-scope test repository.
- **SC-004**: Following simulated breach detection, new access is denied within 4 hours. The test records the outcome and duration for active sessions separately; the four-hour criterion applies to new access requests.
- **SC-005**: The POC report records which agreed Git-over-HTTPS interactions passed, failed, or were excluded, along with known limitations and cleanup status.
- **SC-006**: No performance, load, scaling, or resilience target is required for this feasibility POC; any such test requires an explicit scope change.
- **SC-007**: In 3 out of 3 attempts, an untrusted client certificate is rejected before a Git request reaches Bitbucket Data Center.
- **SC-008**: The Bitbucket token is not present in the Git workload's responses or relevant logs; any long-lived credential held by the proxy is identified and reported separately.

## Assumptions

- The POC is for technical feasibility only. It does not choose the best long-term solution or authorize production rollout.
- The selected workload runs Linux on AWS EC2. A currently supported standard AWS Linux image is acceptable; exact instance type and image are selected for the POC and are not performance criteria.
- Platform, tooling, infrastructure-as-code, secret-management, and administrative-access constraints follow the project constitution.
- The proposed workload-to-proxy mutual TLS path and proxy-side Bitbucket token injection are the feasibility hypothesis. The POC may record that a capability or compatibility limit prevents success; it must not conceal that outcome by changing scope without approval.
- Test credentials and repositories are non-production and approved for this experiment. No production credential is used.
- The POC uses an existing non-production Bitbucket Data Center repository selected and approved before execution. Use an approved test credential with least privilege; do not use production credentials.
- The containment clock starts when the breach is detected. Success means new access requests are denied within four hours; active-session behavior is measured and reported separately.
- The POC is limited to clone and fetch. Push, Git LFS, submodules, redirects, and other Git-over-HTTPS interactions are not validated.
- The Git workload and NGINX proxy run on separate Linux EC2 instances. The Git workload can reach the proxy but cannot retrieve the Bitbucket token; only the proxy can retrieve it for upstream requests.
- A compromised Git workload may still issue authorized requests while its client certificate and proxy access remain usable. This POC tests token confidentiality from the workload, not immunity to use of the live workload identity.
- Performance, load, scaling, and resilience are out of scope unless one is necessary to answer the stated technical-feasibility question.