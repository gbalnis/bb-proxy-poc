#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 5 ]]; then
	echo "Usage: sudo bash scripts/bootstrap-proxy.sh <aws-region> <ssm-parameter-name> <bitbucket-origin> <repository-path> <proxy-cert-dir>" >&2
	exit 2
fi

if [[ ${EUID} -ne 0 ]]; then
	echo "Run this script with sudo on the NGINX proxy instance." >&2
	exit 1
fi

aws_region="$1"
parameter_name="$2"
bitbucket_base_url="${3%/}"
repository_path="$4"
cert_dir="$5"
template_file="${POC_NGINX_TEMPLATE:-./proxy/nginx.conf.tmpl}"

if [[ ! "$bitbucket_base_url" =~ ^https://[A-Za-z0-9.-]+(:[0-9]{1,5})?$ ]]; then
	echo "Bitbucket origin must be an HTTPS host with an optional port and no path." >&2
	exit 2
fi
if [[ ! "$repository_path" =~ ^/[A-Za-z0-9._/-]+$ || "$repository_path" == *..* ]]; then
	echo "Repository path must be an absolute URL path without query, fragment, or dot segments." >&2
	exit 2
fi
if [[ ! -r "$template_file" ]]; then
	echo "NGINX template is not readable: $template_file" >&2
	exit 1
fi
for required_file in proxy.crt proxy.key ca.crt client-ca.crl.pem; do
	if [[ ! -r "$cert_dir/$required_file" ]]; then
		echo "Required proxy certificate material is missing: $required_file" >&2
		exit 1
	fi
done

bitbucket_authority="${bitbucket_base_url#https://}"
bitbucket_host="${bitbucket_authority%%:*}"
runtime_dir="/run/nginx/poc"
token_file="$runtime_dir/bitbucket-token"
config_file="$runtime_dir/nginx.conf"
umask 077
install -d -o root -g root -m 0700 "$runtime_dir" /etc/nginx/poc-tls
install -o root -g root -m 0644 "$cert_dir/proxy.crt" /etc/nginx/poc-tls/proxy.crt
install -o root -g root -m 0600 "$cert_dir/proxy.key" /etc/nginx/poc-tls/proxy.key
install -o root -g root -m 0644 "$cert_dir/ca.crt" /etc/nginx/poc-tls/client-ca.crt
install -o root -g root -m 0644 "$cert_dir/client-ca.crl.pem" /etc/nginx/poc-tls/client-ca.crl.pem

cleanup() {
	rm -f "$token_file"
}
trap cleanup EXIT

aws ssm get-parameter \
	--region "$aws_region" \
	--name "$parameter_name" \
	--with-decryption \
	--query 'Parameter.Value' \
	--output text > "$token_file"
chmod 0600 "$token_file"
bitbucket_token="$(<"$token_file")"
if [[ -z "$bitbucket_token" || ! "$bitbucket_token" =~ ^[A-Za-z0-9._~+/-]+=*$ ]]; then
	unset bitbucket_token
	echo "The configured test token is empty or contains unsupported characters; value not displayed." >&2
	exit 1
fi

export BITBUCKET_BASE_URL="$bitbucket_base_url"
export BITBUCKET_REPOSITORY_PATH="$repository_path"
export BITBUCKET_HOST="$bitbucket_authority"
export BITBUCKET_TLS_NAME="$bitbucket_host"
export BITBUCKET_TOKEN="$bitbucket_token"
envsubst '${BITBUCKET_BASE_URL} ${BITBUCKET_REPOSITORY_PATH} ${BITBUCKET_HOST} ${BITBUCKET_TLS_NAME} ${BITBUCKET_TOKEN}' \
	< "$template_file" > "$config_file"
unset BITBUCKET_TOKEN bitbucket_token
rm -f "$token_file"
chmod 0600 "$config_file"

systemctl stop nginx >/dev/null 2>&1 || true
nginx -t -c "$config_file"
nginx -c "$config_file"
printf 'NGINX POC configuration loaded; token value was not displayed.\n'