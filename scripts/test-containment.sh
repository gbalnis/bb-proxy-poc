#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 4 ]]; then
	echo "Usage: bash scripts/test-containment.sh <workload-ssh-target> <proxy-ssh-target> <cert-dir> <workload-repository-dir>" >&2
	exit 2
fi

workload_ssh_target="$1"
proxy_ssh_target="$2"
cert_dir="$3"
repository_dir="$4"
if [[ ! "$repository_dir" =~ ^/[A-Za-z0-9._/-]+$ || "$repository_dir" == *..* ]]; then
	echo "Repository working-copy path must be an absolute path without dot segments." >&2
	exit 2
fi
for required_file in ca.cnf ca.key client.crt; do
	if [[ ! -r "$cert_dir/$required_file" ]]; then
		echo "Required local CA file is missing: $required_file" >&2
		exit 1
	fi
done

ssh_options=(-o BatchMode=yes)
if [[ -n "${POC_SSH_KEY_FILE:-}" ]]; then
	if [[ ! -r "$POC_SSH_KEY_FILE" ]]; then
		echo "POC_SSH_KEY_FILE must name a readable EC2 SSH private key." >&2
		exit 2
	fi
	ssh_options+=(-i "$POC_SSH_KEY_FILE" -o IdentitiesOnly=yes)
fi
ssh "${ssh_options[@]}" "$proxy_ssh_target" true
ssh "${ssh_options[@]}" "$workload_ssh_target" true

detection_epoch="$(date +%s)"
printf 'Breach-detection marker: %s\n' "$(date -u -d "@$detection_epoch" +%Y-%m-%dT%H:%M:%SZ)"
openssl ca -batch -config "$cert_dir/ca.cnf" -revoke "$cert_dir/client.crt" \
	>/dev/null 2>&1
openssl ca -batch -config "$cert_dir/ca.cnf" -gencrl \
	-out "$cert_dir/client-ca.crl.pem.new" >/dev/null 2>&1
mv "$cert_dir/client-ca.crl.pem.new" "$cert_dir/client-ca.crl.pem"

remote_crl="/tmp/bb-proxy-poc-client-ca.crl.pem"
scp "${ssh_options[@]}" "$cert_dir/client-ca.crl.pem" "${proxy_ssh_target}:${remote_crl}" >/dev/null
ssh "${ssh_options[@]}" "$proxy_ssh_target" \
	"sudo install -o root -g root -m 0644 '$remote_crl' /etc/nginx/poc-tls/client-ca.crl.pem && sudo nginx -t -c /run/nginx/poc/nginx.conf && sudo nginx -s reload -c /run/nginx/poc/nginx.conf && rm -f '$remote_crl'" \
	>/dev/null

stderr_file="$(mktemp "${TMPDIR:-/tmp}/bb-proxy-containment.XXXXXX")"
trap 'rm -f "$stderr_file"' EXIT
if ssh "${ssh_options[@]}" "$workload_ssh_target" "GIT_CONFIG_GLOBAL=/home/ec2-user/.config/bb-proxy-poc/gitconfig GIT_CONFIG_NOSYSTEM=1 git -C '$repository_dir' fetch --quiet origin" \
	>/dev/null 2>"$stderr_file"; then
	echo "FAIL: a new Git fetch was accepted after the revoked client CRL was loaded." >&2
	exit 1
fi
if ! grep -Eqi 'certificate|TLS|SSL' "$stderr_file"; then
	echo "FAIL: the post-revocation fetch failed for a non-TLS reason; details suppressed." >&2
	exit 1
fi

elapsed=$(( $(date +%s) - detection_epoch ))
if (( elapsed > 14400 )); then
	echo "FAIL: new Git access was denied only after the four-hour limit." >&2
	exit 1
fi
printf 'PASS: new Git access denied after %s seconds from breach detection.\n' "$elapsed"
printf 'Measure and record any already-established session separately.\n'