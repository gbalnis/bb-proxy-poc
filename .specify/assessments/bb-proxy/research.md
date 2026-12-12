# Idea Research: Authenticated Git proxy with mTLS

- **Slug**: bb-proxy
- **Created**: 2026-12-12
- **Evidence confidence (overall)**: low

## Users & Demand

- The user reports that development teams and security engineering are affected, and states a goal of eliminating long-lived Bitbucket access tokens to improve containment after a security breach. This is stated demand, not independently corroborated user research or observed behavior; no tickets, interviews, incident records, or usage data were supplied. [source: user-provided clarification, 2026-12-12] (confidence: high)
- The user reports unassisted machine-to-machine access from CI/CD workloads in AWS and Azure. This expands the initially described EC2 scope; exact workload types, teams, and repositories remain unspecified. [source: user-provided clarification, 2026-12-12; `.specify/assessments/bb-proxy/intake.md`] (confidence: high)

## Prior Art

- The proposal names NGINX, AWS Application Load Balancer, and Cloudflare Access as components with client-certificate capabilities, while noting that authorization and upstream credential handling are not established by mTLS alone. These claims are present in the source note but were not independently verified. [source: `notes/INTENT.md`; unverified references listed under Sources] (confidence: low)
- No other assessment, decision, or implementation related to this idea was present in the local `.specify/assessments/` directory; the only assessment found is this idea's intake. [source: local `.specify/assessments/` directory] (confidence: high)
- No history of earlier internal attempts or their outcomes is available in the material reviewed. [source: local workspace materials reviewed] (confidence: high)

## Market & Context

- The materials reviewed do not describe the current access method, alternatives in use, or the operational cost of doing nothing; these are not established. [source: `notes/INTENT.md` and `.specify/assessments/bb-proxy/intake.md`] (confidence: high)
- No independent competitor or market evidence was collected. The external references in the source note were not fetched under the URL policy; see Sources. [source: URL policy applied to links in `notes/INTENT.md`] (confidence: high)

## Data & Constraints

- The user reports that long-lived Bitbucket access tokens are currently used. Token lifetime, scope, storage location, number of tokens, affected repositories, and rotation or revocation procedures were not provided. [source: user-provided clarification, 2026-12-12] (confidence: high)
- The user reports standard-issue AWS Linux and no required toolchain versions. Exact AMI, Git, TLS, and key-provider versions are unknown, and it is unclear whether this description applies to the Azure CI/CD workloads as well. [source: user-provided clarification, 2026-12-12] (confidence: high)
- No workload counts, repository counts, request volumes, latency targets, or incident metrics are provided. [source: `notes/INTENT.md`, `.specify/assessments/bb-proxy/intake.md`, and user-provided clarification, 2026-12-12] (confidence: high)
- The source note identifies instance type, AMI, and Git/TLS/key-provider compatibility as items to verify for NitroTPM-backed keys; no supported configuration or test result is included. [source: `notes/INTENT.md`] (confidence: high)
- The Bitbucket product, credential type, certificate lifecycle, and required submodule or Git LFS traffic are unresolved in the intake. [source: `.specify/assessments/bb-proxy/intake.md`] (confidence: high)
- The source note raises authorization, revocation, session termination, redirects, direct-access bypass, and read-only Git behavior as test concerns; their behavior in the intended environment is not evidenced. [source: `notes/INTENT.md`] (confidence: high)

## Evidence Against the Idea

- The user states a containment motivation and current use of long-lived tokens, but provides no breach history, token inventory, token scopes/lifetimes, or measured exposure and response impact. The frequency and cost of the problem therefore remain unquantified. [source: user-provided clarification, 2026-12-12] (confidence: high)
- The source note itself lists unresolved integration and containment questions, including TPM-backed key compatibility, repository-specific authorization, credential provisioning, revocation, and session termination. No test results or operational evidence are supplied to reduce these uncertainties. [source: `notes/INTENT.md`] (confidence: high)
- The proposal notes that control of a live workload could still permit use of its key through the proxy, and that proxy compromise or upstream credential leakage requires separate response. These are risks raised by the proposal, not independently validated findings. [source: `notes/INTENT.md`] (confidence: low)

## Gaps & Open Questions

- [NEEDS CLARIFICATION: Which AWS and Azure CI/CD workload types, teams, and Bitbucket repositories are in scope, and which systems specifically use the reported AWS Linux environment?]
- [NEEDS CLARIFICATION: What Bitbucket product is in use, and what are the current token types, scopes, lifetimes, storage locations, and rotation/revocation procedures?]
- [NEEDS CLARIFICATION: What breach scenario or incident motivates containment, and what is the current time and process for revoking credentials after a breach?]
- [NEEDS CLARIFICATION: What evidence is available to corroborate demand and quantify token exposure or containment impact, such as incidents, support requests, audit findings, or a token inventory?]
- [NEEDS CLARIFICATION: What current alternatives are used, and what is the operational cost or risk of doing nothing?]
- [NEEDS CLARIFICATION: Which instance types, AMIs, and Git/TLS/key-provider versions are required, and is there verified NitroTPM-backed key support for them?]
- [NEEDS CLARIFICATION: What are the required certificate issuance, renewal, revocation, authorization, and active-session termination behaviors?]
- [NEEDS CLARIFICATION: What AWS/Azure workload volumes, latency, availability, audit, and compliance requirements apply?]
- [NEEDS CLARIFICATION: Are submodules and Git LFS needed, and what upstream redirects or direct-access paths must be supported or blocked?]
- [NEEDS CLARIFICATION: Which external technical claims should be validated against current vendor documentation? The supplied links were not fetched under the required URL policy.]

## Sources

- `notes/INTENT.md` (host: local workspace, policy: local-source)
- `.specify/assessments/bb-proxy/intake.md` (host: local workspace, policy: local-source)
- User-provided clarification in conversation (host: user statement, policy: user-provided; received 2026-12-12)
- `.specify/assessments/` (host: local workspace, policy: local inspection)
- https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/nitrotpm.html (host: docs.aws.amazon.com, policy: auto-refused: host not on safe list; fetch mechanism cannot validate connected peer)
- https://nginx.org/en/docs/http/ngx_http_ssl_module.html (host: nginx.org, policy: auto-refused: host not on safe list; fetch mechanism cannot validate connected peer)
- https://nginx.org/en/docs/http/ngx_http_proxy_module.html (host: nginx.org, policy: auto-refused: host not on safe list; fetch mechanism cannot validate connected peer)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/mutual-authentication.html (host: docs.aws.amazon.com, policy: auto-refused: host not on safe list; fetch mechanism cannot validate connected peer)
- https://developers.cloudflare.com/cloudflare-one/access-controls/service-credentials/mutual-tls-authentication/ (host: developers.cloudflare.com, policy: auto-refused: host not on safe list; fetch mechanism cannot validate connected peer)