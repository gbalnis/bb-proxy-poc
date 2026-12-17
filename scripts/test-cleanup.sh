#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
	echo "Usage: bash scripts/test-cleanup.sh <aws-region> <ssm-parameter-name>" >&2
	exit 2
fi

aws_region="$1"
parameter_name="$2"
instance_count="$(aws ec2 describe-instances --region "$aws_region" \
	--filters 'Name=tag:Project,Values=bb-proxy-poc' \
		'Name=instance-state-name,Values=pending,running,stopping,stopped' \
	--query 'length(Reservations[].Instances[])' --output text)"
vpc_count="$(aws ec2 describe-vpcs --region "$aws_region" \
	--filters 'Name=tag:Project,Values=bb-proxy-poc' \
	--query 'length(Vpcs[])' --output text)"
security_group_count="$(aws ec2 describe-security-groups --region "$aws_region" \
	--filters 'Name=tag:Project,Values=bb-proxy-poc' \
	--query 'length(SecurityGroups[])' --output text)"

if [[ "$instance_count" != "0" || "$vpc_count" != "0" || "$security_group_count" != "0" ]]; then
	echo "FAIL: POC EC2/VPC/security-group resources remain (instances=$instance_count, vpcs=$vpc_count, security-groups=$security_group_count)." >&2
	exit 1
fi

ssm_error="$(mktemp "${TMPDIR:-/tmp}/bb-proxy-cleanup.XXXXXX")"
trap 'rm -f "$ssm_error"' EXIT
if aws ssm get-parameter --region "$aws_region" --name "$parameter_name" \
	--query 'Parameter.Name' --output text >/dev/null 2>"$ssm_error"; then
	echo "FAIL: the POC SSM parameter still exists; parameter value was not requested." >&2
	exit 1
elif ! grep -q 'ParameterNotFound' "$ssm_error"; then
	echo "FAIL: could not verify SSM parameter cleanup; error details suppressed." >&2
	exit 1
fi

if [[ -e .poc/certs ]]; then
	echo "FAIL: local POC certificate material remains under .poc/certs." >&2
	exit 1
fi

printf 'PASS: no tagged POC instances, VPC, security groups, SSM parameter, or local POC certificates remain.\n'