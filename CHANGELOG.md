# Changelog

All notable changes are documented here. This project follows Semantic
Versioning where practical.

## 1.2.0

- Send 1–50 local files through Finder → Share → BOOX Send. The existing
  Quick Action keeps its progress window.
- Optionally show Share progress in Atoll. Use System Share Menu in Atoll
  3.1.0, or use Finder if the Shelf does not respond.
- Choose the universal Mac package for both Finder actions. The app-only
  package includes Share and leaves installed Quick Actions intact.
- Upgrade from Mac 1.1.0 or 1.2.0 beta 1 in place. The Android 1.2.0 package
  increments the receiver version for in-app updates. The Bluetooth protocol
  is unchanged and Mac 1.2.0 also works with the 1.1.0 receiver.

## 1.2.0-beta.1 - 2026-12-21

This macOS beta works with the stable 1.1.0 BOOX receiver. Existing users can
keep their setup code, Bluetooth pairing and destination folder.

- Ship an app-only Mac archive for Atoll users and link to the Android receiver
  from Mac settings. Keep the original package for Quick Action installations.
- Add a file-only macOS Share extension alongside the Finder Quick Action.
- Show optional Atoll live activities for Share jobs. Keep the transfer window
  manual in this mode, even after a disconnect. Quick Action jobs still open
  the regular window. Preserve this choice across retries and mixed queues.
- Add isolated preview and device-test builds and regression tests for file
  selection, live activity privacy, progress and fallback behavior.
- Let beta users update to the matching stable release when it ships. Stable
  users continue to receive only stable releases.

## 1.1.0 - 2026-10-22

- Add a minimal non-activating Mac transfer panel with whole-queue byte progress,
  filename, reconnect/verification states, and receiver-confirmed **Done**.
- Reuse one authenticated connection across pending jobs instead of closing the
  BOOX receiver between files. Guard reentrant connection/SDP callbacks so they
  cannot restart discovery or open duplicate channels.
- Automatically retry interrupted sessions with bounded backoff and stable IDs;
  persist each verified file so confirmed files are not replayed after a restart.
- Isolate failed jobs, continue later pending work, refresh live file counts,
  preserve high-resolution job order, and prevent automatic quit during transfers.
- Deduplicate unchanged still-queued files across concurrent Finder helpers and
  clean up incomplete staging safely without touching source files.
- Do not re-arm the BOOX idle timeout when companion events arrive during an
  active transfer. No new permanent services or periodic wake-ups are added.
- Add hardware-independent regression tests for retry, batching, progress,
  failure isolation, queue compatibility, staging cleanup, and Bluetooth reentrancy.

## 1.0.7 - 2026-10-12

- Always fetch fresh release metadata for manual update checks. Failed automatic
  checks can retry on a later app opening, without adding scheduled wake-ups.
- Keep BOOX downloads in application-scoped state, detach paused setup screens,
  prevent overlapping operations and replace cached APKs atomically.
- Reuse verified downloaded APKs, including after setup-screen recreation; add
  **Install Downloaded Update** and recover from damaged cached files.
- Prepare Mac replacements before quitting, record persistent install results,
  require a startup acknowledgement, and restore/reopen the previous app on failure.
- Add real Mac installer success/crash/cancellation tests and isolated Go 10.3
  updater tests covering native APK signatures, cache reuse, observer replacement,
  invalid checksums, fresh metadata and FileProvider access.

## 1.0.6 - 2026-10-12

- Add in-app update checks, downloads and user-approved installation on Mac and
  BOOX. Automatic checks run at most once per day while the app is already open;
  no update scheduler, boot check or background wake-up is added.
- Verify GitHub release SHA-256 checksums and reject downgrades; the BOOX updater
  also verifies the APK package, version and signing certificate before installation.
- Preserve setup codes, selected companion devices, folder grants, files and Mac
  queue/Quick Action configuration by updating in place, without uninstalling.
- Retain the previous Mac app for recovery and block installation when Mac queue
  transfer attempts or a BOOX Bluetooth transfer are active. Failed queue jobs
  survive updates so they can be retried with the new version.

## 1.0.5 - 2026-10-12

- Select the Mac from already-paired Bluetooth devices before requesting
  Companion access. Filter the system request by its exact Bluetooth address
  so unpaired nearby devices cannot trigger unrelated permission prompts.
- Reuse an existing association for the selected Mac and preserve the selection
  across setup screen recreation.
- Stop recovering an arbitrary first association left by the old broad scan.

## 1.0.4 - 2026-09-01

- Fix the Mac menu bar **Settings…** action on current macOS versions.
- Show the settings window automatically on first launch when the BOOX device
  or setup code has not been configured.
- Clarify that the BOOX must be awake with Bluetooth enabled before sending.

## 1.0.3 - 2026-09-01

- Translate the Mac app, BOOX app, Finder Quick Action, notifications, and
  installers to English.
- Rename the Finder Quick Action to **Send to BOOX** and migrate the previous
  Turkish workflow during installation.
- Automatically quit the Mac menu bar app 60 seconds after transfer processing
  becomes idle, while preserving failed queue jobs for the next launch.
- Wake the temporary BOOX receiver from the paired Mac's protected Bluetooth
  connection event, with Companion presence as a second event-driven path.
- Make opening the BOOX setup app start the same two-minute receiver window as
  a manual fallback, and reset failed Mac Bluetooth links between retries.
- Expand the installation, Quick Action enablement, lifecycle, and battery
  documentation.

## 1.0.2 - 2026-08-28

- Restore Companion Device presence observation after a BOOX reboot without
  opening the app.
- Use the system-bound `CompanionDeviceService` callback to start a temporary
  RFCOMM receiver, then stop it after a completed transfer or a two-minute idle
  window.
- Remove the permanent receiver process, foreground notification, Bluetooth
  polling, and periodic wake-up loop.

## 1.0.1 - 2026-08-28

- Added a BOOX boot receiver and automatic listener startup attempt.
- Reopen the RFCOMM server after transient Bluetooth stack failures.
- Reuse one destination file descriptor per transfer, substantially improving
  transfer speed while preserving resumable partial files.

## 1.0.0 - 2026-08-25

- Added Finder **BOOX’a Gönder** Quick Action.
- Added a macOS Bluetooth RFCOMM sender with a persistent retry queue.
- Added an Android 12+ BOOX receiver using Companion Device presence events.
- Added resumable, authenticated transfers with SHA-256 verification.
- Added local installers, universal macOS packaging, ADB installation, and CI.
