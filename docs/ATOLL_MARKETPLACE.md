# BOOX Send · Atoll Marketplace draft

## Listing copy

**BOOX Send**

Send files from your Mac to your BOOX over Bluetooth. Follow the transfer in your Mac’s notch without interrupting your music.

Choose BOOX Send in the macOS Share menu to send a PDF, an EPUB or a batch of files. Atoll shows connection, progress and verification. A checkmark appears once the BOOX receiver confirms delivery. If a transfer needs attention, open the BOOX menu to retry.

Requires macOS 14 or later, Atoll with extension live activities enabled, and a Bluetooth-paired BOOX running the [BOOX Send receiver](https://github.com/Toricicim/Boox-Send/releases). Choose a destination folder on the tablet during setup. File transfers use Bluetooth and require no cloud account.

- Category suggestion — Utilities / Productivity
- Keywords — BOOX, e-reader, Bluetooth, PDF, EPUB, file transfer
- Source and support — [project](https://github.com/Toricicim/Boox-Send) · [issues](https://github.com/Toricicim/Boox-Send/issues)
- License — MIT
- Mac app — `com.aliumutaltas.BooxSend`
- Embedded macOS share service — `com.aliumutaltas.BooxSend.Share`

## Notes for review

Extract `BOOX-Send-<version>-macOS-Atoll.zip`, drag BOOX Send to Applications and open it once. The embedded .appex runs inside the macOS sharing system. Atoll communicates with the app through its local live activity RPC. No custom Shelf view, global drop overlay, lock screen widget, web view or Shelf read permission is required. The app only sends status and progress data to the live activity. See [setup and privacy](ATOLL.md).

Test with a paired receiver and an ordinary local PDF. After enabling the app setting, use Finder → Share → BOOX Send. Check that the file appears in the chosen BOOX folder, the notch returns to its previous state and the window stays hidden with Atoll closed. Confirm that the optional Finder Quick Action still opens the panel. For the Shelf on 3.1.0, choose System Share Menu. Direct selection of a file-only provider depends on the Atoll host change.

## Before submission

1. Confirm the public version, signed and notarized Mac distribution, compatible Android download and installation instructions. Use the new version’s actual release URL. A local ad-hoc build with the previous version number is for testing only.
2. Capture a clean live activity screenshot with a sample file. Exclude personal music, file paths, device addresses and setup codes. Only show the direct Quick Share option for a supporting Atoll version.
3. Open [Atoll Marketplace](https://getatoll.app/marketplace) from Settings → Extensions → Browse the Marketplace. Sign in as the publisher. Check the actual form for accepted artifact types, fields and asset sizes. Use the copy above to complete the form.
4. Submit for review using the publisher account and verify a clean install once accepted. The [maintainer’s explanation](https://github.com/Ebullioscopic/Atoll/issues/453#issuecomment-4444442361) confirms the community review process. Keep the upstream Shelf change separate.
