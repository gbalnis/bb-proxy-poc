# Data Model: AWS EC2 Bitbucket Identity PoC

This POC has no application database. The model describes the identities, access grant, and test evidence that must remain distinct during the experiment.

## Entities

### Git Workload

- **Instance identifier**: EC2 instance running Linux and the Git CLI.
- **Instance role**: May access only resources needed by the workload; MUST NOT retrieve or decrypt the Bitbucket token.
- **Client certificate reference**: Certificate used for mTLS to the proxy; its private key is test-only and is not the Bitbucket token.
- **Repository working copy**: Temporary clone used for smoke tests; removed during cleanup.

### NGINX Proxy

- **Instance identifier**: Separate Linux EC2 instance running NGINX.
- **Server certificate**: Certificate presented to the Git workload and validated by the Git client.
- **Trusted client CA**: Test CA used to validate the workload's client certificate.
- **Instance role**: May retrieve only the named SSM token parameter and decrypt it as required.
- **Runtime include**: Root-owned ephemeral NGINX configuration containing the upstream authorization value while the proxy runs; not stored in Terraform state or version control.

### Client Certificate

- **Subject/fingerprint/serial**: Identifies the single POC client certificate without recording its private key.
- **Issuer**: POC-only CA trusted by the proxy.
- **Validity interval**: Start and expiry time recorded for the test.
- **Status**: `issued`, `trusted`, `revoked`, or `expired`.
- **Lifecycle**: `issued -> trusted -> revoked|expired`; an untrusted or revoked certificate must not establish an accepted Git request.

### Bitbucket Repository Grant

- **Bitbucket Data Center version**: Observed version of the approved non-production target.
- **Project/repository identifier**: Approved resource used for the test.
- **Allowed operations**: Clone and fetch only.
- **Token scope**: Repository-read permission for the chosen repository; no write permission.
- **Lifecycle**: `created -> available-to-proxy -> revoked`; no token value is stored in this model or in test reports.

### Upstream Token Reference

- **SSM parameter name/ARN**: Reference only; never the parameter value.
- **Parameter type**: `SecureString`.
- **Authorized principal**: Proxy instance role only.
- **Expiry/revocation details**: Recorded as metadata or operator notes; the secret itself is excluded.

### Access Test Record

- **Test identifier and timestamp**: Correlates a smoke or containment attempt.
- **Client certificate fingerprint/status**: Identifies the test identity without private material.
- **Operation**: `clone`, `fetch`, invalid-certificate attempt, unauthorized-repository attempt, or containment probe.
- **Repository target**: Approved or out-of-scope test repository identifier.
- **Outcome**: Success, denial, or failure category; include HTTP/TLS result where safely observable.
- **Timing**: Request start, breach-detection marker, first denial, and active-session observations.
- **Secret handling invariant**: Never store Authorization header values, token values, client/private keys, or decrypted SSM output.

## Relationships and Invariants

- One Git workload presents one client certificate to one proxy.
- The proxy trusts the POC CA, maps requests to the approved repository route, and uses the upstream token reference to retrieve the token.
- The Git workload has no permission to read the upstream token reference or decrypt its value.
- The upstream token's repository-read grant is narrower than or equal to the POC repository boundary.
- Test records reference secret identifiers only; they never contain secret values.
- A compromised live workload may still use a currently trusted client certificate. Token confidentiality and live-host request authority are distinct outcomes.