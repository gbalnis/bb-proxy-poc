# Quickstart: AWS EC2 Bitbucket Identity PoC

This guide validates the POC only. Use approved non-production resources and disposable credentials. Never place token values in commands, shell history, Terraform input/state, Git configuration, logs, or this guide.

## Prerequisites

- An AWS account and region with an approved Terraform state backend and approved network path from the POC VPC to the Bitbucket Data Center test service.
- An existing non-production Bitbucket Data Center repository and a repository-scoped HTTP access token with read-only permission. Record the Bitbucket Data Center version and repository identifier.
- Create the local `infra/terraform/terraform.tfvars` file with AWS region, VPC/subnet/admin CIDRs, approved package repository access and Bitbucket egress CIDRs, AMI ID, SSH key-pair name, Bitbucket base URL and repository path, and SSM parameter name/KMS key ARN. Git ignores `*.tfvars`; do not force-add this file. It must not contain the Bitbucket token or AWS credentials.
- An approved Linux AWS EC2 AMI, an operator identity permitted to apply the reviewed Terraform plan, and approved SSH access to the instances.
- A POC-only client CA, client certificate/key, and proxy server certificate/key. Keep private keys out of version control; the Git client certificate key is not the Bitbucket token.
- A disposable `SecureString` parameter provisioned in SSM outside Terraform state. Only the proxy instance role may retrieve it.
- A local `infra/terraform/backend.hcl` copied from `backend.hcl.example` and filled with the approved protected state bucket and region; the local backend file is ignored by Git.
- Terraform, AWS CLI, Git CLI, and access to the project repository.

## Local Configuration

Create `infra/terraform/terraform.tfvars` locally with all required Terraform input values. The Bitbucket base URL and repository path belong only in this ignored file; do not add them to tracked defaults or outputs. Include the approved `admin_cidr` and `proxy_egress_cidrs` so instance ingress and HTTPS egress are constrained. For an Amazon Linux 2023 S3 repository, set `package_repository_s3_bucket` to the regional repository bucket and `package_repository_cidrs` to an empty list; otherwise supply approved package repository CIDRs. The tfvars file contains no token value.

To adopt an existing POC VPC and subnet, set `existing_vpc_id`, `existing_subnet_id`, their matching CIDRs, and `subnet_availability_zone` in the local tfvars. Terraform will import both resources when the reviewed plan is applied, and will subsequently manage and destroy them during cleanup. Leave both IDs empty to create new resources instead.

After provisioning, set these non-secret operator-shell values from the local configuration and Terraform outputs. Do not copy actual environment values into tracked documentation:

```sh
AWS_REGION="<approved-region>"
SSM_PARAMETER_NAME="<disposable-token-parameter-name>"
BITBUCKET_BASE_URL="<https-origin-without-path>"
BITBUCKET_REPOSITORY_PATH="<approved-repository-path>"
OUT_OF_SCOPE_REPOSITORY_PATH="<different-repository-path>"
PROXY_PRIVATE_IP="$(terraform -chdir=infra/terraform output -raw proxy_private_ip)"
PROXY_PUBLIC_IP="$(terraform -chdir=infra/terraform output -raw proxy_public_ip)"
WORKLOAD_PUBLIC_IP="$(terraform -chdir=infra/terraform output -raw workload_public_ip)"
PROXY_SSH_TARGET="ec2-user@$PROXY_PUBLIC_IP"
WORKLOAD_SSH_TARGET="ec2-user@$WORKLOAD_PUBLIC_IP"
WORKLOAD_REPOSITORY_DIR="/home/ec2-user/bb-proxy-poc-repository"
```

## Provision

1. Record the exact AMI ID, instance type, Git version, NGINX version, Bitbucket Data Center version, repository identifier, token scope/expiry, and network route in the POC record.
2. Format, validate, and review infrastructure changes before applying:

   ```sh
   terraform -chdir=infra/terraform fmt -check -recursive
   test -e infra/terraform/backend.hcl || cp infra/terraform/backend.hcl.example infra/terraform/backend.hcl
   # Fill the local backend config with the approved state bucket and AWS region.
   terraform -chdir=infra/terraform init -backend-config=backend.hcl
   terraform -chdir=infra/terraform validate
   terraform -chdir=infra/terraform plan -out=poc.tfplan
   ```

3. Review the plan for public IP assignment, the administrator-only SSH CIDR, workload-to-proxy HTTPS, proxy-only Bitbucket egress, approved package access, proxy-only SSM/KMS permissions, secret values, and resources outside the POC scope. If adopting an existing VPC and subnet, verify that both are imported without replacement. When using the S3 package endpoint, verify its policy permits only reads from the approved repository bucket. Apply only the reviewed plan:

   ```sh
   terraform -chdir=infra/terraform apply poc.tfplan
   ```

4. Record the workload/proxy private and public IP outputs. Confirm the Git workload and NGINX proxy are separate Linux EC2 instances and only the proxy role can retrieve/decrypt the named Bitbucket token.
5. Generate POC certificates locally. The CA private key stays on the operator machine:

   ```sh
   proxy_ip="$(terraform -chdir=infra/terraform output -raw proxy_private_ip)"
   bash scripts/generate-test-certs.sh "$proxy_ip"
   ```

6. Copy only the proxy certificate/key, client CA certificate, and initial CRL to the proxy; copy the client certificate/key, untrusted test certificate/key, and CA certificate to the workload. Do not copy `ca.key` to either instance:

   ```sh
   ssh -i "$PWD/keys/bb-proxy-poc-ed25519" -o IdentitiesOnly=yes \
      "$PROXY_SSH_TARGET" 'mkdir -p /tmp/bb-proxy-poc-certs'
   scp -i "$PWD/keys/bb-proxy-poc-ed25519" -o IdentitiesOnly=yes \
      .poc/certs/proxy.crt .poc/certs/proxy.key \
      .poc/certs/ca.crt .poc/certs/client-ca.crl.pem \
      "$PROXY_SSH_TARGET:/tmp/bb-proxy-poc-certs/"
   ssh -i "$PWD/keys/bb-proxy-poc-ed25519" -o IdentitiesOnly=yes \
      "$WORKLOAD_SSH_TARGET" 'mkdir -p /tmp/bb-proxy-poc-client-certs'
   scp -i "$PWD/keys/bb-proxy-poc-ed25519" -o IdentitiesOnly=yes \
      .poc/certs/ca.crt .poc/certs/client.crt .poc/certs/client.key \
      .poc/certs/untrusted-client.crt .poc/certs/untrusted-client.key \
      "$WORKLOAD_SSH_TARGET:/tmp/bb-proxy-poc-client-certs/"
   ```

7. Copy `scripts/bootstrap-proxy.sh` and `proxy/nginx.conf.tmpl` to the proxy, then run bootstrap using values read from the ignored local tfvars file. The token value is not a command argument:

   ```sh
   scp -i "$PWD/keys/bb-proxy-poc-ed25519" -o IdentitiesOnly=yes \
      scripts/bootstrap-proxy.sh proxy/nginx.conf.tmpl "$PROXY_SSH_TARGET:/tmp/"
   ssh -i "$PWD/keys/bb-proxy-poc-ed25519" -o IdentitiesOnly=yes \
      "$PROXY_SSH_TARGET" "sudo env POC_NGINX_TEMPLATE=/tmp/nginx.conf.tmpl bash /tmp/bootstrap-proxy.sh '$AWS_REGION' '$SSM_PARAMETER_NAME' '$BITBUCKET_BASE_URL' '$BITBUCKET_REPOSITORY_PATH' /tmp/bb-proxy-poc-certs"
   ```

8. Copy the client setup and smoke-test scripts to the workload, configure Git's dedicated POC config, then run clone/fetch and the denied-SSM check:

   ```sh
   scp -i "$PWD/keys/bb-proxy-poc-ed25519" -o IdentitiesOnly=yes \
      scripts/setup-client.sh scripts/test-poc.sh scripts/test-access-boundaries.sh "$WORKLOAD_SSH_TARGET:/tmp/"
   ssh -i "$PWD/keys/bb-proxy-poc-ed25519" -o IdentitiesOnly=yes \
      "$WORKLOAD_SSH_TARGET" "bash /tmp/setup-client.sh '$PROXY_PRIVATE_IP' /tmp/bb-proxy-poc-client-certs"
   ssh -i "$PWD/keys/bb-proxy-poc-ed25519" -o IdentitiesOnly=yes \
      "$WORKLOAD_SSH_TARGET" "bash /tmp/test-poc.sh '$AWS_REGION' '$PROXY_PRIVATE_IP' '$BITBUCKET_REPOSITORY_PATH' '$SSM_PARAMETER_NAME'"
   ```

9. On the proxy, validate the rendered configuration and running NGINX process without printing secret contents:

   ```sh
   sudo nginx -t -c /run/nginx/poc/nginx.conf
   sudo pgrep -a nginx
   ```

## Smoke Tests

1. From the Git workload, run clone and fetch with the POC client certificate/key and proxy CA configured for HTTPS. Do not configure the Bitbucket token on the Git client.
2. Repeat each operation three times against the approved repository and record results.
3. Run the boundary checks on the workload:

   ```sh
   ssh -i "$PWD/keys/bb-proxy-poc-ed25519" -o IdentitiesOnly=yes \
      "$WORKLOAD_SSH_TARGET" "bash /tmp/test-access-boundaries.sh '$PROXY_PRIVATE_IP' '$OUT_OF_SCOPE_REPOSITORY_PATH'"
   ```

   Confirm the trusted client receives an authorization denial for the out-of-scope repository and the untrusted client fails during TLS.
4. Through approved SSH, inspect the proxy's error/access logs at the test timestamp: confirm the failed client-certificate handshake is logged and no corresponding HTTP access-log request exists. The safe access log records timestamp, URI, and status only; it omits query strings and Authorization headers.
5. From the Git workload, confirm the named SSM parameter retrieval is denied; `scripts/test-poc.sh` performs this check with output suppressed. If it succeeds, stop the test and treat token isolation as failed.
6. Confirm clone/fetch succeed through the proxy-injected Bearer authorization. Inspect responses and logs for disclosure without displaying or copying any token value.

## Containment Test

1. Establish normal test access from the workload and use approved SSH targets for the workload and proxy.
2. Keep the CA private key on the operator machine. From the repository root, run:

   ```sh
   POC_SSH_KEY_FILE="$PWD/keys/bb-proxy-poc-ed25519" \
      bash scripts/test-containment.sh \
      "$WORKLOAD_SSH_TARGET" "$PROXY_SSH_TARGET" \
      "$PWD/.poc/certs" "$WORKLOAD_REPOSITORY_DIR"
  ```
The script records the breach-detection marker, revokes the client certificate locally, updates the proxy CRL, reloads NGINX, and probes a fresh fetch.
3. Pass criterion: new access is denied within four hours of detection. Record whether any already-established connection remains usable and for how long; active-session termination is reported separately.
4. If the proxy credential is exposed, revoke the disposable Bitbucket token immediately in Bitbucket Data Center.

## Cleanup and Evidence

- Run `bash scripts/cleanup-poc.sh "$AWS_REGION" "$SSM_PARAMETER_NAME"`; it requires confirmation that the Bitbucket token was revoked, generates and displays a destroy plan, and prompts before applying it.
- Run `bash scripts/test-cleanup.sh "$AWS_REGION" "$SSM_PARAMETER_NAME"` to verify tagged infrastructure, SSM parameter, and local certificate cleanup.
- Revoke the disposable Bitbucket token and test client certificate; remove ephemeral runtime files and test working copies.
- Record smoke-test outcomes, access-denial results, token locations (references only), measured containment time, active-session behavior, limitations, and any failed criteria.
- Confirm Terraform state/plan are protected and contain no token value; do not commit runtime credentials, private keys, or generated plans.
- Do not infer production readiness, NitroTPM non-exportability, or suitability for Azure from this AWS-only POC.