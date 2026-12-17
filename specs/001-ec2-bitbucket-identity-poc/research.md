# Phase 0 Research: AWS EC2 Bitbucket Identity PoC

## Decision: Bitbucket token type and upstream authentication

- **Decision**: Use an approved non-production Bitbucket Data Center project- or repository-scoped HTTP access token with read-only repository permission. The proxy uses Bearer authentication on upstream HTTPS requests.
- **Rationale**: Atlassian documents Bearer authentication for project/repository HTTP access tokens and states that repository-read permission allows pull/clone. The documentation distinguishes this from user tokens, which are used as passwords with a username. A repository-scoped token is the narrowest suitable test credential for this one-repository POC.
- **Alternatives considered**: A user-scoped token with Basic authentication; a project-scoped token; an access token stored on the Git workload. User tokens are not the documented Bearer flow for this token type, a project-level grant may be broader than needed, and placing the token on the workload contradicts the POC requirement.
- **Compatibility check**: The fetched Atlassian page is the Bitbucket Data Center 11.0 documentation, while the actual test instance version is not yet known. Record the target version and confirm the same token/header behavior on that instance before the experiment. This is environment inventory, not an architecture decision.

## Decision: Client-to-proxy mTLS

- **Decision**: Require a client certificate at the NGINX HTTPS listener and verify it against a POC-only test CA. Configure Git to present the test client certificate/key and to validate the proxy certificate. Reject requests without a trusted certificate before forwarding them upstream.
- **Rationale**: NGINX documents `ssl_verify_client` and trusted client-CA configuration. Git documents `http.sslCert`, `http.sslKey`, and `http.sslCAInfo` for HTTPS. These are the exact mechanisms under test.
- **Alternatives considered**: Bearer token from Git client to NGINX (rejected because the client must not hold the Bitbucket token); optional certificate with a separate application verifier (unnecessary for this POC); NitroTPM-backed non-exportable client key (not required to prove the basic mTLS and token-isolation path, and not claimed as validated here).
- **Limitation**: The POC client private key is test-only and stored on the workload for Git's TLS client use. A compromised live workload may still use the key to make authorized requests. This POC tests prevention of Bitbucket-token extraction from the workload, not immunity to live-host use or NitroTPM non-exportability.

## Decision: NGINX upstream header injection

- **Decision**: NGINX replaces the upstream `Authorization` header with the proxy-held Bitbucket Bearer token for the approved repository route. It does not forward a client-supplied Authorization value, and it does not expose the injected value in the response or logs.
- **Rationale**: NGINX documents `proxy_set_header` for defining or replacing request headers sent upstream. The Bitbucket token documentation documents Bearer authentication for project/repository tokens.
- **Alternatives considered**: Git CLI `http.extraHeader` containing the Bitbucket token (rejected because it gives the token to the workload); user/password Basic authentication (not selected because the repository-scoped token Bearer flow is documented); generic path-forwarding without repository restriction (rejected because the POC grants access to one approved repository).

## Decision: SSM token isolation

- **Decision**: Store the disposable test token as an SSM Parameter Store `SecureString` outside Terraform-managed values/state. Attach a dedicated instance role to the proxy with permission to retrieve only the named parameter and decrypt it. The Git workload role receives no parameter-read or decrypt permission. Retrieve one exact parameter; do not use broad path retrieval.
- **Rationale**: AWS documents instance profiles as the mechanism for applications on EC2 to receive role credentials and documents per-operation IAM authorization for Parameter Store retrieval. AWS also warns that `GetParametersByPath` can expose descendants of an allowed path. The exact-parameter design reduces unintended secret exposure.
- **Alternatives considered**: Put the token in Terraform variables/resources (rejected because provider state can retain secret values); embed it in user data or a Git URL (rejected because it exposes credentials); allow both EC2 roles to read it (rejected because the client must not access the token).
- **Constraint and caveat**: The project constitution designates SSM as the secret store. AWS documentation recommends Secrets Manager for credentials and notes Parameter Store does not provide secret rotation. Follow the project constraint for this POC, use a disposable token, record manual revocation/rotation, and do not infer production suitability from the POC.
- **Proxy runtime handling**: Bootstrap retrieves the value through the proxy instance role and renders a root-owned, ephemeral NGINX include under `/run`; the token value is not part of Terraform state, tracked files, outputs, process arguments, or logs. It remains in proxy memory and a volatile runtime file while the proxy is operating, which is an explicit limitation to record.

## Decision: Repository scope and Git operation policy

- **Decision**: Restrict the test token and NGINX route to one approved non-production repository and test clone/fetch only. Do not authorize based solely on HTTP method; Git's smart HTTP flow uses multiple requests and read operations can use POST.
- **Rationale**: The spec requires clone/fetch and repository-boundary testing. The supplied intent notes that method alone is insufficient for read-only Git policy. A repository-read token provides an upstream permission boundary as well as a route boundary.
- **Alternatives considered**: Push, Git LFS, submodules, redirects, and multi-repository access (deferred; excluded by the current spec).

## Decision: Breach containment measurement

- **Decision**: Start the four-hour clock when the test breach is declared. Revoke the test client certificate at the proxy trust boundary, then repeatedly initiate fresh Git operations and record the first denial time. Separately record whether an already-established connection continues and for how long.
- **Rationale**: NGINX documents client-certificate verification and CRL support. The test focuses on new access denial; active-session behavior is recorded because identity revocation may not terminate an already-established connection.
- **Alternatives considered**: Waiting for certificate expiry only (not selected because it does not demonstrate response-time revocation); revoking the Bitbucket token (useful as a separate upstream containment action if the proxy token is exposed, but not a substitute for testing client-to-proxy containment).

## Environment and Repository Findings

- The repository has no existing Terraform, NGINX, Git integration, or test harness to extend. The plan therefore proposes a small feature-local layout. [source: read-only repository inspection]
- The target Bitbucket Data Center version, repository identifier, AWS network route, AMI ID, and package versions must be recorded before test execution. The spec already requires an approved non-production repository and records its version; these are setup inputs, not unresolved solution choices. [source: spec.md]

## Sources

- Atlassian, [Using HTTP access tokens in Bitbucket Data Center](https://confluence.atlassian.com/bitbucketserver/using-personal-access-tokens-939515499.html) (accessed 2026-12-12). Documents project/repository token permissions, expiry/revocation, Bearer authentication, and a known Git LFS issue.
- NGINX, [ngx_http_ssl_module](https://nginx.org/en/docs/http/ngx_http_ssl_module.html) (accessed 2026-12-12). Documents client-certificate verification and CRL support.
- NGINX, [ngx_http_proxy_module](https://nginx.org/en/docs/http/ngx_http_proxy_module.html) (accessed 2026-12-12). Documents upstream header definition/replacement with `proxy_set_header`.
- Git, [git-config](https://git-scm.com/docs/git-config) (accessed 2026-12-12). Documents HTTPS client certificate/key/CA configuration.
- AWS, [Managing access to Parameter Store parameters using IAM policies](https://docs.aws.amazon.com/systems-manager/latest/userguide/sysman-paramstore-access.html) (accessed 2026-12-12). Documents operation-specific IAM permissions and parameter-path access considerations.
- AWS, [Systems Manager Parameter Store](https://docs.aws.amazon.com/systems-manager/latest/userguide/systems-manager-parameter-store.html) (accessed 2026-12-12). Documents SecureString and recommends Secrets Manager for credentials; project policy nevertheless requires SSM for this POC.
- AWS, [IAM roles for Amazon EC2](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/iam-roles-for-amazon-ec2.html) (accessed 2026-12-12). Documents instance profiles and role-based application access without distributing long-term AWS credentials.
- Project, [constitution](../../../.specify/memory/constitution.md) and [specification](spec.md).