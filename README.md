# BOOX Send

Right-click one or more files on a Mac and choose **Quick Actions → Send to
BOOX** to transfer them to the `Books` folder of a BOOX Go 10.3 over
Bluetooth, without a cloud service, internet connection, or cable.

![BOOX Send demo: send a PDF and EPUB from Finder and see them appear in the Books folder on a BOOX Go 10.3](docs/media/boox-send-demo.gif)

> This project grew out of a real need: sending an occasional file from a Mac
> to a BOOX was needlessly awkward. It was developed with an AI-assisted
> **vibe-coding** workflow and tested iteratively on real hardware. It is being
> shared as free, open-source software for others with the same need. Review
> and test the code before relying on it for important files.

[Turkish README](docs/README.tr.md) · [Installation](docs/INSTALL.en.md) ·
[Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

## Features

- **[Mac 1.2 beta](https://github.com/Toricicim/Boox-Send/releases/tag/v1.2.0-beta.1)** adds Finder → Share → BOOX Send and [optional progress in Atoll](docs/ATOLL.md).
- A Finder Quick Action for one or more selected files.
- Bluetooth RFCOMM transfer directly between paired devices; no server or
  account.
- Automatic receiver wake-up after a BOOX reboot through Android Companion
  Device presence; the BOOX app does not need to be opened again.
- Resume support for interrupted queue jobs and SHA-256 verification.
- A small Mac progress panel with byte-based queue progress, automatic reconnects,
  and **Done** only after BOOX has verified every file.
- Collision-safe names such as `book (1).pdf` instead of overwriting files.
- A temporary blocking RFCOMM listener with no periodic scan, alarm, or refresh
  loop.
- The Mac app opens for a Quick Action and quits automatically after 60 idle
  seconds.
- In-app update downloads and installation with confirmation, preserving setup.

BOOX Send is not a folder synchronization tool. It sends only files explicitly
selected by the user and never mirrors deletions.

## How it works

```text
Finder Quick Action
        ↓
Local queue on the Mac
        ↓  Bluetooth Classic / SDP + RFCOMM
BOOX boot restores Companion observation
        ↓  Mac connection triggers a presence event
Temporary RFCOMM receiver (two-minute idle window)
        ↓
BOOX Books folder + SHA-256 verification
```

The Finder action stages selected files in a local Mac queue. The sender uses
SDP for service discovery and a custom RFCOMM service over Bluetooth Classic
BR/EDR for the byte stream—there is no BLE/GATT transport, internet service, or
cloud relay. See Android’s
[`BluetoothServerSocket` documentation](https://developer.android.com/reference/android/bluetooth/BluetoothServerSocket).

On the BOOX, a boot receiver restores Android Companion Device presence
observation. When the paired Mac appears, Android's Companion callback or its
protected Bluetooth connection event starts a temporary RFCOMM receiver; the
Mac's next SDP retry finds it and completes the transfer. The receiver
blocks in `accept()` without polling and stops as soon as a transfer completes,
or after two minutes if no transfer arrives. Companion association does not
itself create a connection or enable continuous application scanning; see the
official
[Companion Device documentation](https://developer.android.com/develop/connectivity/bluetooth/companion-device-pairing).

## Battery behavior

BOOX Send schedules no periodic Bluetooth scan, WorkManager task, job, alarm,
timer, or refresh loop and does not require a permanent foreground service.
With no send attempt, the app has no receiver service or RFCOMM socket running.
A Mac connection wakes a temporary receiver, which waits up to two minutes for
a file and stays alive only while an active transfer is running. A blocked
`accept()` does not poll or continuously consume CPU. Keeping the system
Bluetooth radio and Companion presence observation enabled still has a
firmware-dependent baseline cost, so this is not a zero-battery-cost design. No
controlled multi-day battery percentage claim is currently made. See Android’s
[background Bluetooth guide](https://developer.android.com/develop/connectivity/bluetooth/ble/background).

## When the apps run

Neither side is designed to remain open continuously:

- **Mac:** the Finder Quick Action adds the selected files to the local queue
  and opens BOOX Send automatically. The app transfers the queue, then quits
  after 60 seconds with no active processing. A failed job remains on disk, but
  the app still quits; reopening the app retries retained failures once. While
  it is open, **Retry** explicitly retries them; new pending work is not blocked
  by failed jobs. Transient disconnections get bounded automatic retries. The
  automatic quit is postponed while the Settings window is visible.
- **BOOX:** the setup screen does not open during a normal transfer. Android
  uses the paired Mac's Companion or protected Bluetooth connection event to
  start the temporary RFCOMM receiver. Opening BOOX Send manually starts the
  same temporary receiver as a fallback. It stops immediately after success.
  If no transfer arrives, it closes after a two-minute idle window. No permanent
  foreground or background receiver service remains running.
- **Before sending:** turn on Bluetooth on the BOOX. BOOX Send does not enable
  Bluetooth itself. You may leave BOOX Bluetooth off between transfers if you
  prefer, then enable it immediately before using the Finder action.

## Distribution without paid certificates

- **Android/BOOX:** APK signing is required but free. A self-generated release
  keystore can be stored as GitHub Actions secrets so every update uses the same
  identity.
- **macOS:** Apple-recognized Developer ID signing and notarization require a
  paid Apple Developer membership. The free recommended path is to build
  locally with `./scripts/install-macos.sh`. The ad-hoc release ZIP also works,
  but macOS can require **Privacy & Security → Open Anyway** on first launch.
  Follow [Apple’s guidance](https://support.apple.com/guide/mac-help/mh40616/mac)
  and override the warning only for source you trust.

Paid Apple signing improves the downloaded-binary experience; it is not needed
for source installation or Bluetooth transfers.

## Compatibility

- Hardware-tested on a **BOOX Go 10.3 with Android 12-based firmware**.
- Requires **macOS 14 or later** on Apple Silicon or Intel.
- Other Android 12+ BOOX devices may work but are currently unverified.
- The BOOX must be awake with Bluetooth enabled before starting a Finder
  action. On the tested Go 10.3 firmware, sleep can turn Bluetooth off, so an
  incoming transfer cannot wake the device from that state.

## Installation and first-time setup

The [stable release](https://github.com/Toricicim/Boox-Send/releases/latest)
includes both apps. To try the Mac beta, choose the **universal** ZIP for
Quick Actions and Share. The app-only installation skips the Finder
workflow. Both packages support Atoll. If already paired, keep your existing
receiver and setup code.

### 1. Pair the devices

1. Turn on Bluetooth on both devices.
2. Pair the Mac and BOOX in their normal system Bluetooth settings.

### 2. Install the Mac side

1. Download `BOOX-Send-<version>-macOS-universal.zip` from **Releases** and
   extract it.
2. Right-click `Install.command` and choose **Open**. If macOS blocks it, open
   **System Settings → Privacy & Security** and choose **Open Anyway** only if
   you trust this project.
3. The installer places `BOOX Send.app` in `/Applications` and `Send to
   BOOX.workflow` in `~/Library/Services`.
4. Enable the action in **System Settings → General → Login Items & Extensions
   → Finder**. Open the Finder extension details if shown, then enable **Send to
   BOOX**. This step is required; installing the workflow alone does not always
   make it available in Finder.
5. Open **BOOX Send** once from Applications. Click the **BOOX** menu bar item,
   choose **Settings…**, select the paired BOOX, and click **Generate** to make
   an eight-character setup code.

### 3. Install the BOOX side

1. Download `BOOX-Send-android.apk` from the [stable release](https://github.com/Toricicim/Boox-Send/releases/latest).
2. Copy it to the BOOX, open it in the BOOX file manager, and approve
   installation from that source if Android asks. Alternatively, install it
   over USB debugging:

   ```sh
   adb install -r BOOX-Send-android.apk
   ```

3. Open BOOX Send once. Enter the same eight-character code from the Mac and
   tap **Save Code**.
4. Tap **Choose Destination Folder**, select `Books`, and approve **Use this
   folder**.
5. Tap **Associate Mac as Companion Device**, select your Mac from the list of
   already-paired devices, and approve the Android companion access prompt.
   Nearby unpaired devices are not included.
6. Open BOOX app settings, disable **Freeze** for BOOX Send, and enable **App
   Startup**. These settings let Android deliver the brief boot/presence event;
   they do not keep BOOX Send permanently active.

### 4. Enable and use the Finder action

1. Before each transfer, wake the BOOX and confirm that Bluetooth is enabled.
   If the device has slept, its firmware may have turned Bluetooth off.
2. In Finder, select one or more regular files.
3. Right-click and choose **Quick Actions → Send to BOOX**. If it is absent,
   choose **Customize…** or return to **System Settings → General → Login Items
   & Extensions → Finder** and enable it.
4. The Mac app opens automatically. You do not need to open the BOOX app.
5. A small panel shows the current filename and progress for the whole queue.
   **Verifying on BOOX…** means the bytes have been sent, but the device has not
   confirmed the file yet. **Done** means every queued file was verified.
   Close the panel without cancelling the transfer, or reopen it from
   **BOOX → Show Transfer**. Errors stay queued with a **Retry** button.
6. Pending jobs share one authenticated Bluetooth connection. The receiver
   closes after the batch; the Mac app quits after 60 idle seconds. No transfer
   retry scheduler runs while either app is closed. Repeating Send for the same
   unchanged, still-queued file reuses its transfer ID rather than adding a copy.

### One-command source installation

Install Xcode Command Line Tools first:

```sh
xcode-select --install
```

After downloading the repository, run:

```sh
./scripts/install.sh
```

This installs the Mac app and Finder Quick Action. If exactly one BOOX is
connected with USB debugging, it also builds and installs the Android app. To
install each side separately:

```sh
./scripts/install-macos.sh
./scripts/install-boox.sh
```

Building the Android side also requires JDK 17+, Android SDK 35, and `adb`. See
the complete [installation and troubleshooting guide](docs/INSTALL.en.md).

## Development

```sh
make check          # source validation and tests
make build-macos    # Mac app for the current architecture
make build-android  # debug APK
make package        # universal Apple Silicon + Intel release ZIP
```

Updater installer tests run as part of `make check`. To run isolated APK/cache
tests on a connected debug-signed BOOX, use:

```sh
sh scripts/test-android-updater-device.sh
```

This updates the debug app in place and installs a test runner. Its newer APK
fixture is test data only and is not installed or published. Do not run this
debug-device script against a public-release-signed installation.

The signed Finder extension target remains available in the XcodeGen project.
The free local installer uses the more reliable Automator Quick Action so it
does not depend on a paid Apple signing identity.

Docker is deliberately not the primary build path: macOS signing, Finder
services, IOBluetooth, and physical USB/ADB access cannot be supplied by a Linux
container. CI provides repeatable source checks instead.

## Updating without setting up again

Starting with **1.0.6**, use **BOOX menu → Check for Updates…** on the Mac or
**Check for Updates** on the BOOX setup screen. The app also checks at most once
per day when it is already open. An update check never launches either app;
there are no update alarms, scheduled jobs, or permanent update services.
BOOX Bluetooth/boot receiver events do not run update checks.

Choose to download and install when an update is offered. Updates need internet
access to GitHub; file transfers still work entirely offline over Bluetooth.
Android may ask you to allow installation from BOOX Send, then asks you to
approve the update. From 1.0.7, a verified APK can be installed later using
**Install Downloaded Update**, without downloading again. The download survives
setup-screen recreation and never opens installer UI while that screen is paused.
Manual checks always refresh GitHub metadata; unsuccessful automatic checks may
retry on a later opening after a short failure backoff, rather than waiting a day.
Mac installation restarts the app and requires a writable
app folder. Complete pending transfers before installing. The Mac updater keeps
the previous app in a `.boox-send-update.*` recovery folder beside the app.
From 1.0.7, the updater stages and verifies the replacement before quitting,
requires the new app to acknowledge startup, and restores/reopens the old app
when replacement or acknowledgement fails. Result logs live in
`~/Library/Application Support/BOOX Send/Updates`. This checks startup, not every
future feature or Bluetooth connection. Installing 1.0.7 from an older updater
uses that older updater's installation behavior; the improvements apply to
subsequent updates initiated by 1.0.7 or later.

**Do not uninstall first.** In-place updates preserve the setup code, selected
companion device, Bluetooth pairing, BOOX folder access, existing books, Mac
queue and Finder Quick Action. No new computer association is required. The
updater verifies release checksums; Android also requires the same signing key.
A source/debug Android build cannot automatically switch to the public release
key. Update such builds using the same key, without uninstalling. Sandboxed
Xcode builds may require a manual Mac installation; the release ZIP and local
installer produce the supported Mac updater build.

Users on **1.0.5 or earlier** need one normal in-place upgrade to 1.0.6 to get
the updater. Install the APK over the old app and run the Mac installer over
the existing installation; keep all app data. Future updates are available
inside the apps. Future protocol incompatibilities may require updating both
sides, but the updater does not regenerate the setup code.

## Privacy and security

There is no cloud file-transfer component, account, telemetry, or analytics.
While open, the apps can contact GitHub's public release API to check for updates
and download an update you approve. GitHub receives normal HTTPS request data
such as your IP address; books, setup codes and Bluetooth addresses are not sent.
The setup code
authenticates the application protocol with HMAC-SHA256. File contents are not
additionally encrypted at the application layer and rely on the paired
Bluetooth link. See [SECURITY.md](SECURITY.md).

## Uninstallation

```sh
./scripts/uninstall-macos.sh          # keep the queue and settings
./scripts/uninstall-macos.sh --purge  # move the queue and settings to Trash
./scripts/uninstall-boox.sh           # uninstall from the BOOX through ADB
```

Files already delivered to the `Books` folder are never removed by these
commands.

## License

[MIT](LICENSE). This project is unofficial and is not affiliated with ONYX,
BOOX, or Apple. BOOX is a trademark of its respective owner.
