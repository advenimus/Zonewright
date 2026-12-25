#!/bin/bash
# Makes a self-signed code signing certificate in your login keychain, so macOS keeps the access you
# granted to Zonewright after each rebuild. macOS asks for your password to trust the certificate.
set -euo pipefail

readonly name="Zonewright Local Signing"
readonly days=3650
# The system copy writes a file format that the keychain can read; newer OpenSSL versions do not.
readonly openssl=/usr/bin/openssl

if security find-identity -v -p codesigning | grep -F "\"$name\"" >/dev/null; then
  echo "\"$name\" is already in your keychain. Nothing to do."
  exit 0
fi

if security find-certificate -c "$name" >/dev/null 2>&1; then
  echo "\"$name\" is in your keychain but cannot be used for signing." >&2
  echo "Delete it in Keychain Access, then run this script again." >&2
  exit 1
fi

keychain="$(security login-keychain | sed -E 's/^[[:space:]]*"(.*)"[[:space:]]*$/\1/')"
if [[ ! -f "$keychain" ]]; then
  echo "Could not find your login keychain." >&2
  exit 1
fi

umask 077
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

cat >"$work/request.conf" <<CONF
[req]
distinguished_name = subject
x509_extensions = signing
prompt = no

[subject]
CN = $name

[signing]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
CONF

"$openssl" req -x509 -newkey rsa:2048 -sha256 -nodes -days "$days" \
  -config "$work/request.conf" -keyout "$work/key.pem" -out "$work/certificate.pem"

passphrase="$("$openssl" rand -hex 24)"
"$openssl" pkcs12 -export -name "$name" -passout stdin \
  -inkey "$work/key.pem" -in "$work/certificate.pem" -out "$work/identity.p12" <<<"$passphrase"

security import "$work/identity.p12" -k "$keychain" -f pkcs12 -P "$passphrase" -T /usr/bin/codesign

# Xcode only offers trusted certificates. This trusts it for code signing, for this user only.
security add-trusted-cert -r trustRoot -p codeSign -k "$keychain" "$work/certificate.pem"

if ! security find-identity -v -p codesigning | grep -F "\"$name\"" >/dev/null; then
  echo "The certificate was added but macOS does not accept it for signing." >&2
  exit 1
fi

echo "Added \"$name\" to your login keychain."
echo "Any program you run can sign with this key, and an app signed with it can use Zonewright's access."
echo "To undo: security delete-identity -t -c \"$name\", then remove Zonewright from the access list."
echo "Next: cp Config/Local.example.xcconfig Config/Local.xcconfig"
