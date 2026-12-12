# Quickstart: AWS EC2 Bitbucket Identity PoC

This guide validates the POC only. Use approved non-production resources and disposable credentials. Never place token values in commands, shell history, Terraform input/state, Git configuration, logs, or this guide.

## Prerequisites

- An AWS account and region with an approved Terraform state backend and approved network path from the POC VPC to the Bitbucket Data Center test service.
- An existing non-production Bitbucket Data Center repository and a repository-scoped HTTP access token with read-only permission. Record the Bitbucket Data Center version and repository identifier.
- Create the local `infra/terraform/terraform.tfvars` file with the Bitbucket base URL and repository path; Git ignores `*.tfvars`. Do not force-add this file. It must not contain the access token or other secrets.
- An approved Linux AWS EC2 AMI, an operator identity permitted to apply the reviewed Terraform plan, and approved SSH access to the instances.
- A POC-only client CA, client certificate/key, and proxy server certificate/key. Keep private keys out of version control; the Git client certificate key is not the Bitbucket token.
- A disposable `SecureString` parameter provisioned in SSM outside Terraform state. Only the proxy instance role may retrieve it.
- Terraform, AWS CLI, Git CLI, and access to the project repository.

## Provision

1. Record the exact AMI ID, instance type, Git version, NGINX version, Bitbucket Data Center version, repository identifier, token scope/expiry, and network route in the POC record.
2. Format, validate, and review infrastructure changes before applying:

   ```sh
   terraform -chdir=infra/terraform fmt -check -recursive
   terraform -chdir=infra/terraform init
   terraform -chdir=infra/terraform validate
   terraform -chdir=infra/terraform plan -out=poc.tfplan
   ```

3. Review the plan for public exposure, broad IAM, secret values, and resources outside the two-instance scope. Apply only the reviewed plan:

   ```sh
   terraform -chdir=infra/terraform apply poc.tfplan
   ```

4. Confirm the Git workload and NGINX proxy are separate Linux EC2 instances. Confirm only the proxy role can retrieve/decrypt the named Bitbucket token and that the client reaches the proxy over HTTPS.
5. On the proxy, validate the rendered configuration and service status without printing secret contents:

   ```sh
   sudo nginx -t
   sudo systemctl status nginx --no-pager
   ```

## Smoke Tests

1. From the Git workload, run clone and fetch with the POC client certificate/key and proxy CA configured for HTTPS. Do not configure the Bitbucket token on the Git client.
2. Repeat each operation three times against the approved repository and record results.
3. Attempt clone/fetch against the designated out-of-scope repository; confirm access is denied.
4. Attempt a Git request with an untrusted client certificate; confirm TLS/client verification rejects it before any upstream Bitbucket request.
5. From the Git workload, attempt the named SSM parameter retrieval with output redirected to `/dev/null`; expect an access-denied result. If it succeeds, stop the test and treat token isolation as failed.
6. Confirm the proxy's upstream request succeeds with the proxy-injected Bearer token. Inspect response and logs for disclosure without displaying or copying any token value.

## Containment Test

1. Establish normal test access and record the start time when the simulated breach is declared.
2. Revoke the test client certificate at the proxy trust boundary and apply the approved NGINX trust/CRL update.
3. Initiate fresh clone/fetch requests at intervals and record the first denial. Pass criterion: new access is denied within four hours of detection.
4. Record whether any already-established connection remains usable and for how long. Active-session termination is reported separately from the four-hour new-request criterion.
5. Revoke the disposable Bitbucket token if the proxy credential is exposed or after the experiment completes.

## Cleanup and Evidence

- Remove all POC AWS resources through Terraform and record cleanup status.
- Revoke the disposable Bitbucket token and test client certificate; remove ephemeral runtime files and test working copies.
- Record smoke-test outcomes, access-denial results, token locations (references only), measured containment time, active-session behavior, limitations, and any failed criteria.
- Confirm Terraform state/plan are protected and contain no token value; do not commit runtime credentials, private keys, or generated plans.
- Do not infer production readiness, NitroTPM non-exportability, or suitability for Azure from this AWS-only POC.