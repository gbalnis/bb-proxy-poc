#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 4 ]]; then
	echo "Usage: bash scripts/test-poc.sh <aws-region> <proxy-private-ip> <repository-path> <ssm-parameter-name>" >&2
	exit 2
fi

aws_region="$1"
proxy_ip="$2"
repository_path="$3"
parameter_name="$4"
client_dir="$HOME/.config/bb-proxy-poc"
git_config="$client_dir/gitconfig"

if [[ ! -f "$git_config" ]]; then
	echo "Run scripts/setup-client.sh before this test." >&2
	exit 1
fi
if [[ ! "$repository_path" =~ ^/[A-Za-z0-9._/-]+$ || "$repository_path" == *..* ]]; then
	echo "Repository path must be an absolute URL path without query, fragment, or dot segments." >&2
	exit 2
fi

export GIT_CONFIG_GLOBAL="$git_config"
export GIT_CONFIG_NOSYSTEM=1
proxy_url="https://${proxy_ip}${repository_path}"
test_dir="$(mktemp -d "${TMPDIR:-/tmp}/bb-proxy-poc.XXXXXX")"
trap 'rm -rf "$test_dir"' EXIT

for attempt in 1 2 3; do
	repo_dir="$test_dir/repository-$attempt"
	git clone --quiet "$proxy_url" "$repo_dir"
	git -C "$repo_dir" fetch --quiet origin
done

error_file="$test_dir/ssm-denial.err"
if aws ssm get-parameter --region "$aws_region" --name "$parameter_name" --with-decryption \
	--query 'Parameter.Value' --output text >/dev/null 2>"$error_file"; then
	echo "FAIL: Git workload role retrieved the Bitbucket token parameter." >&2
	exit 1
fi
if ! grep -qE 'AccessDenied|AccessDeniedException|not authorized' "$error_file"; then
	echo "FAIL: SSM token-isolation check did not produce an IAM denial; details were suppressed." >&2
	exit 1
fi

printf 'PASS: clone and fetch completed 3/3 times; workload SSM token retrieval was denied.\n'