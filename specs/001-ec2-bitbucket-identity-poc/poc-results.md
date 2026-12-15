# POC Results: AWS EC2 Bitbucket Identity

## Environment Record

- **Run date**: 2026-12-15 (smoke tests and new-access containment)
- **AWS region**: us-east-1
- **AMI ID**: pending
- **Instance type**: pending
- **Git version**: pending
- **NGINX version**: pending
- **Bitbucket Data Center version**: pending
- **Test repository identifier**: pending
- **Bitbucket token scope and expiry**: pending; do not record the token value
- **Terraform state backend identifier**: `bb-proxy-poc-terraform-state-263996565334-us-east-1`; do not record credentials

## Results

| Test | Expected outcome | Observed outcome | Status |
|---|---|---|---|
| Clone approved repository | Success, 3/3 attempts | Operator reports smoke tests completed successfully; trusted clone explicitly confirmed | Pass (operator-reported) |
| Fetch approved repository | Success, 3/3 attempts | Operator reports smoke tests completed without additional issues | Pass (operator-reported) |
| Read token from workload role | Denied | Operator reports denied-SSM smoke check completed without additional issues | Pass (operator-reported) |
| Untrusted client certificate | Rejected before upstream request | HTTP 400; NGINX logged client certificate verification error (3: unable to get certificate CRL) at 11:56:30. Certificate rejected during HTTP request processing; no independent upstream trace collected | Rejection confirmed; strict TLS-handshake criterion unmet; automated test failed |
| Out-of-scope repository | Denied, 3/3 attempts | Authorization-denial check passed before the untrusted-client check failed; operator reports smoke tests completed | Pass (operator-reported) |
| New access after breach detection | Denied within 4 hours | Detection marker 2026-12-15T12:06:41Z; fresh Git request rejected at 12:11:27 with NGINX certificate verification error (23: certificate revoked). Elapsed time: 286 seconds (4 minutes 46 seconds), treating the proxy log timestamp as UTC | Pass (operator-provided evidence; timestamp assumption noted) |
| Active session after revocation | Outcome and duration recorded | Pending | Pending |
| Cleanup | POC resources and credentials accounted for | Pending | Pending |

## Credential Exposure Review

- **Token location(s)**: SSM SecureString and proxy-injected Bearer authorization, per POC design; no token values recorded
- **Long-lived credential remains at proxy or elsewhere**: Disposable Bitbucket token remains in use pending revocation and cleanup; inventory not independently verified
- **Token present on Git workload**: No token configured or disclosure reported during smoke tests; workload SSM retrieval reported denied
- **Token present in logs, output, Terraform state/plan, or tracked files**: No disclosure reported during smoke tests; independent runtime/state audit not recorded

## Limitations and Decisions

- Smoke tests completed per operator report; no additional issues reported. Raw per-attempt results were not supplied.
- NGINX returned HTTP 400 for the untrusted certificate rather than terminating the TLS handshake. The boundary script exited 1 because Git's error did not contain its expected certificate/TLS/SSL text. Do not treat a generic HTTP 400 as proof of certificate rejection; the correlated NGINX verification error provides that evidence here.
- The untrusted-client CRL error (3) does not demonstrate certificate revocation. Trusted clone still succeeded before revocation. The later containment request explicitly logged error 23 (certificate revoked), confirming revocation enforcement for new access.
- The quickstart's strict TLS-handshake failure and absence-of-access-log-entry criterion remains unmet. No independent evidence of upstream forwarding or its absence was collected.
- NGINX certificate verification errors became visible after temporarily increasing the runtime error-log level from warn to info; bootstrap restores the template's warn level.
- The containment script initially failed SSH authentication during CRL transfer after locally revoking the client certificate. The operator manually transferred the generated CRL and successfully validated/reloaded NGINX, then observed rejection of a fresh Git request. The 286-second measurement includes this recovery and uses the original detection marker; it is not an automated-script pass.
- Containment timing assumes the proxy log uses UTC and the operator/proxy clocks are synchronized; timezone and clock synchronization were not independently verified.
- The containment script's certificate/TLS/SSL text check has the same HTTP 400 mismatch as the boundary script; do not infer an automated pass from the manual revocation evidence.
- Active-session behavior and cleanup have not been reported. These results do not establish production readiness.

## Cleanup Status

- New-access containment completed and the client certificate revoked; active-session behavior remains unmeasured. Cleanup remains pending: Bitbucket token revocation, infrastructure removal, and local/runtime credential removal have not been reported.

## Predeployment Validation

The following records describe earlier local checks, not the current deployed environment. The operator has since exercised the deployed POC; deployment details and independent validation outputs remain unrecorded.

- **Terraform**: `terraform fmt -check -recursive` and `terraform validate` passed locally. No AWS plan or apply was run because the protected backend configuration, deployment variables, and AWS plan approval are environment-specific.
- **Shell**: `bash -n` passed for all POC scripts.
- **Certificates**: A temporary local CA/client/server certificate and CRL were generated; chain verification and revoked-client CRL verification passed. Temporary key material was removed after the check.
- **NGINX template**: Environment substitution with dummy non-secret values preserved mTLS, upstream Bearer-header injection, Host/SNI, and upstream redirect-denial directives. `nginx -t` remains pending on the proxy instance because NGINX is not installed in the development container.
- **Secret review**: No credential literals were found in implementation/configuration/docs. Local tfvars and backend config contain placeholders; no Terraform plan/state, `.poc` certificate directory, or proxy runtime files exist yet. Runtime/state/log inspection remains pending deployment.