import AppKit

@MainActor
private final class Activity: TransferActivity {
    enum Failure: Error { case unavailable }
    var snapshots: [AtollSnapshot] = []
    var unavailable = false
    var dismissed = false
    func publish(_ snapshot: AtollSnapshot) async throws {
        if unavailable { throw Failure.unavailable }
        snapshots.append(snapshot)
    }
    func dismiss() async { dismissed = true }
    func close() {}
}

@main
private struct AtollTests {
    static func checkFiles() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments[1])
        let file = root.appendingPathComponent("Çalışma 1.pdf")
        let link = root.appendingPathComponent("link.pdf")
        try Data("test".utf8).write(to: file)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: file)
        let local = try ShareInput.fileURL(file as NSURL)
        try ShareInput.validate([local])
        try ShareInput.validate(Array(repeating: local, count: 50))
        let web = URL(string: "https://example.com/")!
        precondition((try? ShareInput.fileURL(web as NSURL)) == nil)
        let invalid: [[URL]] = [[], [root], [file, root], [link], [web], Array(repeating: file, count: 51)]
        for urls in invalid {
            do {
                try ShareInput.validate(urls)
                fatalError("Invalid selection accepted")
            } catch ShareInput.Invalid.files {}
        }
    }

    static func checkPrivacy() throws {
        let progress = TransferProgress(phase: .sending, filename: "do-not-share.pdf", sentBytes: 100,
                                        totalBytes: 100, detail: "private-error")
        let snapshot = AtollSnapshot(progress)
        let payload = snapshot.descriptor(bundleID: "com.example.test")
        let bytes = try JSONSerialization.data(withJSONObject: payload)
        let json = String(decoding: bytes, as: UTF8.self)
        precondition(!json.contains(progress.filename) && !json.contains(progress.detail))
        precondition(snapshot.fraction == 0.99 && payload["progressIndicator"] != nil)
        let verified = AtollSnapshot(TransferProgress(phase: .done))
        precondition(verified.fraction == 1 && verified.descriptor(bundleID: "test")["progressIndicator"] == nil)
    }

    @MainActor
    static func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<200 {
            if condition() { return }
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        fatalError("Timed out waiting for the activity")
    }

    @MainActor
    static func main() async throws {
        try checkFiles()
        try checkPrivacy()
        var panel = false
        let fallback = TransferPresentation(connect: { nil }, display: { _, show in panel = show })
        fallback.update(TransferProgress(phase: .connecting))
        precondition(panel)

        let service = Activity()
        let live = TransferPresentation(connect: { service }, display: { _, show in panel = show })
        live.update(TransferProgress(phase: .connecting))
        try await waitUntil { service.snapshots.count == 1 }
        precondition(!panel)
        for count in 1...100 {
            live.update(TransferProgress(phase: .sending, sentBytes: UInt64(count), totalBytes: 100))
        }
        try await waitUntil { service.snapshots.last?.phase == .sending }
        precondition(service.snapshots.count == 2 && service.snapshots.last?.fraction == 0.99)
        live.update(TransferProgress(phase: .done))
        try await waitUntil { service.snapshots.last?.phase == .done }
        live.update(TransferProgress(phase: .connecting))
        live.update(TransferProgress(phase: .done))
        try await waitUntil { service.dismissed }
        precondition(!panel)

        for rejectInitially in [true, false] {
            let lost = Activity()
            lost.unavailable = rejectInitially
            let connection = TransferPresentation(connect: { lost }, display: { _, show in panel = show })
            connection.update(TransferProgress(phase: .connecting))
            if !rejectInitially {
                try await waitUntil { !lost.snapshots.isEmpty }
                lost.unavailable = true
                connection.update(TransferProgress(phase: .sending))
            }
            try await waitUntil { panel && lost.dismissed }
        }
        let error = TransferPresentation(connect: { Activity() }, display: { _, show in panel = show })
        error.update(TransferProgress(phase: .connecting))
        error.update(TransferProgress(phase: .failed))
        precondition(panel)
        print("PASS: share validation, privacy, coalescing, restart, dismissal and fallback")
    }
}
