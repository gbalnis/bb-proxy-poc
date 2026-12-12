# Idea Intake: Authenticated Git proxy with mTLS

- **Slug**: bb-proxy
- **Created**: 2026-12-12
- **Source**: `notes/INTENT.md`
- **Type**: exploration

## Idea (as captured)

> “For Git over HTTPS, an EC2 workload could connect to a reverse proxy using mutual TLS (mTLS). The workload proves possession of a client private key; after authenticating and authorizing it, the proxy adds its own narrowly scoped Bitbucket credential to the upstream request. The Bitbucket credential stays at the proxy and is not issued to the workload. This does not depend on Bitbucket trusting an identity header: Bitbucket sees the proxy's credential.
>
> To make the client key harder to copy, it could be generated as non-exportable in EC2 NitroTPM. Verify support for the instance type and AMI, and for using the TPM-backed key with the installed Git, TLS, and key-provider stack. An ordinary private-key file remains copyable; mTLS alone does not make it non-exportable.
>
> Existing components: NGINX supports client-certificate verification and setting upstream request headers. It is a general-purpose reverse proxy, not a turnkey Bitbucket workload-identity solution: certificate-to-repository authorization, secure credential provisioning, and Git compatibility need configuration and testing. An AWS Application Load Balancer or Cloudflare Access can authenticate client certificates, but their mTLS features alone do not provide the upstream credential injection and authorization needed here.
>
> Containment and limits: A non-exportable key can make off-instance reuse harder, but an attacker controlling the live instance may still use the key to clone through the proxy. Block the compromised certificate or workload, stop certificate renewal or re-enrollment, and test whether active connections and sessions can be terminated. Certificate expiry alone is not immediate revocation. A compromised proxy or leaked upstream credential requires separate Bitbucket credential revocation; the proxy remains a high-value target.
>
> For a proof of concept, test clone and fetch through the proxy, repository-specific read-only authorization, certificate issuance and revocation, session termination, and upstream credential handling. Block direct Bitbucket access where appropriate and test for bypasses, redirects, and any required submodule or Git LFS traffic. Git uses POST requests for some read operations, so HTTP method alone is not a sufficient read-only policy.”

## Restated

The proposal is to explore a Git-over-HTTPS proxy that authenticates EC2 workloads with mTLS, authorizes repository access, and uses a proxy-held Bitbucket credential for upstream requests. It also raises the possibility of using NitroTPM-backed non-exportable client keys and identifies proof-of-concept behaviors to examine.

## Origin & Context

- **Raised by**: [NEEDS CLARIFICATION: who proposed the idea]
- **Trigger**: [NEEDS CLARIFICATION: what prompted the proposal]

## First-Glance Unknowns

- [NEEDS CLARIFICATION: Which EC2 workloads and Bitbucket repositories are in scope?]
- [NEEDS CLARIFICATION: What Bitbucket product and upstream credential type are involved?]
- [NEEDS CLARIFICATION: How should workload certificates be issued, renewed, revoked, and mapped to repository permissions?]
- [NEEDS CLARIFICATION: Which instance types, AMIs, and installed Git/TLS/key-provider stacks must support TPM-backed keys?]
- [NEEDS CLARIFICATION: Are submodules or Git LFS required, and how should redirects and direct Bitbucket access be handled?]
- [NEEDS CLARIFICATION: What session termination behavior and response time are required after a workload is blocked?]