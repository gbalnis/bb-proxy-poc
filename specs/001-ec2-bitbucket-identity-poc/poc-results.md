# POC Results: AWS EC2 Bitbucket Identity

## Environment Record

- **Run date**: pending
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
| Clone approved repository | Success, 3/3 attempts | Pending | Pending |
| Fetch approved repository | Success, 3/3 attempts | Pending | Pending |
| Read token from workload role | Denied | Pending | Pending |
| Untrusted client certificate | Rejected before upstream request | Pending | Pending |
| Out-of-scope repository | Denied, 3/3 attempts | Pending | Pending |
| New access after breach detection | Denied within 4 hours | Pending | Pending |
| Active session after revocation | Outcome and duration recorded | Pending | Pending |
| Cleanup | POC resources and credentials accounted for | Pending | Pending |

## Credential Exposure Review

- **Token location(s)**: pending; references only, never values
- **Long-lived credential remains at proxy or elsewhere**: pending
- **Token present on Git workload**: pending
- **Token present in logs, output, Terraform state/plan, or tracked files**: pending

## Limitations and Decisions

- Pending test execution.

## Cleanup Status

- Pending test execution.

## Predeployment Validation

- **Terraform**: `terraform fmt -check -recursive` and `terraform validate` passed locally. No AWS plan or apply was run because the protected backend configuration, deployment variables, and AWS plan approval are environment-specific.
- **Shell**: `bash -n` passed for all POC scripts.
- **Certificates**: A temporary local CA/client/server certificate and CRL were generated; chain verification and revoked-client CRL verification passed. Temporary key material was removed after the check.
- **NGINX template**: Environment substitution with dummy non-secret values preserved mTLS, upstream Bearer-header injection, Host/SNI, and upstream redirect-denial directives. `nginx -t` remains pending on the proxy instance because NGINX is not installed in the development container.
- **Secret review**: No credential literals were found in implementation/configuration/docs. Local tfvars and backend config contain placeholders; no Terraform plan/state, `.poc` certificate directory, or proxy runtime files exist yet. Runtime/state/log inspection remains pending deployment.