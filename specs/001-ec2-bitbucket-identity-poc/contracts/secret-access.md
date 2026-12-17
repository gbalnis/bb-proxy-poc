# Secret Access Contract

## Bitbucket Token in SSM Parameter Store

- Store only an approved disposable non-production repository token as an SSM `SecureString`.
- Provision the secret value outside Terraform-managed inputs and state. Terraform may reference the parameter name/ARN but MUST NOT manage or output its value.
- The proxy EC2 instance profile may call the exact parameter retrieval action required by bootstrap and decrypt only the relevant KMS key as necessary.
- The Git workload instance profile MUST NOT have SSM parameter retrieval permission or KMS decrypt permission for the upstream token.
- Avoid broad `GetParametersByPath` access; use one exact named parameter with least privilege.
- Bootstrap MUST avoid printing the value. It renders a root-owned ephemeral NGINX include under `/run`; the value is excluded from process arguments, logs, tracked files, Terraform state, and client responses.
- The POC token is revoked at Bitbucket after testing. SSM cleanup and credential revocation are both recorded.

## Verification

- From the proxy role, confirm retrieval using a check that emits only the parameter name/type or exit status, never the decrypted value.
- From the Git workload role, attempt retrieval with output redirected away; success is a POC failure, and the token value MUST NOT be printed during the test.
- Review IAM policy, KMS access, Terraform state, plan, user data, proxy files, process arguments, and logs for unintended token exposure.

## Constraint Note

The project constitution designates SSM as the secret store. AWS documentation recommends Secrets Manager for credentials and notes that Parameter Store does not perform secret rotation. This POC follows the project constraint with a disposable token and explicit manual revocation; it does not establish that SSM is the best production secret lifecycle service.