# Release guide

## Versioning

For stable releases, update these values together:

- `VERSION`
- Android `versionCode` and `versionName` in `android/app/build.gradle.kts`
- `CHANGELOG.md`

For a Mac beta, use `X.Y.Z-beta.N` in `VERSION` and the changelog. Leave the
Android version unchanged. Tag the same commit with `vX.Y.Z-beta.N`. The tag
workflow skips APK signing and drafts a prerelease with both Mac packages.
Link the current stable receiver in the notes. Keep the prerelease flag on
when publishing. The Mac updater offers the final X.Y.Z to beta users.

## Android signing

Create one release keystore and keep it outside the repository. Losing it means
users cannot install a future APK as an update.

Creating and using this Android key is free and does not require a Google Play
or other paid developer account.

```sh
keytool -genkeypair -v -keystore boox-send-release.jks \
  -alias boox-send -keyalg RSA -keysize 4096 -validity 10000
```

Configure these GitHub Actions secrets:

- `ANDROID_KEYSTORE_BASE64`: `base64 < boox-send-release.jks | pbcopy`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Never commit the keystore.

## macOS signing and notarization

`scripts/package-release.sh` creates an ad-hoc signed universal ZIP by default.
This is suitable for source testing, but public binary releases should be
signed with an Apple **Developer ID Application** certificate and notarized.

If you do not want a paid Apple Developer membership, publish the source
installer as the primary Mac installation method. You may still attach the
ad-hoc ZIP for users who understand the Gatekeeper warning; never instruct
users to disable Gatekeeper globally.

To sign locally before packaging:

```sh
MACOS_SIGN_IDENTITY='Developer ID Application: Name (TEAMID)' \
  BOOX_SEND_ARCHS='arm64 x86_64' \
  ./scripts/build-macos.sh
```

Submit the app archive with `xcrun notarytool`, wait for acceptance, and staple
the ticket with `xcrun stapler staple` before producing the final ZIP. Do not
tell users to disable Gatekeeper.

## App-only archive

The package script also creates `BOOX-Send-<version>-macOS-Atoll.zip` with a
single app at the archive root. This uses the same bundle ID, settings and
embedded share service as the complete package. The updater continues to
download the complete archive and replace just the app. If signing for a public
release, rebuild both archives from the same notarized app. Keep the full
archive name unchanged for existing clients. See [Marketplace notes](ATOLL_MARKETPLACE.md).

## GitHub release

For a stable candidate, run **CI** and **Draft release** manually on a
`release/X.Y.Z` branch matching `VERSION`. This stages the two Mac ZIPs
and signed APK in an unpublished draft targeting the tested commit.
It leaves the current stable tag untouched. Complete
the [release checklist](HARDWARE_TEST.md#stable-release-checklist) before
publishing. If a draft already contains the verified files, merge the tested
commit into main and publish that draft against the same commit. Use the
tag workflow below for a new release without a prepared draft.

1. Run `make check` and the hardware acceptance test.
2. Push the repository and create a `v<version>` tag.
3. The release workflow builds both universal Mac ZIPs and the stable-key Android
   APK, then creates a draft GitHub Release. Replace the ad-hoc Mac packages
   with Developer ID-signed and notarized builds for a public release.
4. Download and test all assets on clean devices.
5. Add release notes from `CHANGELOG.md` and publish the draft.
