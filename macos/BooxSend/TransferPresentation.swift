import Foundation
import OSLog

/// Select the UI from the active job, even when several entry points share one
/// Bluetooth session. No presentation callback blocks the Bluetooth worker.
@MainActor
final class TransferPresentation {
    private let useAtoll: () -> Bool
    private let connect: () -> TransferActivity?
    private let display: (TransferProgress, Bool) -> Void
    private var activity: TransferActivity?
    private var retiring: [TransferActivity] = []
    private var latest = TransferProgress()
    private var sent: AtollSnapshot?
    private var worker: Task<Void, Never>?
    private var dismissal: Task<Void, Never>?
    private var inNotch = false
    private let logger = Logger(subsystem: "com.aliumutaltas.BooxSend", category: "atoll")

    init(useAtoll: @escaping () -> Bool = { true }, connect: @escaping () -> TransferActivity?,
         display: @escaping (TransferProgress, Bool) -> Void) {
        self.useAtoll = useAtoll
        self.connect = connect
        self.display = display
    }

    func update(_ progress: TransferProgress) {
        guard progress.phase != .idle else { return }
        let wantsNotch = progress.origin == .share && useAtoll()
        let starting = wantsNotch && (!inNotch || (!latest.isActive && progress.isActive))
        latest = progress
        inNotch = wantsNotch
        if !inNotch {
            retireActivity()
        } else if starting {
            dismissal?.cancel()
            sent = nil
            if activity == nil { activity = connect() }
        }
        // If Atoll disconnects, keep the window manual for the whole Share job.
        display(progress, !inNotch)
        scheduleUpdates()
    }

    private func retireActivity() {
        guard let activity else { return }
        dismissal?.cancel()
        retiring.append(activity)
        self.activity = nil
        sent = nil
    }

    private func scheduleUpdates() {
        guard worker == nil, activity != nil || !retiring.isEmpty else { return }
        worker = Task { [weak self] in await self?.sendUpdates() }
    }

    private func sendUpdates() async {
        defer { worker = nil }
        // Dismiss and publish on one worker. A delayed dismissal for an earlier
        // job must never close a new activity that uses the same identifier.
        while true {
            if !retiring.isEmpty {
                let previous = retiring.removeFirst()
                await previous.dismiss()
                continue
            }
            guard let service = activity else { return }
            let next = AtollSnapshot(latest)
            if next == sent { return }
            do {
                try await service.publish(next)
            } catch {
                if activity === service {
                    logger.notice("Atoll unavailable, keeping transfer details in the menu")
                    retireActivity()
                }
                continue
            }
            guard activity === service else { continue }
            sent = next
            logger.debug("Atoll acknowledged \(next.phase.rawValue, privacy: .public)")
            if !latest.isActive, next == AtollSnapshot(latest) {
                dismissal = Task { [weak self] in
                    try? await Task.sleep(nanoseconds: 2_500_000_000)
                    guard !Task.isCancelled, let self, self.activity === service else { return }
                    self.retireActivity()
                    self.scheduleUpdates()
                }
                return
            }
            try? await Task.sleep(nanoseconds: 200_000_000)
        }
    }
}
