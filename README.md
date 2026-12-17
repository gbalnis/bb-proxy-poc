![Static Badge](https://img.shields.io/badge/Made%20with%20%E2%9D%A4%EF%B8%8F%20in-Switzerland-red)

# AWS EC2 to Bitbucket Identity POC

This repository contains a proof of concept for letting an EC2-hosted Git workload access an approved Bitbucket Data Center repository through a separate NGINX proxy.

The workload authenticates to NGINX with a mutual-TLS client certificate. NGINX verifies the certificate and repository path, then injects a Bitbucket HTTP access token into the upstream request. The Git workload does not receive or store the Bitbucket token.

> POC only: this is not a production architecture or a claim of NitroTPM key non-exportability.

## Architecture

- A Linux EC2 Git workload performs clone and fetch operations.
- A separate Linux EC2 instance runs NGINX with mutual-TLS verification.
- The NGINX proxy retrieves a disposable `SecureString` from AWS SSM.
- NGINX adds the Bitbucket Bearer header only to approved upstream requests.
- Direct workload access to the Bitbucket origin and SSM token retrieval are denied.

## Repository Layout

- `infra/terraform/` - AWS infrastructure for the POC.
- `proxy/nginx.conf.tmpl` - NGINX mTLS and upstream authorization template.
- `scripts/` - provisioning, test, containment, and cleanup scripts.
- `specs/001-ec2-bitbucket-identity-poc/` - feature specification, plan, evidence record, contracts, and quickstart.
- `keys/` - local EC2 SSH key pair used for operator access; private key material must remain protected.
- `notes/INTENT.md` - original POC decision context.

## What We Tested

The deployed POC was tested with AWS EC2, Amazon Linux, NGINX, Git, a local POC certificate authority, and Bitbucket Data Center 10.5.4.

Verified or operator-reported outcomes:

- Trusted clone and fetch through the proxy succeeded.
- The workload's attempt to retrieve the named SSM token was denied.
- A trusted client was denied access to an out-of-scope repository.
- An untrusted client certificate was rejected before an upstream Git request.
- NGINX logged a certificate-revocation error after the test certificate was revoked and the updated CRL was loaded.
- A fresh Git request was denied within 4 minutes 46 seconds of the recorded breach-detection marker, which is within the four-hour target.
- The disposable Bitbucket token was revoked, POC infrastructure was removed, and local/runtime credential material was removed.

The untrusted-certificate check also produced HTTP 400 behavior in Git rather than the TLS-handshake failure text expected by the boundary script. NGINX's verification log corroborated rejection, but the automated script's strict TLS text check did not pass.

## Important Limitations

- Clone and fetch were in scope. Push, Git LFS, submodules, redirects, and broad Bitbucket interactions were not validated.
- Active-session survival after certificate revocation was not measured. A fresh fetch creates new connections and does not test an existing session.
- Raw repeat-attempt evidence was not supplied for every smoke test.
- Proxy and operator clock synchronization was not independently verified.
- The POC does not establish NitroTPM non-exportability or production readiness.
- The POC demonstrates one workload can hold a live client identity that can issue authorized requests. It does not protect against an attacker who controls the live workload while the certificate remains usable.

Full evidence and caveats are recorded in [`specs/001-ec2-bitbucket-identity-poc/poc-results.md`](specs/001-ec2-bitbucket-identity-poc/poc-results.md).

## Running the POC

The operator procedure is documented in [`specs/001-ec2-bitbucket-identity-poc/quickstart.md`](specs/001-ec2-bitbucket-identity-poc/quickstart.md).

Before deployment:

1. Create an ignored `infra/terraform/terraform.tfvars` with approved infrastructure values.
2. Create an ignored `infra/terraform/backend.hcl` for the protected Terraform state backend.
3. Provision a disposable repository-scoped Bitbucket token in SSM outside Terraform state.
4. Review and apply the Terraform plan.
5. Generate POC certificates locally and install them only on the approved instances.
6. Run the smoke, boundary, containment, and cleanup tests.

Never place Bitbucket tokens, AWS credentials, private keys, Terraform state, or generated plans in tracked documentation or source control.

## Cleanup

The cleanup procedure revokes the disposable Bitbucket token, removes the POC infrastructure, and verifies tagged resources and local certificates. Follow [`scripts/cleanup-poc.sh`](scripts/cleanup-poc.sh) and [`scripts/test-cleanup.sh`](scripts/test-cleanup.sh) from the repository root.
