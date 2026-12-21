import Foundation
import OSLog

/// One serialized, coalesced live activity per queue drain. UI and network
/// availability never participate in the Bluetooth worker's completion path.
@MainActor
final class TransferPresentation {
    private let connect: () -> TransferActivity?
    private let display: (TransferProgress, Bool) -> Void
    private var activity: TransferActivity?
    private var latest = TransferProgress()
    private var sent: AtollSnapshot?
    private var worker: Task<Void, Never>?
    private var dismissal: Task<Void, Never>?
    private let logger = Logger(subsystem: "com.aliumutaltas.BooxSend", category: "atoll")

    init(connect: @escaping () -> TransferActivity?, display: @escaping (TransferProgress, Bool) -> Void) {
        self.connect = connect
        self.display = display
    }

    func update(_ progress: TransferProgress) {
        guard progress.phase != .idle else { return }
        let starting = !latest.isActive && progress.isActive
        latest = progress
        if starting {
            dismissal?.cancel()
            sent = nil
            if activity == nil { activity = connect() }
        }
        display(progress, activity == nil || progress.phase == .failed)
        guard let activity, worker == nil else { return }
        worker = Task { [weak self] in await self?.sendUpdates(to: activity) }
    }

    private func sendUpdates(to service: TransferActivity) async {
        defer { worker = nil }
        do {
            while activity === service {
                let next = AtollSnapshot(latest)
                if next == sent { return }
                try await service.publish(next)
                sent = next
                logger.debug("Atoll acknowledged \(next.phase.rawValue, privacy: .public)")
                if !latest.isActive, next == AtollSnapshot(latest) {
                    dismissal = Task { [weak self] in
                        try? await Task.sleep(nanoseconds: 2_500_000_000)
                        guard !Task.isCancelled, let self, self.activity === service else { return }
                        self.activity = nil
                        self.sent = nil
                        await service.dismiss()
                    }
                    return
                }
                try await Task.sleep(nanoseconds: 200_000_000)
            }
        } catch {
            guard activity === service else { return }
            logger.notice("Atoll unavailable, showing the transfer panel")
            activity = nil
            sent = nil
            display(latest, true)
            Task { await service.dismiss() }
        }
    }
}
