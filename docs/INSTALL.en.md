# Installation and troubleshooting

## Choose a package

Choose the ZIP ending in **macOS-universal.zip** for both Quick Actions and Share.
Atoll is optional and off by default. Existing users can use **Check for Updates**
on either device. Mac 1.2 works with Android 1.1.0 and 1.2.0. Keep your pairing,
setup code and folder. Finish active transfers before updating.

### App-only installation for Atoll

Already paired? Update the Mac app and enable **BOOX → Settings → Show Share menu
transfers in Atoll**. Keep your existing receiver, pairing, setup code and folder.

For a first installation, pair the devices as in step 1 below. Open
`BOOX-Send-<version>-macOS-Atoll.zip`, drag `BOOX Send.app` to Applications
and launch it. The Share extension is inside the app. Skip the Finder workflow
installer and proceed to **BOOX → Settings** to choose your device and generate
the code. **Get the BOOX receiver** opens the release page with the Android APK.
Complete step 3, then follow the [Atoll setup and sharing guide](ATOLL.md).

Choose the complete package below if you also want the Finder Quick Action.

## Complete release installation

### 1. Pair Mac and BOOX

1. Turn on Bluetooth on the Mac and BOOX.
2. Pair both devices in their normal system Bluetooth settings.

### 2. Install and configure the Mac app

1. Download and extract `BOOX-Send-<version>-macOS-universal.zip`.
2. Right-click `Install.command` and choose **Open**. Enter an administrator
   password if macOS needs it to write to `/Applications`.
3. If macOS blocks the ad-hoc build, use **System Settings → Privacy & Security
   → Open Anyway** only if you trust the source. Never disable Gatekeeper.
4. Open **System Settings → General → Login Items & Extensions → Finder** and
   enable **Send to BOOX**. This step is required for the Finder menu item to
   work; installing the workflow does not guarantee macOS enables it.
5. Open BOOX Send from `/Applications`. Click **BOOX** in the menu bar, choose
   **Settings…**, select the paired BOOX, and click **Generate**. Keep the
   eight-character code for the BOOX setup.

The installer places the app in `/Applications` and `Send to BOOX.workflow` in
`~/Library/Services`. Existing versions are moved to Trash.

### 3. Install and configure the BOOX app

1. Download `BOOX-Send-android.apk` from the [stable release](https://github.com/Toricicim/Boox-Send/releases/latest).
2. Copy it to the BOOX and open it in the file manager. Allow installation from
   that source if Android asks. Alternatively, use Android Platform Tools:

```sh
adb devices
adb install -r BOOX-Send-android.apk
```

3. Open BOOX Send once, enter the Mac's eight-character code, and tap **Save
   Code**.
4. Tap **Choose Destination Folder**, choose `Books`, then approve **Use this
   folder**.
5. Tap **Associate Mac as Companion Device**, select your Mac from the list of
   already-paired devices, and approve the Android companion access prompt.
6. In BOOX app settings, disable **Freeze** for BOOX Send and enable **App
   Startup**. This permits brief boot and presence callbacks; it does not keep
   the file receiver continuously active.

### 4. Send a file

1. Wake the BOOX and turn on Bluetooth immediately before sending. On the
   tested Go 10.3 firmware, sleep can turn Bluetooth off; the app cannot wake
   the device or enable Bluetooth itself.
2. Select one or more regular files in Finder.
3. Right-click and choose **Quick Actions → Send to BOOX**.
4. The Quick Action opens the Mac app automatically. Normally you do not need
   to open the BOOX app; opening it starts a two-minute receiver as a fallback.
5. The small Mac panel shows the filename and byte progress for the entire
   queue. **Verifying on BOOX…** is not yet success; **Done** requires a verified
   result for every file. **BOOX → Show Transfer** reopens a hidden panel.
6. Jobs queued together use the same authenticated connection. Interrupted
   connections retry automatically a limited number of times with stable file
   IDs and saved per-file acknowledgements. A failed job does not block later
   pending work; use **Retry** for files that still need attention.
7. The BOOX receiver closes after the batch. The Mac app quits 60 seconds after
   processing becomes idle. Failed jobs remain on disk and are retried once
   when the app reopens. No retry process wakes a closed app.

## Source installation

Requirements are macOS 14+, Xcode Command Line Tools, and—when building the
BOOX app—JDK 17+, Android SDK 35, and `adb`.

```sh
xcode-select --install
./scripts/install-macos.sh
./scripts/install-boox.sh
```

## Updating and preserving setup

On 1.0.6+, use **BOOX menu → Check for Updates…** on Mac or **Check for Updates**
in the BOOX app. Both apps check only while already open, at most once per day
automatically; the manual button can check immediately. Neither app wakes up
for update checks. Downloads use internet; Bluetooth sending stays offline.

Approve the download and installation. On BOOX, enable **Allow from this source**
for BOOX Send if prompted, return to the app and approve Android's update dialog.
If you cancelled installation, tap **Check for Updates** again to retry.
From 1.0.7, you can use **Install Downloaded Update** to retry without a new
download, even without internet. The cached file is rechecked before installation.

Do not uninstall, clear app data, unpair devices or generate a new setup code.
The same app ID and signing key preserve the companion association, code,
destination folder permission and books. Mac updates keep preferences, queue
and the existing Quick Action; wait for active attempts to finish before updating.
Failed jobs are preserved and retried by the new Mac app.

Older apps need one manual in-place upgrade to 1.0.6 first. A source/debug BOOX
installation must keep its original signing key; if the updater reports a key
mismatch, keep the installation and rebuild/update with that key. Uninstalling
would remove setup and is not required for normal release-to-release updates.

The Mac app folder must be writable. If it is administrator-owned, use the
normal installer with an administrator account. A previous Mac app is retained
in `.boox-send-update.*` beside the app for recovery. The app checks downloads
before replacing the installed app and restores the previous app if replacement
or launch fails.
Updates started by 1.0.7+ first prepare the new app while the old app stays open,
then wait for the new app's startup acknowledgement. A failed transaction restores
and reopens the old app and reports the failure. Logs and results are in
`~/Library/Application Support/BOOX Send/Updates`. The first upgrade from an
older updater still uses that older updater's installation behavior.

## Finder action is missing

- Right-click a regular file; folders are not accepted.
- Look under the **Quick Actions** submenu.
- Enable **Send to BOOX** under **System Settings → General → Login Items &
  Extensions → Finder**.
- Refresh the service database:

  ```sh
  /System/Library/CoreServices/pbs -flush
  /System/Library/CoreServices/pbs -update
  ```

## Companion setup shows neighbours' devices or cannot find a paired Mac

- Update the BOOX APK to **1.0.5 or later**, using the APK from Releases.
  Earlier versions used an unrestricted nearby-device filter during setup.
- Keep Bluetooth on both devices and confirm the Mac appears in the BOOX's
  **paired devices** list in system Bluetooth settings.
- Tap **Associate Mac as Companion Device** and select your Mac. The app now
  requests companion access only for that device's Bluetooth address; the Mac
  does not need to be discoverable again.
- If the Mac is missing from the paired-device list, complete pairing in system
  Bluetooth settings first, then return to BOOX Send and try again.
- Do not approve companion access for an unfamiliar device. You do not need
  to uninstall the app or reset your saved code and destination folder to update.

## The BOOX does not wake

- Confirm that the devices are paired in both Bluetooth settings.
- Confirm that the same eight-character code is saved on both apps.
- Disable BOOX Freeze for BOOX Send and enable App Startup.
- The BOOX must be awake with Bluetooth enabled. If it has slept, wake it and
  check Bluetooth again before invoking the Finder action.
- Some BOOX firmware may require Location Services during the initial companion
  association. BOOX Send itself does not request location data.

Failed jobs stay in `~/Library/Application Support/BOOX Send/Queue`. The Mac
app exits after its idle delay, and the next **Send to BOOX** action opens it
and retries the queue.
