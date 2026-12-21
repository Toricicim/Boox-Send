# BOOX Send with Atoll

The [Mac beta](https://github.com/Toricicim/Boox-Send/releases/tag/v1.2.0-beta.1) includes a macOS Share extension and can show one live activity per transfer queue. The Android receiver and the Finder Quick Action continue to work as before. Atoll is optional and the integration is off by default.

## Send a file

1. Follow the [pairing guide](INSTALL.en.md) and select a destination folder in the BOOX receiver. If you already use BOOX Send, keep your existing pairing.
2. Open the new Mac app once. In Finder, select a PDF and choose **Share → BOOX Send**. If the service is hidden, enable it under **Edit Extensions** in the macOS share menu.
3. To see progress in the notch, enable **Enable third-party extensions** and **Allow extension live activities** in **Atoll → Settings → Extensions**. In **BOOX → Settings**, enable **Show Share menu transfers in Atoll** before your next transfer.
4. In Atoll’s Shelf, open the switch on the left tile. On Atoll 3.1.0 choose **System Share Menu**, drop the file on the left tile and select **BOOX Send**. If no menu opens, use Finder’s Share menu. Atoll tracks a [Finder drop issue on macOS 27](https://github.com/Ebullioscopic/Atoll/pull/996).
5. On an Atoll build that includes file-only service discovery, choose **BOOX Send** directly in **Quick Share Service**. Reopen the picker after installation to refresh it. Drop files on the left tile or click it to choose files. The larger tile stores files on the Shelf.

The share extension accepts 1–50 regular local files, including PDFs and EPUBs. It rejects folders, aliases, symbolic links, web links and pasted text. Use **BOOX → Show Transfer** for details and **Retry** for a failed transfer.

## What the notch shows

The antenna indicates connection or reconnection. The percentage tracks all queued bytes and stays below 100% until the receiver confirms the files. A shield indicates verification and a checkmark indicates success. The activity disappears after about 2.5 seconds. For a small file, a phase may be too short to see. Music can stay visible alongside the activity.

**Finder Quick Actions → Send to BOOX** opens the familiar transfer panel. **Atoll Quick Share** and **Finder → Share → BOOX Send** use the same macOS Share extension. With the Atoll setting enabled, these jobs use the notch and never open a transfer window automatically. If Atoll is closed, denies access or disconnects, the transfer continues. Choose **BOOX → Show Transfer** for details and **Retry** if needed. Toggle the Atoll setting off and on to request access again after revocation. The Mac stores each job’s origin for retries. Older queue entries use the Quick Action behavior.

The Share extension hands selected file URLs to its own containing app through Launch Services. The Mac app stages files in its existing queue. Bluetooth carries the files. The separate Atoll live activity uses JSON-RPC over the local WebSocket at `ws://127.0.0.1:9020`. Its content consists of the app identity, transfer state, progress and display properties. It excludes file names, paths, file contents, error details, Bluetooth addresses and pairing codes. Using Atoll as the drag target gives Atoll access to the items you drop there.

## Local verification

The following commands run from the repository root. A preview has its own app and extension identifiers, uses a temporary queue and omits the updater and URL handler. Quit a running preview before switching modes.

```sh
./scripts/test-macos-atoll.sh
BOOX_SEND_DEV=1 ./scripts/build-macos.sh build/atoll-dev
open "build/atoll-dev/BOOX Send Dev.app"
```

Select **BOOX Send Dev** from Finder. This build simulates a receiver and never sends data over Bluetooth. It attempts Atoll presentation automatically.

For a **real transfer**, use the following build instead. It reads the existing Mac pairing, uses a separate device-test queue and sends selected files to the paired BOOX. The two test modes share the same visible name and bundle ID. Only register one at a time.

```sh
BOOX_SEND_DEV=1 BOOX_SEND_DEVICE_TEST=1 ./scripts/build-macos.sh build/atoll-dev
open "build/atoll-dev/BOOX Send Dev.app"
```

To remove the preview, quit it, disable its share extension, and remove only `build/atoll-dev/BOOX Send Dev.app`. Revoke its Atoll access separately if desired.

## Packaging

Run `BOOX_SEND_RELEASE_ROOT="$PWD/build/atoll-universal" ./scripts/package-release.sh` for a local universal build in a separate directory. The app-only archive ends in `-macOS-Atoll.zip`. The complete archive ends in `-macOS-universal.zip` and includes the optional Finder workflow and installer. Both retain the current project version. Before distribution, follow the [release guide](RELEASING.md) and [Marketplace notes](ATOLL_MARKETPLACE.md). A Marketplace listing and Atoll’s Quick Share discovery change are reviewed separately.
