#!/bin/bash
# Gives a GitHub runner what scripts/release.sh needs, from the secrets of the release environment.
# Only the Release workflow runs it. It would change the keychains of a Mac that someone uses.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ "${GITHUB_ACTIONS:-}" != true ]]; then
  echo "This is only for the Release workflow on GitHub." >&2
  exit 1
fi
for name in CERTIFICATE CERTIFICATE_PASSWORD PROFILE NOTARY_APPLE_ID NOTARY_PASSWORD UPDATE_KEY \
  UPDATE_PUBLIC_KEY; do
  if [[ -z "${!name:-}" ]]; then
    echo "The release environment has no $name. Run scripts/set-up-github-release.sh on your Mac." >&2
    exit 1
  fi
done

umask 077
readonly private="$RUNNER_TEMP/release"
readonly keychain="$private/release.keychain-db"
mkdir "$private"

echo "== Certificate"
keychain_password="$(openssl rand -hex 24)"
security create-keychain -p "$keychain_password" "$keychain"
security set-keychain-settings -lut 7200 "$keychain"
security unlock-keychain -p "$keychain_password" "$keychain"
# The key with its certificate, then the certificate above it.
{
  read -r with_key
  read -r above
} <<<"$CERTIFICATE"
base64 -D <<<"$with_key" >"$private/certificate.p12"
base64 -D <<<"$above" >"$private/above.cer"
security import "$private/above.cer" -k "$keychain" >/dev/null
security import "$private/certificate.p12" -k "$keychain" -f pkcs12 -P "$CERTIFICATE_PASSWORD" \
  -T /usr/bin/codesign >/dev/null
rm "$private/certificate.p12"
# Else macOS asks someone before it lets codesign use the key.
security set-key-partition-list -S apple-tool:,apple: -s -k "$keychain_password" "$keychain" >/dev/null
security list-keychains -d user -s "$keychain" "$HOME/Library/Keychains/login.keychain-db"
security default-keychain -d user -s "$keychain"

echo "== Profile"
base64 -D <<<"$PROFILE" >"$private/profile.provisionprofile"
security cms -D -i "$private/profile.provisionprofile" -o "$private/profile.plist"
of_profile() { plutil -extract "$1" raw "$private/profile.plist"; }
team="$(of_profile TeamIdentifier.0)"
readonly profiles="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profiles"
cp "$private/profile.provisionprofile" "$profiles/$(of_profile UUID).provisionprofile"

cat >Config/Local.xcconfig <<SETTINGS
DEVELOPMENT_TEAM = $team
CODE_SIGN_IDENTITY[config=Release] = Developer ID Application
CODE_SIGN_ENTITLEMENTS_Zonewright[config=Release] = Config/iCloud.entitlements
PROVISIONING_PROFILE_SPECIFIER_Zonewright[config=Release] = $(of_profile Name)
UPDATE_PUBLIC_KEY[config=Release] = $UPDATE_PUBLIC_KEY
SETTINGS

echo "== Apple's notary service"
xcrun notarytool store-credentials zonewright --apple-id "$NOTARY_APPLE_ID" --team-id "$team" \
  --password "$NOTARY_PASSWORD" --keychain "$keychain" >/dev/null

echo "== Update key"
cat >"$private/update-key" <<<"$UPDATE_KEY"
xcodebuild -resolvePackageDependencies -quiet -project Zonewright.xcodeproj -scheme Zonewright \
  -derivedDataPath build/DerivedData
# release.sh compares it with the public key that the app gets.
build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys --account zonewright \
  -f "$private/update-key" >/dev/null

{
  echo "RELEASE_KEYCHAIN=$keychain"
  echo "UPDATE_KEY_FILE=$private/update-key"
} >>"$GITHUB_ENV"
