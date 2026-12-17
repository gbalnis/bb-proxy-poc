#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
	echo "Usage: bash scripts/test-access-boundaries.sh <proxy-private-ip> <out-of-scope-repository-path>" >&2
	exit 2
fi

proxy_ip="$1"
out_of_scope_path="$2"
client_dir="$HOME/.config/bb-proxy-poc"
trusted_config="$client_dir/gitconfig"
if [[ ! "$out_of_scope_path" =~ ^/[A-Za-z0-9._/-]+$ || "$out_of_scope_path" == *..* ]]; then
	echo "Out-of-scope repository path must be an absolute URL path without query, fragment, or dot segments." >&2
	exit 2
fi
for required_file in "$trusted_config" "$client_dir/tls/ca.crt" "$client_dir/tls/untrusted-client.crt" "$client_dir/tls/untrusted-client.key"; do
	if [[ ! -r "$required_file" ]]; then
		echo "Required test file is missing: $required_file" >&2
		exit 1
	fi
done

proxy_url="https://${proxy_ip}"
test_dir="$(mktemp -d "${TMPDIR:-/tmp}/bb-proxy-boundary.XXXXXX")"
trap 'rm -rf "$test_dir"' EXIT

if GIT_CONFIG_GLOBAL="$trusted_config" GIT_CONFIG_NOSYSTEM=1 \
	git clone --quiet "${proxy_url}${out_of_scope_path}" "$test_dir/out-of-scope" \
	>/dev/null 2>"$test_dir/out-of-scope.err"; then
	echo "FAIL: the trusted client retrieved an out-of-scope repository." >&2
	exit 1
fi
if ! grep -Eq '403|Forbidden|forbidden' "$test_dir/out-of-scope.err"; then
	echo "FAIL: the out-of-scope request did not report an authorization denial; details suppressed." >&2
	exit 1
fi

untrusted_config="$test_dir/untrusted.gitconfig"
git config --file "$untrusted_config" http.sslVerify true
git config --file "$untrusted_config" http.sslCAInfo "$client_dir/tls/ca.crt"
git config --file "$untrusted_config" http.sslCert "$client_dir/tls/untrusted-client.crt"
git config --file "$untrusted_config" http.sslKey "$client_dir/tls/untrusted-client.key"

if GIT_CONFIG_GLOBAL="$untrusted_config" GIT_CONFIG_NOSYSTEM=1 \
	git clone --quiet "${proxy_url}${out_of_scope_path}" "$test_dir/untrusted" \
	>/dev/null 2>"$test_dir/untrusted.err"; then
	echo "FAIL: an untrusted client certificate was accepted." >&2
	exit 1
fi
	if ! grep -Eqi 'certificate|TLS|SSL' "$test_dir/untrusted.err"; then
		echo "FAIL: the untrusted-client request failed for a non-TLS reason; details suppressed." >&2
	exit 1
fi

printf 'PASS: out-of-scope repository denied and untrusted-client Git request failed at TLS.\n'
printf 'Inspect NGINX error/access logs over SSH to confirm the TLS failure had no upstream request.\n'