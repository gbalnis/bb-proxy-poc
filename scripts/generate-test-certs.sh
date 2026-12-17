#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
	echo "Usage: bash scripts/generate-test-certs.sh <proxy-private-ip>" >&2
	exit 2
fi

proxy_ip="$1"
if [[ ! "$proxy_ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
	echo "Proxy endpoint must be an IPv4 address for the POC certificate SAN." >&2
	exit 2
fi

cert_dir="${POC_CERT_DIR:-$PWD/.poc/certs}"
umask 077
mkdir -p "$cert_dir/newcerts"
chmod 700 "$cert_dir" "$cert_dir/newcerts"
: > "$cert_dir/index.txt"
printf '1000\n' > "$cert_dir/serial"
printf '1000\n' > "$cert_dir/crlnumber"

cat > "$cert_dir/ca.cnf" <<EOF
[ ca ]
default_ca = CA_default

[ CA_default ]
dir = $cert_dir
database = \$dir/index.txt
new_certs_dir = \$dir/newcerts
certificate = \$dir/ca.crt
private_key = \$dir/ca.key
serial = \$dir/serial
crlnumber = \$dir/crlnumber
default_md = sha256
default_days = 7
default_crl_days = 7
policy = policy_any
unique_subject = no

[ policy_any ]
commonName = supplied

[ client_cert ]
basicConstraints = critical,CA:FALSE
keyUsage = critical,digitalSignature,keyEncipherment
extendedKeyUsage = clientAuth

[ server_cert ]
basicConstraints = critical,CA:FALSE
keyUsage = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = IP:$proxy_ip
EOF

openssl genrsa -out "$cert_dir/ca.key" 3072 >/dev/null 2>&1
openssl req -x509 -new -sha256 -days 14 \
	-key "$cert_dir/ca.key" \
	-subj "/CN=bb-proxy-poc-test-ca" \
	-out "$cert_dir/ca.crt" >/dev/null 2>&1

openssl genrsa -out "$cert_dir/client.key" 2048 >/dev/null 2>&1
openssl req -new -key "$cert_dir/client.key" \
	-subj "/CN=bb-proxy-poc-git-client" \
	-out "$cert_dir/client.csr" >/dev/null 2>&1
openssl ca -batch -config "$cert_dir/ca.cnf" -extensions client_cert \
	-in "$cert_dir/client.csr" -out "$cert_dir/client.crt" \
	-notext >/dev/null 2>&1

openssl genrsa -out "$cert_dir/proxy.key" 2048 >/dev/null 2>&1
openssl req -new -key "$cert_dir/proxy.key" \
	-subj "/CN=bb-proxy-poc-proxy" \
	-out "$cert_dir/proxy.csr" >/dev/null 2>&1
openssl ca -batch -config "$cert_dir/ca.cnf" -extensions server_cert \
	-in "$cert_dir/proxy.csr" -out "$cert_dir/proxy.crt" \
	-notext >/dev/null 2>&1

openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 7 \
	-keyout "$cert_dir/untrusted-client.key" \
	-subj "/CN=bb-proxy-poc-untrusted-client" \
	-addext "basicConstraints=critical,CA:FALSE" \
	-addext "keyUsage=critical,digitalSignature,keyEncipherment" \
	-addext "extendedKeyUsage=clientAuth" \
	-out "$cert_dir/untrusted-client.crt" >/dev/null 2>&1

openssl ca -batch -config "$cert_dir/ca.cnf" -gencrl \
	-out "$cert_dir/client-ca.crl.pem" >/dev/null 2>&1

chmod 600 "$cert_dir"/*.key
chmod 644 "$cert_dir"/*.crt "$cert_dir"/*.pem
rm -f "$cert_dir"/*.csr

printf 'POC certificates and initial CRL created under %s\n' "$cert_dir"
printf 'Private keys are test-only. Do not copy the CA private key to either EC2 instance.\n'