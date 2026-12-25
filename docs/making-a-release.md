# Making a release

The Release workflow on GitHub makes and publishes a release. It builds the app, signs it, has Apple notarize it, puts the download and the update feed on GitHub Releases, and then offers it to installed copies. Those look for a newer version once a day.

The work is done by `scripts/release.sh`, which also runs on your Mac. By itself it publishes nothing. It checks everything it needs before it builds, and names what is missing.

## Set up once

Only the owner of the Apple developer team can do these steps.

1. **Certificate.** Have a Developer ID Application certificate, with its private key, in your login keychain.
2. **App id.** In the Apple developer account, register `io.github.advenimus.zonewright` and turn on iCloud for it. Key-value storage is what the app uses.
3. **Profile.** On the Apple developer website, make a Developer ID provisioning profile for that app id. One that Xcode made for itself does not work. Download it and open it, so that Xcode installs it.
4. **Notary password.** Make an app-specific password for your Apple account, then store it under the name the script looks for. The command asks for your Apple account, team and password:

   ```sh
   xcrun notarytool store-credentials zonewright
   ```

5. **Update key.** Installed copies accept only updates signed with this key. Get Sparkle's tools, then make the key. It goes into your login keychain:

   ```sh
   xcodebuild -resolvePackageDependencies -project Zonewright.xcodeproj -scheme Zonewright -derivedDataPath build/DerivedData
   build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys --account zonewright
   ```

   The command prints the public key. You need it in step 7. If it holds `//`, delete the key in Keychain Access and make another, as the settings file takes `//` for the start of a comment.
6. **Backup of the update key.** Write the key to a file, put that file in a password manager, then delete the file. Never put it in this repository.

   ```sh
   build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys --account zonewright -x ~/zonewright-update-key
   ```

   To restore it on another Mac, use `-f` in place of `-x`. If the key is lost, installed copies refuse the next updates. Sparkle has a slow way to recover for apps signed with the same Developer ID, but do not count on it.
7. **Signing settings.** Copy `Config/Local.example.xcconfig` to `Config/Local.xcconfig` if you have not yet. Use option 2, and fill in the lines for iCloud and for updates. Git ignores this file.
8. **Pages.** Once the repository is public, open its settings on GitHub, then Pages, and set the source to GitHub Actions. This serves the page behind layout links and the update feed.
9. **Releases on GitHub.** In Terminal, run:

   ```sh
   scripts/set-up-github-release.sh
   ```

   It stores the certificate, profile, update key and notary password as secrets that only the Release workflow can use, on `master`, after you approve each run. Run it again when one of them changes.

   Anyone who can approve a run or change your GitHub account can then release as you, so keep two-factor sign-in on.

## Each release

1. Set `MARKETING_VERSION` in `Config/Shared.xcconfig`, as in `1.0.0`. It must be higher than the last one.
2. Write what is new in `docs/releases/1.0.0.md`. People see this text in the update window and on GitHub.
3. Run `scripts/check.sh`, then commit and merge to `master`.
4. On GitHub, open Actions, then Release, and choose Run workflow. Approve it when GitHub asks. Most of the time it waits for Apple.
5. In an installed copy, open Settings, then About, and choose Check for updates.

To make a release on your Mac instead, run `scripts/release.sh 1.0.0` on that commit. macOS may ask to let the tools use your keys. Try the download it made, then do the steps it prints.

Each release holds `appcast.xml`, the update feed. The Pages workflow serves the one of the newest release at `https://advenimus.github.io/Zonewright/appcast.xml`. Do not edit it by hand. It is signed, and installed copies refuse it after any change.

Never change that address. Every installed copy asks for updates there.

## When the certificate expires

Apple now issues these certificates for one year. Copies people already have keep working after that, but a new release needs a new certificate:

1. Make a new Developer ID Application certificate, with G2 Sub-CA as the issuer. Do not revoke the old one: apps signed with it would stop opening.
2. Make a new profile for the same app id, with the new certificate in it. Download it and open it.
3. If the profile has a new name, put that name in `Config/Local.xcconfig`.
4. Run `scripts/set-up-github-release.sh` again.

Keep the same update key. Installed copies know only that one.

The keychain may hold several certificates with the same name. The script uses the one that is in the profile.

## If a release is bad

Make a new one with a higher version. Installed copies never go back to a lower version. To stop offering the bad one until then, delete its release on GitHub, or mark it as a pre-release. The Pages workflow then serves the feed of the release before it.
