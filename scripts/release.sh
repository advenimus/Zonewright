#!/bin/bash
# Makes a release: a signed and notarized download, and the update feed that offers it.
#
#   scripts/release.sh 1.0.0
#
# It uploads and publishes nothing. It leaves the files in build/release and prints what to do next.
# docs/making-a-release.md has the setup it needs, once. The Release workflow runs it on GitHub, where
# scripts/prepare-release-runner.sh sets RELEASE_KEYCHAIN and UPDATE_KEY_FILE.
set -euo pipefail
cd "$(dirname "$0")/.."

readonly keychain_name=zonewright # Of the update key's account and of the notarytool profile.
readonly certificate="Developer ID Application"
readonly sync_entitlement=com.apple.developer.ubiquity-kvstore-identifier
readonly project_page=https://github.com/advenimus/Zonewright
readonly feed_page=https://advenimus.github.io/Zonewright/appcast.xml # SUFeedURL of installed copies.
readonly derived=build/DerivedData
readonly update_tools="$derived/SourcePackages/artifacts/sparkle/Sparkle/bin"

notary=(--keychain-profile "$keychain_name")
if [[ -n "${RELEASE_KEYCHAIN:-}" ]]; then notary+=(--keychain "$RELEASE_KEYCHAIN"); fi
readonly notary
# On GitHub nobody can answer when macOS asks whether another tool may read the key.
signer=(--account "$keychain_name")
if [[ -n "${UPDATE_KEY_FILE:-}" ]]; then signer=(--ed-key-file "$UPDATE_KEY_FILE"); fi
readonly signer

stop() {
  echo "$1" >&2
  exit 1
}

version="${1:-}"
if [[ $# -ne 1 || ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  stop "Give the version as three numbers, as in: scripts/release.sh 1.0.0"
fi

readonly out="build/release/$version"
readonly notes="docs/releases/$version.md"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
readonly feed="$work/appcast.xml"

echo "== Prerequisites"
missing=0
need() {
  echo "- $1" >&2
  missing=1
}

xcodebuild -resolvePackageDependencies -quiet -project Zonewright.xcodeproj -scheme Zonewright \
  -derivedDataPath "$derived"
xcodebuild -showBuildSettings -json -project Zonewright.xcodeproj -scheme Zonewright \
  -configuration Release -derivedDataPath "$derived" 2>/dev/null >"$work/settings.json"
setting() {
  jq -r --arg name "$1" \
    'map(select(.target == "Zonewright"))[0].buildSettings[$name] // ""' "$work/settings.json"
}
bundle_id="$(setting PRODUCT_BUNDLE_IDENTIFIER)"
team="$(setting DEVELOPMENT_TEAM)"
profile="$(setting PROVISIONING_PROFILE_SPECIFIER)"
public_key="$(setting UPDATE_PUBLIC_KEY)"

if [[ -n "$(git status --porcelain)" ]]; then
  need "Some changes are not committed. Commit them first, so that the release can be built again."
fi
if [[ "$(setting MARKETING_VERSION)" != "$version" ]]; then
  need "MARKETING_VERSION in Config/Shared.xcconfig is not $version. Change it there and commit it."
fi
if [[ ! -s "$notes" ]]; then
  need "There are no release notes. Write them in $notes and commit them."
fi
# The new feed goes on from the one that installed copies see now.
case "$(curl -sSL -o "$feed" -w '%{http_code}' "$feed_page" || true)" in
  200) ;;
  404) rm -f "$feed" ;;
  *)
    rm -f "$feed"
    need "The feed at $feed_page cannot be read. Check the internet connection."
    ;;
esac
if [[ -f "$feed" ]]; then
  newest="$(sed -n 's:.*<sparkle\:version>\(.*\)</sparkle\:version>.*:\1:p' "$feed" | sort -V | tail -1)"
  if [[ "$(printf '%s\n%s\n' "$newest" "$version" | sort -V | tail -1)" == "$newest" ]]; then
    need "The feed already offers $newest. A new release needs a higher version."
  fi
fi

identities=""
if [[ -z "$team" ]]; then
  need "No developer team is set. Set DEVELOPMENT_TEAM in Config/Local.xcconfig."
else
  identities="$(security find-identity -v -p codesigning \
    | sed -n "s/.* \([0-9A-F]\{40\}\) \"$certificate: .*($team)\"/\1/p")"
  if [[ -z "$identities" ]]; then
    need "The keychain has no $certificate certificate for the team in Config/Local.xcconfig."
  fi
fi
if [[ "$(setting CODE_SIGN_IDENTITY)" != "$certificate"* ]]; then
  need "Release builds are not signed for download. Set CODE_SIGN_IDENTITY[config=Release] to $certificate in Config/Local.xcconfig."
fi
if [[ -z "$(setting CODE_SIGN_ENTITLEMENTS)" ]]; then
  need "Release builds have no iCloud entitlement. Set CODE_SIGN_ENTITLEMENTS_Zonewright[config=Release] in Config/Local.xcconfig."
fi

# Prints the path of the installed profile with the given name.
profile_named() {
  local file
  for file in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"/*.provisionprofile \
    "$HOME/Library/MobileDevice/Provisioning Profiles"/*.provisionprofile; do
    [[ -f "$file" ]] || continue
    security cms -D -i "$file" -o "$work/candidate.plist" 2>/dev/null || continue
    if [[ "$(plutil -extract Name raw "$work/candidate.plist")" == "$1" ]]; then
      echo "$file"
      return
    fi
  done
}
identity=""
if [[ -z "$profile" ]]; then
  need "No Developer ID profile is set. Set PROVISIONING_PROFILE_SPECIFIER_Zonewright[config=Release] in Config/Local.xcconfig."
else
  profile_file="$(profile_named "$profile")"
  if [[ -z "$profile_file" ]]; then
    need "The profile named in Config/Local.xcconfig is not on this Mac. Download it and open it."
  else
    security cms -D -i "$profile_file" -o "$work/profile.plist"
    of_profile() { /usr/libexec/PlistBuddy -c "Print :$1" "$work/profile.plist" 2>/dev/null || true; }
    if [[ "$(of_profile Entitlements:com.apple.application-identifier)" != "$team.$bundle_id" ]]; then
      need "The profile is not for $bundle_id. Make a new one for that app id."
    fi
    if [[ "$(of_profile ProvisionsAllDevices)" != true ]]; then
      need "The profile is not a Developer ID one, so the app would open only on your own Macs."
    fi
    if [[ "$(of_profile IsXcodeManaged)" == true ]]; then
      need "Xcode made that profile for itself, and a release cannot use it. Make one in the Apple developer account."
    fi
    if [[ -z "$(of_profile "Entitlements:$sync_entitlement")" ]]; then
      need "The profile does not allow iCloud key-value storage. Turn iCloud on for the app id and make the profile again."
    fi
    # A team can have several certificates of one name, and the app opens only with one in the profile.
    in_profile=""
    for ((i = 0; i < $(plutil -extract DeveloperCertificates raw "$work/profile.plist"); i++)); do
      in_profile+="$(plutil -extract "DeveloperCertificates.$i" raw "$work/profile.plist" \
        | base64 -D | shasum | cut -d " " -f 1 | tr a-f A-F) "
    done
    for candidate in $identities; do
      if [[ "$in_profile" == *"$candidate"* ]]; then identity="$candidate"; fi
    done
    if [[ -n "$identities" && -z "$identity" ]]; then
      need "The profile is for another $certificate certificate than those in the keychain. Make a new profile."
    fi
    expires="$(plutil -extract ExpirationDate raw "$work/profile.plist")"
    if [[ "$expires" < "$(date -u +%Y-%m-%dT%H:%M:%SZ)" ]]; then
      need "The profile has expired. Make a new one."
    fi
  fi
fi

if ! kept_key="$("$update_tools/generate_keys" --account "$keychain_name" -p 2>/dev/null)"; then
  need "The keychain has no update key. Restore it from its backup, or make the first one."
elif [[ -z "$public_key" ]]; then
  need "Release builds have no update key. Set UPDATE_PUBLIC_KEY[config=Release] in Config/Local.xcconfig."
elif [[ "$public_key" != "$kept_key" ]]; then
  need "UPDATE_PUBLIC_KEY in Config/Local.xcconfig does not belong to the update key in the keychain."
fi
if [[ -f "$feed" ]] && ! "$update_tools/sign_update" --verify "${signer[@]}" "$feed" >/dev/null 2>&1; then
  need "The feed at $feed_page is not signed with the update key."
fi
if ! xcrun notarytool history "${notary[@]}" >/dev/null 2>&1; then
  need "Apple's notary service cannot be used. Store its password as the notarytool profile $keychain_name, or check the internet connection."
fi
if [[ "$missing" == 1 ]]; then
  stop "Nothing was built. docs/making-a-release.md explains each of these."
fi

echo "== Build"
rm -rf "$out"
mkdir -p "$out"
xcodebuild archive -quiet -project Zonewright.xcodeproj -scheme Zonewright -configuration Release \
  -destination "generic/platform=macOS" -derivedDataPath "$derived" \
  -archivePath "$out/Zonewright.xcarchive"

# Exporting signs what is inside Sparkle again too, which building does not.
cat >"$work/export.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>developer-id</string>
	<key>signingStyle</key>
	<string>manual</string>
	<key>signingCertificate</key>
	<string>$identity</string>
	<key>teamID</key>
	<string>$team</string>
	<key>provisioningProfiles</key>
	<dict>
		<key>$bundle_id</key>
		<string>$profile</string>
	</dict>
</dict>
</plist>
PLIST
xcodebuild -exportArchive -quiet -archivePath "$out/Zonewright.xcarchive" \
  -exportOptionsPlist "$work/export.plist" -exportPath "$work/export"
readonly app="$work/export/Zonewright.app"

echo "== Signature"
codesign --verify --deep --strict "$app"
while IFS= read -r -d "" file; do
  [[ "$(file -b "$file")" == Mach-O* ]] || continue
  name="${file#"$app/"}"
  signature="$(codesign --display --verbose=2 "$file" 2>&1)"
  [[ "$signature" == *"Authority=$certificate: "*"($team)"* ]] \
    || stop "$name is not signed with the $certificate certificate."
  [[ "$signature" =~ flags=[^$'\n']*runtime ]] || stop "$name has no hardened runtime."
  [[ "$signature" == *"Timestamp="* ]] || stop "$name has no secure timestamp."
  entitlements="$(codesign --display --entitlements - --xml "$file" 2>/dev/null)"
  [[ "$entitlements" != *com.apple.security.get-task-allow* ]] \
    || stop "$name lets other programs attach to it and use its access."
done < <(find "$app/Contents" -type f -print0)

codesign --display --entitlements - --xml "$app" 2>/dev/null >"$work/entitlements.plist"
if [[ "$(/usr/libexec/PlistBuddy -c "Print :$sync_entitlement" "$work/entitlements.plist" 2>/dev/null)" \
  != "$team.$bundle_id" ]]; then
  stop "The app has no iCloud key-value entitlement, so it could not sync."
fi
in_app() { plutil -extract "$1" raw "$app/Contents/Info.plist"; }
[[ "$(in_app CFBundleVersion)" == "$version" ]] || stop "The app does not have the version $version."
[[ "$(in_app SUPublicEDKey)" == "$public_key" ]] || stop "The app does not hold the public update key."

notarize() {
  local result id
  result="$(xcrun notarytool submit "$1" "${notary[@]}" --wait \
    --output-format json)"
  if [[ "$(jq -r .status <<<"$result")" != Accepted ]]; then
    id="$(jq -r .id <<<"$result")"
    stop "Apple did not accept $(basename "$1"). To see why: xcrun notarytool log $id --keychain-profile $keychain_name"
  fi
}

echo "== Notarize the app"
ditto -c -k --keepParent "$app" "$work/Zonewright.zip"
notarize "$work/Zonewright.zip"
xcrun stapler staple -q "$app"
spctl --assess --type execute "$app"

echo "== Download"
readonly name="Zonewright-$version"
readonly download="$out/$name.dmg"
mkdir "$work/disk"
ditto "$app" "$work/disk/Zonewright.app"
ln -s /Applications "$work/disk/Applications"
hdiutil create -quiet -volname Zonewright -srcfolder "$work/disk" -format ULFO "$download"
codesign --sign "$identity" --timestamp "$download"
notarize "$download"
xcrun stapler staple -q "$download"
spctl --assess --type open --context context:primary-signature "$download"

echo "== Update feed"
mkdir "$work/feed"
cp "$download" "$work/feed/"
cp "$notes" "$work/feed/$name.md"
if [[ -f "$feed" ]]; then cp "$feed" "$work/feed/"; fi
"$update_tools/generate_appcast" "${signer[@]}" --embed-release-notes \
  --maximum-deltas 0 --link "$project_page" \
  --download-url-prefix "$project_page/releases/download/v$version/" "$work/feed"
# It keeps a copy of the app it looked at.
rm -rf "$HOME/Library/Caches/Sparkle_generate_appcast/$(shasum -a 256 "$download" | cut -d " " -f 1)"
new_feed="$work/feed/appcast.xml"
"$update_tools/sign_update" --verify "${signer[@]}" "$new_feed"
grep -q "<sparkle:version>$version</sparkle:version>" "$new_feed" \
  || stop "The feed does not offer $version."
grep -q "$name.dmg\".*sparkle:edSignature=" "$new_feed" || stop "The feed has no signature for $name.dmg."
cp "$new_feed" "$out/"

cat <<NEXT

Made $download and $out/appcast.xml. Nothing has been published.
The Release workflow on GitHub does the rest by itself. By hand:

1. Open $download, copy the app to Applications and try it.
2. Publish it, with the feed as it is, as any edit breaks its signature:
     gh release create v$version "$download" "$out/appcast.xml" --target $(git rev-parse HEAD) --title "Zonewright $version" --notes-file "$notes"
   The Pages workflow then offers it to installed copies.
3. Keep $out/Zonewright.xcarchive. It is needed to read crash reports.
NEXT
