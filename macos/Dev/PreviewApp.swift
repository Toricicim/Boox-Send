// Isolated preview. Only an explicit device-test build reads the existing pairing.
import AppKit
import Foundation
import OSLog

@main
@MainActor
final class PreviewApp: NSObject, NSApplicationDelegate {
    static func main() {
        let delegate = PreviewApp()
        let app = NSApplication.shared
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

#if BOOX_DEVICE_TEST
    private let store = SharedQueue(root: FileManager.default.temporaryDirectory
        .appendingPathComponent("com.aliumutaltas.BooxSend.Dev/DeviceQueue", isDirectory: true))
    private lazy var coordinator = TransferCoordinator(store: store, notifyUser: false)
#else
    private let store = SharedQueue(root: FileManager.default.temporaryDirectory
        .appendingPathComponent("com.aliumutaltas.BooxSend.Dev/Queue", isDirectory: true))
    private lazy var coordinator = TransferCoordinator(store: store, configuration: { ("demo", "demo") },
        connectorFactory: { _ in PreviewReceiver() }, retryDelays: [], connectionWindow: 0, notifyUser: false)
#endif
    private let panel = TransferProgressPanel()
    private lazy var presentation = TransferPresentation(connect: {
        AtollConnection.makeIfRunning()
    }, display: { [weak self] in self?.panel.update($0, present: $1) })
    private var ready = false
    private var idleQuit: DispatchWorkItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        coordinator.onProgress = { [weak self] progress in
#if BOOX_DEVICE_TEST
            Logger(subsystem: "com.aliumutaltas.BooxSend.Dev", category: "device")
                .notice("Device transfer phase: \(progress.phase.rawValue, privacy: .public), remaining: \(progress.remainingFiles)")
            self?.presentation.update(progress)
#else
            var demo = progress
            demo.detail = "Simulation only · No Bluetooth transfer"
            self?.presentation.update(demo)
#endif
        }
        coordinator.onIdle = { [weak self] in
            guard let self else { return }
            let quit = DispatchWorkItem { NSApp.terminate(nil) }
            idleQuit = quit
            DispatchQueue.main.asyncAfter(deadline: .now() + 15, execute: quit)
        }
        panel.retry = { [weak self] in self?.start() }
        ready = true
        start()
    }

    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        do {
            _ = try store.enqueue(urls: filenames.map { URL(fileURLWithPath: $0) }, origin: .share)
            sender.reply(toOpenOrPrint: .success)
            if ready { start() }
        } catch {
            sender.reply(toOpenOrPrint: .failure)
            panel.update(TransferProgress(phase: .failed, detail: error.localizedDescription))
        }
    }

    private func start() {
        idleQuit?.cancel()
        coordinator.processQueue(retryFailed: true)
    }
}

#if !BOOX_DEVICE_TEST
// Simulate only the peer. The sender still exercises the actual queue and progress code.
private final class PreviewReceiver: TransferConnecting, TransferConnection {
    private var offer: FileOffer?
    func connect(completion: @escaping (Result<TransferConnection, Error>) -> Void) {
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) { completion(.success(self)) }
    }
    func close() {}
    func send(_ frame: Frame) throws {
        if frame.type == .fileOffer { offer = try JSONDecoder().decode(FileOffer.self, from: frame.payload) }
        if frame.type == .fileChunk, let offer {
            Thread.sleep(forTimeInterval: 4 / ceil(Double(max(1, offer.size)) / 16384))
        }
    }
    func wait(for expected: FrameType, timeout: TimeInterval) throws -> Frame {
        if expected == .helloAck { return try .json(.helloAck, HelloAck(accepted: true, message: nil)) }
        guard let offer else { throw BluetoothTransferError.protocolError("Missing demo offer") }
        if expected == .fileDecision {
            return try .json(.fileDecision, FileDecision(transferId: offer.transferId, accepted: true,
                destinationName: offer.name, resumeOffset: 0, message: nil))
        }
        Thread.sleep(forTimeInterval: 0.7)
        return try .json(.fileResult, FileResult(transferId: offer.transferId, success: true, message: nil))
    }
}
#endif
