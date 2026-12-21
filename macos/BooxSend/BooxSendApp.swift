import AppKit
import IOBluetooth
import SwiftUI
import UserNotifications
import OSLog

@main
struct BooxSendApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        Settings { SettingsView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private var idleQuitWorkItem: DispatchWorkItem?
    private let progressPanel = TransferProgressPanel()
    private lazy var presentation = TransferPresentation(
        useAtoll: { UserDefaults.standard.bool(forKey: AtollConnection.preference) },
        connect: { AtollConnection.makeIfRunning() },
        display: { [weak self] in self?.progressPanel.update($0, present: $1) }
    )
    private var transferProgress = TransferProgress()
    private let logger = Logger(subsystem: "com.aliumutaltas.BooxSend", category: "lifecycle")

    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        do {
            let urls = filenames.map { URL(fileURLWithPath: $0) }
            _ = try SharedQueue.shared.enqueue(urls: urls, origin: .share)
            sender.reply(toOpenOrPrint: .success)
            // During a cold launch the initial queue drain runs after the callbacks are installed.
            if statusItem != nil { queueChanged() }
        } catch {
            sender.reply(toOpenOrPrint: .failure)
            let content = UNMutableNotificationContent()
            content.title = "Could not send to BOOX"
            content.body = error.localizedDescription
            UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
            )
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        UpdateReceipt.startupAcknowledgement()
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "BOOX"
        rebuildMenu()
        AppUpdater.shared.onChange = { [weak self] in self?.rebuildMenu() }
        AppUpdater.shared.check(manual: false)
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(queueChanged(_:)), name: BooxConstants.queueNotification, object: nil
        )
        TransferCoordinator.shared.onIdle = { [weak self] in
            self?.coordinatorBecameIdle()
        }
        progressPanel.retry = { [weak self] in self?.retry() }
        TransferCoordinator.shared.onProgress = { [weak self] progress in
            guard let self else { return }
            self.transferProgress = progress
            self.presentation.update(progress)
            self.rebuildMenu()
            if progress.isActive { self.cancelAutomaticQuit() }
        }
        NSAppleEventManager.shared().setEventHandler(
            self, andSelector: #selector(handleURL(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL)
        )
        TransferCoordinator.shared.processQueue(retryFailed: true)

        let defaults = UserDefaults(suiteName: BooxConstants.appGroup)
        let deviceAddress = defaults?.string(forKey: "deviceAddress")
        let setupCode = defaults?.string(forKey: "setupCode")
        if deviceAddress.isNilOrEmpty || setupCode.isNilOrEmpty {
            DispatchQueue.main.async { [weak self] in self?.openSettings() }
        }
        UpdateReceipt.reportPendingResult()
    }

    @objc private func queueChanged(_ notification: Notification? = nil) {
        cancelAutomaticQuit()
        if let jobs = try? SharedQueue.shared.jobs() {
            transferProgress.remainingFiles = jobs.filter { $0.state != .completed }.reduce(0) { $0 + $1.remainingFiles.count }
            transferProgress.failedFiles = jobs.filter { $0.state == .failed }.reduce(0) { $0 + $1.remainingFiles.count }
        }
        rebuildMenu()
        TransferCoordinator.shared.processQueue(retryFailed: notification?.userInfo?["retryFailed"] as? Bool == true)
    }

    private func coordinatorBecameIdle() {
        DispatchQueue.main.async { [weak self] in
            self?.rebuildMenu()
            if !TransferCoordinator.shared.isProcessing { self?.scheduleAutomaticQuit() }
        }
    }

    @objc private func handleURL(_ event: NSAppleEventDescriptor, withReplyEvent reply: NSAppleEventDescriptor) {
        if let value = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
           URL(string: value)?.host == "settings" {
            openSettings()
            return
        }
#if BOOX_LOCAL_SMOKE_TEST
        if let value = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
           URL(string: value)?.host == "smoketest" {
            enqueueSmokeTest()
        }
#endif
        queueChanged()
    }

#if BOOX_LOCAL_SMOKE_TEST
    private func enqueueSmokeTest() {
        let source = FileManager.default.temporaryDirectory.appendingPathComponent("BOOX-Send-Test.txt")
        do {
            try Data("BOOX Send Bluetooth smoke test.\n".utf8).write(to: source, options: .atomic)
            _ = try SharedQueue.shared.enqueue(urls: [source])
            try? FileManager.default.removeItem(at: source)
        } catch {
            try? FileManager.default.removeItem(at: source)
        }
    }
#endif

    @objc private func retry() {
        cancelAutomaticQuit()
        TransferCoordinator.shared.processQueue(retryFailed: true)
    }
    @objc private func showProgress() { progressPanel.show() }
    @objc private func openSettings() {
        logger.notice("Opening settings window")
        if settingsWindow == nil {
            let controller = NSHostingController(rootView: SettingsView())
            let window = NSWindow(contentViewController: controller)
            window.title = "BOOX Send Settings"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
    @objc private func quit() { NSApp.terminate(nil) }
    @objc private func checkForUpdates() { AppUpdater.shared.check(manual: true) }

    private func rebuildMenu() {
        guard statusItem != nil else { return }
        let menu = NSMenu()
        let count = NSMenuItem(title: "Queued files: \(transferProgress.remainingFiles) · Needs attention: \(transferProgress.failedFiles)", action: nil, keyEquivalent: "")
        count.isEnabled = false
        menu.addItem(count)
        menu.addItem(item("Show Transfer", action: #selector(showProgress), key: ""))
        let retryItem = item("Retry", action: #selector(retry), key: "r")
        retryItem.isEnabled = !TransferCoordinator.shared.isProcessing && transferProgress.remainingFiles > 0
        menu.addItem(retryItem)
        statusItem?.button?.title = transferProgress.isActive ? "BOOX ↑" : transferProgress.phase == .failed ? "BOOX !" : "BOOX"
        menu.addItem(item("Settings…", action: #selector(openSettings), key: ","))
        let updateTitle = AppUpdater.shared.availableVersion.map { "Update to \($0)…" } ?? "Check for Updates…"
        let updateItem = item(AppUpdater.shared.isBusy ? "Checking / downloading update…" : updateTitle,
                              action: #selector(checkForUpdates), key: "")
        updateItem.isEnabled = !AppUpdater.shared.isBusy
        menu.addItem(updateItem)
        menu.addItem(.separator())
        menu.addItem(item("Quit", action: #selector(quit), key: "q"))
        statusItem.menu = menu
    }

    private func cancelAutomaticQuit() {
        idleQuitWorkItem?.cancel()
        idleQuitWorkItem = nil
    }

    private func scheduleAutomaticQuit() {
        cancelAutomaticQuit()
        logger.notice("Automatic quit scheduled after 60 idle seconds")
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if TransferCoordinator.shared.isProcessing { return }
            if AppUpdater.shared.isBusy || NSApp.windows.contains(where: { $0.isVisible && $0.canBecomeKey }) {
                self.logger.notice("Automatic quit postponed while a window is visible")
                self.scheduleAutomaticQuit()
            } else {
                self.logger.notice("Terminating after 60 idle seconds")
                NSApp.terminate(nil)
            }
        }
        idleQuitWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 60, execute: workItem)
    }

    private func item(_ title: String, action: Selector, key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }
}

private extension Optional where Wrapped == String {
    var isNilOrEmpty: Bool { self?.isEmpty != false }
}

struct SettingsView: View {
    @AppStorage(AtollConnection.preference) private var atollEnabled = false
    @StateObject private var config = ConfigurationStore.shared

    var body: some View {
        Form {
            Picker("Paired BOOX", selection: $config.deviceAddress) {
                Text("Select a device").tag("")
                ForEach(config.pairedDevices, id: \.addressString) { device in
                    Text(device.name ?? device.addressString ?? "Bluetooth device")
                        .tag(device.addressString ?? "")
                }
            }
            HStack {
                TextField("Setup code", text: $config.setupCode).textFieldStyle(.roundedBorder)
                Button("Generate") { config.generateCode() }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("On your BOOX, install the receiver APK, enter this code, choose a folder and associate this Mac.")
                    .fixedSize(horizontal: false, vertical: true)
                Link("Get the BOOX receiver", destination: URL(string: "https://github.com/Toricicim/Boox-Send/releases/latest")!)
            }
            .font(.callout)
            Divider()
            Toggle("Show Share menu transfers in Atoll", isOn: $atollEnabled)
                .onChange(of: atollEnabled) { _, enabled in
                    if enabled { AtollConnection.resetRequestForRunningHost() }
                }
            Text("Quick Actions always open the transfer window. When this setting is on, Share uses the notch. If Atoll is closed, choose BOOX → Show Transfer for details.")
                .font(.footnote).foregroundStyle(.secondary)
            Text("In Finder, choose Share → BOOX Send. In Atoll’s Shelf, select System Share Menu or BOOX Send if listed.")
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(width: 520)
    }
}
