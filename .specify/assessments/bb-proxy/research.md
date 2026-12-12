# Idea Research: Authenticated Git proxy with mTLS

- **Slug**: bb-proxy
- **Created**: 2026-12-12
- **Evidence confidence (overall)**: low

## Users & Demand

- The intake identifies EC2 workloads as the proposed users, but provides no named requester, support ticket, interview, usage data, or adoption signal. Demand strength is therefore unknown. [source: `.specify/assessments/bb-proxy/intake.md`] (confidence: high)
- Which workloads, teams, and Bitbucket repositories are affected remains unspecified. [source: `.specify/assessments/bb-proxy/intake.md`] (confidence: high)

## Prior Art

- The proposal names NGINX, AWS Application Load Balancer, and Cloudflare Access as components with client-certificate capabilities, while noting that authorization and upstream credential handling are not established by mTLS alone. These claims are present in the source note but were not independently verified. [source: `notes/INTENT.md`; unverified references listed under Sources] (confidence: low)
- No other assessment, decision, or implementation related to this idea was present in the local `.specify/assessments/` directory; the only assessment found is this idea's intake. [source: local `.specify/assessments/` directory] (confidence: high)
- No history of earlier internal attempts or their outcomes is available in the material reviewed. [source: local workspace materials reviewed] (confidence: high)

## Market & Context

- The materials reviewed do not describe the current access method, alternatives in use, or the operational cost of doing nothing; these are not established. [source: `notes/INTENT.md` and `.specify/assessments/bb-proxy/intake.md`] (confidence: high)
- No independent competitor or market evidence was collected. The external references in the source note were not fetched under the URL policy; see Sources. [source: URL policy applied to links in `notes/INTENT.md`] (confidence: high)

## Data & Constraints

- No workload counts, repository counts, request volumes, latency targets, or incident metrics are provided. [source: `notes/INTENT.md` and `.specify/assessments/bb-proxy/intake.md`] (confidence: high)
- The source note identifies instance type, AMI, and Git/TLS/key-provider compatibility as items to verify for NitroTPM-backed keys; no supported configuration or test result is included. [source: `notes/INTENT.md`] (confidence: high)
- The Bitbucket product, credential type, certificate lifecycle, and required submodule or Git LFS traffic are unresolved in the intake. [source: `.specify/assessments/bb-proxy/intake.md`] (confidence: high)
- The source note raises authorization, revocation, session termination, redirects, direct-access bypass, and read-only Git behavior as test concerns; their behavior in the intended environment is not evidenced. [source: `notes/INTENT.md`] (confidence: high)

## Evidence Against the Idea

- There is no documented demand signal or quantified cost of the current approach, so the materials do not establish that the problem is sufficiently frequent or costly to justify further work. [source: `notes/INTENT.md` and `.specify/assessments/bb-proxy/intake.md`] (confidence: high)
- The source note itself lists unresolved integration and containment questions, including TPM-backed key compatibility, repository-specific authorization, credential provisioning, revocation, and session termination. No test results or operational evidence are supplied to reduce these uncertainties. [source: `notes/INTENT.md`] (confidence: high)
- The proposal notes that control of a live workload could still permit use of its key through the proxy, and that proxy compromise or upstream credential leakage requires separate response. These are risks raised by the proposal, not independently validated findings. [source: `notes/INTENT.md`] (confidence: low)

## Gaps & Open Questions

- [NEEDS CLARIFICATION: Who experiences the current problem, and what request, incident, or operational evidence indicates demand?]
- [NEEDS CLARIFICATION: Which EC2 workloads, teams, repositories, Bitbucket product, and upstream credential are in scope?]
- [NEEDS CLARIFICATION: What current access pattern and alternatives are used, and what is the cost or risk of doing nothing?]
- [NEEDS CLARIFICATION: Which instance types, AMIs, and Git/TLS/key-provider versions are required, and is there verified NitroTPM-backed key support for them?]
- [NEEDS CLARIFICATION: What are the required certificate issuance, renewal, revocation, authorization, and active-session termination behaviors?]
- [NEEDS CLARIFICATION: What traffic volume, latency, availability, audit, and compliance requirements apply?]
- [NEEDS CLARIFICATION: Are submodules and Git LFS needed, and what upstream redirects or direct-access paths must be supported or blocked?]
- [NEEDS CLARIFICATION: Which external technical claims should be validated against current vendor documentation? The supplied links were not fetched under the required URL policy.]

## Sources

- `notes/INTENT.md` (host: local workspace, policy: local-source)
- `.specify/assessments/bb-proxy/intake.md` (host: local workspace, policy: local-source)
- `.specify/assessments/` (host: local workspace, policy: local inspection)
- https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/nitrotpm.html (host: docs.aws.amazon.com, policy: auto-refused: host not on safe list; fetch mechanism cannot validate connected peer)
- https://nginx.org/en/docs/http/ngx_http_ssl_module.html (host: nginx.org, policy: auto-refused: host not on safe list; fetch mechanism cannot validate connected peer)
- https://nginx.org/en/docs/http/ngx_http_proxy_module.html (host: nginx.org, policy: auto-refused: host not on safe list; fetch mechanism cannot validate connected peer)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/mutual-authentication.html (host: docs.aws.amazon.com, policy: auto-refused: host not on safe list; fetch mechanism cannot validate connected peer)
- https://developers.cloudflare.com/cloudflare-one/access-controls/service-credentials/mutual-tls-authentication/ (host: developers.cloudflare.com, policy: auto-refused: host not on safe list; fetch mechanism cannot validate connected peer)