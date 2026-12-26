# BOOX Go 10.3 hardware acceptance test

## Stable release checklist

Record the commit and SHA-256 digests of all three packages. Repeat the
affected checks if a package changes. Use disposable files for transfers.

- [ ] Run CI, the Mac updater and rollback tests, and the Android unit tests.
- [ ] Verify that both ZIPs contain the same universal Mac app and Share
  extension. Check the installer and Finder workflow in the full ZIP.
- [ ] Verify the new APK against the previous stable APK. Check its package
  name, signing certificate, increasing version code and matching version name.
- [ ] On a Mac without Atoll, install the universal package. Send a file via
  Quick Actions and two more via Share. Check that each action shows the
  window and each file arrives once with its original contents.
- [ ] Upgrade an existing Mac and BOOX in place. Keep the previous device,
  code, destination and queued jobs. Confirm that a Mac running the new build
  can also send to the previous stable receiver.
- [ ] Enable Atoll progress. Check Finder Share and the Shelf via System Share
  Menu. Confirm that Share uses the notch and Quick Actions still open the
  window. Close Atoll during a transfer and check BOOX → Show Transfer.
- [ ] Test a retry after a Bluetooth interruption and verify the received
  bytes. See the hardware scenarios below for wake-up and power checks.
- [ ] After publishing, check that both apps offer the intended version from
  the previous stable release and that the new version reports up to date.

## Device scenarios

Run these checks before treating background delivery as reliable. BOOX firmware
power management is outside the Android compatibility contract and cannot be
validated in an emulator.

## First setup

1. Pair Mac and BOOX in the system Bluetooth settings.
2. Complete BOOX Send setup and companion association.
3. Disable Freeze for BOOX Send and enable App Startup.
4. Leave **Stay active in the background** off for the first test.
5. Keep the BOOX awake and confirm that Bluetooth remains enabled.

## Presence and wake tests

1. Force-stop neither app. Swipe BOOX Send away, keep the BOOX awake with
   Bluetooth enabled, and wait ten minutes.
2. Right-click a 1 KiB text file on the Mac and choose **Quick Actions > Send
   to BOOX**.
3. Confirm that the file is delivered without opening the BOOX app. Automatic
   boot mode can run without a persistent foreground notification.
4. Let the BOOX sleep, wake it manually, re-enable Bluetooth if the firmware
   turned it off, and repeat the transfer.
5. If the companion callback is suppressed, enable BOOX's **Stay active in the
   background** setting and repeat. Do not add polling or a periodic worker.

## Transfer tests

- Send empty, 1 KiB, 1 MiB, and 20 MiB files.
- Send multiple files with the same basename and verify `(1)`, `(2)` naming.
- Disable Bluetooth halfway through a 20 MiB transfer, enable it again, then use
  **Retry** on the Mac. Verify that the partial transfer resumes.
- Disconnect immediately after BOOX commits the file but before Mac receives
  the result; retry and verify no duplicate is created.
- Fill BOOX storage and verify the Mac retains the failed queue item.
- Test Turkish and composed/decomposed Unicode filenames.

## Idle power check

With the Mac absent, use Android developer tools or BOOX battery statistics to
confirm that BOOX Send has no scheduled job, alarm, periodic wake-up, or
Bluetooth scan, running receiver service, or open RFCOMM socket. During a send
attempt, a temporary receiver is expected to stop immediately after success or
after a two-minute idle window. Bluetooth being enabled has its own baseline
cost.
