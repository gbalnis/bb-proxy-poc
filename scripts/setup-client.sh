#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
	echo "Usage: bash scripts/setup-client.sh <proxy-private-ip> <client-cert-dir>" >&2
	exit 2
fi

proxy_ip="$1"
cert_dir="$2"
if [[ ! "$proxy_ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
	echo "Proxy endpoint must be the proxy's private IPv4 address." >&2
	exit 2
fi
for required_file in ca.crt client.crt client.key untrusted-client.crt untrusted-client.key; do
	if [[ ! -r "$cert_dir/$required_file" ]]; then
		echo "Required client certificate material is missing: $required_file" >&2
		exit 1
	fi
done

client_dir="$HOME/.config/bb-proxy-poc"
git_config="$client_dir/gitconfig"
install -d -m 0700 "$client_dir" "$client_dir/tls"
install -m 0644 "$cert_dir/ca.crt" "$client_dir/tls/ca.crt"
install -m 0644 "$cert_dir/client.crt" "$client_dir/tls/client.crt"
install -m 0600 "$cert_dir/client.key" "$client_dir/tls/client.key"
install -m 0644 "$cert_dir/untrusted-client.crt" "$client_dir/tls/untrusted-client.crt"
install -m 0600 "$cert_dir/untrusted-client.key" "$client_dir/tls/untrusted-client.key"

cat > "$git_config" <<EOF
[http]
    sslVerify = true
    sslCAInfo = $client_dir/tls/ca.crt
    sslCert = $client_dir/tls/client.crt
    sslKey = $client_dir/tls/client.key
EOF
chmod 0600 "$git_config"

printf 'POC Git client config created at %s for proxy https://%s/\n' "$git_config" "$proxy_ip"
printf 'This config contains client certificate paths only; no Bitbucket token.\n'