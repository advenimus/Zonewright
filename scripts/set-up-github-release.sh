#!/bin/bash
# Lets the Release workflow on GitHub sign releases as you. Run it once in Terminal, on the Mac where
# scripts/release.sh works, and again when the certificate, the profile or the notary password changes.
#
# It puts your certificate, profile, update key and notary password into the "release" environment of
# the repository, as secrets. GitHub shows them to no one, and gives them only to a workflow on master
# that you have approved. macOS asks before it lets the keys out.
set -euo pipefail
cd "$(dirname "$0")/.."

readonly environment=release
readonly update_tools=build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin

stop() {
  echo "$1" >&2
  exit 1
}

[[ -t 0 ]] || stop "Run this in Terminal, as it asks you a few things."
umask 077
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

repository="$(gh repo view --json nameWithOwner --jq .nameWithOwner)" \
  || stop "Sign in to GitHub first: gh auth login"
# Else the environment could not wait for your approval on a free account.
[[ "$(gh repo view --json visibility --jq .visibility)" == PUBLIC ]] \
  || stop "Make $repository public first."
echo "Repository: $repository"

xcodebuild -resolvePackageDependencies -quiet -project Zonewright.xcodeproj -scheme Zonewright \
  -derivedDataPath build/DerivedData
xcodebuild -showBuildSettings -json -project Zonewright.xcodeproj -scheme Zonewright \
  -configuration Release -derivedDataPath build/DerivedData 2>/dev/null >"$work/settings.json"
setting() {
  jq -r --arg name "$1" \
    'map(select(.target == "Zonewright"))[0].buildSettings[$name] // ""' "$work/settings.json"
}
profile_name="$(setting PROVISIONING_PROFILE_SPECIFIER)"
public_key="$(setting UPDATE_PUBLIC_KEY)"
[[ -n "$profile_name" && -n "$public_key" ]] \
  || stop "Fill in Config/Local.xcconfig first. docs/making-a-release.md explains it."

profile=""
for file in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"/*.provisionprofile \
  "$HOME/Library/MobileDevice/Provisioning Profiles"/*.provisionprofile; do
  [[ -f "$file" ]] || continue
  security cms -D -i "$file" -o "$work/profile.plist" 2>/dev/null || continue
  if [[ "$(plutil -extract Name raw "$work/profile.plist")" == "$profile_name" ]]; then
    profile="$file"
    break
  fi
done
[[ -n "$profile" ]] || stop "The profile named in Config/Local.xcconfig is not on this Mac."

certificate=""
identities="$(security find-identity -v -p codesigning)"
for ((i = 0; i < $(plutil -extract DeveloperCertificates raw "$work/profile.plist"); i++)); do
  candidate="$(plutil -extract "DeveloperCertificates.$i" raw "$work/profile.plist" \
    | base64 -D | shasum | cut -d " " -f 1 | tr a-f A-F)"
  if [[ "$identities" == *"$candidate"* ]]; then certificate="$candidate"; fi
done
[[ -n "$certificate" ]] || stop "The certificate in the profile is not in your keychain."

echo
echo "Apple's notary service needs your Apple account and an app-specific password for it."
read -r -p "Apple account (email): " apple_id
read -r -s -p "App-specific password (not shown): " notary_password
echo
xcrun notarytool history --apple-id "$apple_id" --password "$notary_password" \
  --team-id "$(plutil -extract TeamIdentifier.0 raw "$work/profile.plist")" >/dev/null \
  || stop "Apple did not accept that. Nothing was changed on GitHub."

echo
echo "macOS now asks to let out two keys. Choose Allow for each."
CERTIFICATE_PASSWORD="$(openssl rand -hex 24)"
export CERTIFICATE_PASSWORD
swift scripts/export-certificate.swift "$certificate" >"$work/certificate"
"$update_tools/generate_keys" --account zonewright -x "$work/update-key" >/dev/null

echo
echo "== The release environment"
# Only master can use it, and each use waits for you.
jq -n --argjson owner "$(gh api user --jq .id)" '{
  reviewers: [{type: "User", id: $owner}],
  deployment_branch_policy: {protected_branches: false, custom_branch_policies: true}
}' | gh api --silent -X PUT "repos/$repository/environments/$environment" --input -
branches="repos/$repository/environments/$environment/deployment-branch-policies"
if ! gh api "$branches" --jq '.branch_policies[].name' | grep -qx master; then
  gh api --silent -X POST "$branches" -f name=master
fi

# Each value goes in through standard input, where other programs cannot see it.
secret() { gh secret set "$1" --repo "$repository" --env "$environment"; }
secret CERTIFICATE <"$work/certificate"
secret CERTIFICATE_PASSWORD <<<"$CERTIFICATE_PASSWORD"
base64 -i "$profile" | secret PROFILE
secret UPDATE_KEY <"$work/update-key"
secret NOTARY_APPLE_ID <<<"$apple_id"
secret NOTARY_PASSWORD <<<"$notary_password"
gh variable set UPDATE_PUBLIC_KEY --repo "$repository" --env "$environment" --body "$public_key"

echo
echo "Done. To make a release: https://github.com/$repository/actions/workflows/release.yml"
