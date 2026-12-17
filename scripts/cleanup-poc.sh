#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
	echo "Usage: bash scripts/cleanup-poc.sh <aws-region> <ssm-parameter-name>" >&2
	exit 2
fi

aws_region="$1"
parameter_name="$2"
root="$(realpath "$(git rev-parse --show-toplevel)")"
cd "$root"

for path in .poc .poc/certs .poc/test-worktree; do
	if [[ -L "$path" ]]; then
		echo "Refusing to clean up through symlinked path: $path" >&2
		exit 1
	fi
done

if [[ ! -f infra/terraform/backend.hcl ]]; then
	echo "Missing ignored infra/terraform/backend.hcl; cannot access the approved state backend." >&2
	exit 1
fi
if [[ ! -e .poc/certs ]]; then
	echo "Local .poc/certs directory is absent; proceed with remote cleanup only after confirming the POC resources." >&2
fi

read -r -p 'Have you revoked the disposable Bitbucket token in Bitbucket Data Center? Type REVOKED to continue: ' revoked
if [[ "$revoked" != "REVOKED" ]]; then
	echo "Cleanup cancelled. Revoke the Bitbucket token manually before destroying the POC."
	exit 1
fi

printf 'Plan destruction of the POC infrastructure? Review the plan before applying.\n'
terraform -chdir=infra/terraform plan -destroy -out=poc-destroy.tfplan
terraform -chdir=infra/terraform show -no-color poc-destroy.tfplan
read -r -p 'Apply this reviewed destroy plan? Type DESTROY to continue: ' confirmation
if [[ "$confirmation" != "DESTROY" ]]; then
	echo "Cleanup cancelled; no infrastructure was destroyed."
	exit 0
fi
terraform -chdir=infra/terraform apply poc-destroy.tfplan

aws ssm delete-parameter --region "$aws_region" --name "$parameter_name" >/dev/null

if [[ -d .poc/certs && "$(realpath .poc/certs)" == "$root/.poc/certs" ]]; then
	rm -rf -- .poc/certs
fi
if [[ -d .poc/test-worktree && "$(realpath .poc/test-worktree)" == "$root/.poc/test-worktree" ]]; then
	rm -rf -- .poc/test-worktree
fi
rm -f -- infra/terraform/poc-destroy.tfplan
printf 'POC resources and local certificate/worktree material removed; Terraform state backend retained under project policy.\n'