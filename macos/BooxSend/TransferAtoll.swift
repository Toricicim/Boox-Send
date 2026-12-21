import AppKit

// Only the phase and aggregate fraction cross the process boundary. Never
// serialize TransferProgress, which also contains filenames and error details.
struct AtollSnapshot: Equatable {
    let phase: TransferProgress.Phase
    let fraction: Double

    init(_ progress: TransferProgress) {
        phase = progress.phase
        fraction = progress.fraction
    }

    func descriptor(bundleID: String) -> [String: Any] {
        let symbol: String
        switch phase {
        case .done: symbol = "checkmark.circle.fill"
        case .failed: symbol = "exclamationmark.circle.fill"
        case .connecting, .retrying: symbol = "antenna.radiowaves.left.and.right"
        case .verifying: symbol = "checkmark.shield"
        default: symbol = "arrow.up.doc.fill"
        }
        let color: [String: Double] = phase == .failed
            ? ["red": 1, "green": 0.32, "blue": 0.22, "alpha": 1]
            : ["red": 0.32, "green": 0.91, "blue": 0.65, "alpha": 1]
        let icon: [String: Any] = ["type": "symbol", "name": symbol, "size": 17, "weight": "semibold"]
        let demo = bundleID.hasSuffix(".Dev")
        var result: [String: Any] = [
            "id": "boox-transfer", "bundleIdentifier": bundleID, "priority": "normal",
            "title": demo ? "BOOX Send Dev" : "BOOX Send", "subtitle": TransferProgress(phase: phase).title,
            "leadingIcon": icon, "accentColor": color, "allowsMusicCoexistence": true,
            "progress": fraction, "sneakPeekConfig": ["enabled": true, "duration": 1.5, "showOnUpdate": false]
        ]
        if phase == .sending || phase == .preparing {
            result["trailingContent"] = ["type": "none"]
            result["progressIndicator"] = ["type": "percentage", "font": [
                "size": 13, "weight": "semibold", "design": "default", "isMonospacedDigit": true
            ]] as [String: Any]
        } else {
            result["trailingContent"] = ["type": "icon", "icon": icon] as [String: Any]
        }
        return result
    }
}

@MainActor
protocol TransferActivity: AnyObject {
    func publish(_ snapshot: AtollSnapshot) async throws
    func dismiss() async
    func close()
}

/// The small live-activity subset of AtollRPC, for both Swift CLI and Xcode builds.
@MainActor
final class AtollConnection: TransferActivity {
    static let preference = "showTransfersInAtoll"
    static let releaseHost = "com.Ebullioscopic.Atoll"
    static let debugHost = releaseHost + ".dev"

    // Each Atoll installation keeps its own client authorization registry.
    // Preserve the original key for the release app, including revoked clients.
    static func requestKey(for host: String) -> String {
        host == releaseHost ? "requestedAtollAccess" : "requestedAtollAccess." + host
    }

    static func resetRequestForRunningHost() {
        guard let host = runningHost else { return }
        UserDefaults.standard.removeObject(forKey: requestKey(for: host))
    }

    private static var runningHost: String? {
        [releaseHost, debugHost].first {
            !NSRunningApplication.runningApplications(withBundleIdentifier: $0).isEmpty
        }
    }

    private let authorizationKey: String
    private let bundleID: String
    private let socket: URLSessionWebSocketTask
    private var presented = false
    private let defaults: UserDefaults

    init(bundleID: String, host: String, defaults: UserDefaults = .standard) {
        self.authorizationKey = Self.requestKey(for: host)
        self.bundleID = bundleID
        self.defaults = defaults
        socket = URLSession.shared.webSocketTask(with: URL(string: "ws://127.0.0.1:9020")!)
        socket.maximumMessageSize = 64 * 1024
        socket.resume()
    }

    static func makeIfRunning() -> TransferActivity? {
        guard let id = Bundle.main.bundleIdentifier, let host = runningHost else { return nil }
        return AtollConnection(bundleID: id, host: host)
    }

    func publish(_ snapshot: AtollSnapshot) async throws {
        if !presented {
            // Never request access again automatically after the user revokes it.
            let checkOnly = defaults.bool(forKey: authorizationKey)
            let reply = try await call(checkOnly ? "checkAuthorization" : "requestAuthorization")
            defaults.set(true, forKey: authorizationKey)
            guard reply["authorized"] as? Bool == true else { throw Failure.denied }
        }
        let result = try await call(presented ? "updateLiveActivity" : "presentLiveActivity",
                                    ["descriptor": snapshot.descriptor(bundleID: bundleID)])
        guard result["success"] as? Bool == true else { throw Failure.rejected }
        presented = true
    }

    func dismiss() async {
        if presented {
            _ = try? await call("dismissLiveActivity", ["activityID": "boox-transfer"])
            presented = false
        }
        close()
    }

    func close() { socket.cancel(with: .goingAway, reason: nil) }

    private enum Failure: Error { case denied, rejected, malformed }
    private func call(_ method: String, _ parameters: [String: Any] = [:]) async throws -> [String: Any] {
        var params = parameters
        params["bundleIdentifier"] = bundleID
        let id = UUID().uuidString
        let request: [String: Any] = ["jsonrpc": "2.0", "id": id, "method": "atoll." + method, "params": params]
        let data = try JSONSerialization.data(withJSONObject: request)
        let timeout = Task { [socket] in
            try await Task.sleep(nanoseconds: 1_000_000_000)
            socket.cancel(with: .goingAway, reason: nil)
        }
        defer { timeout.cancel() }
        try await socket.send(.string(String(decoding: data, as: UTF8.self)))
        while true {
            let data: Data
            switch try await socket.receive() {
            case .data(let bytes): data = bytes
            case .string(let text): data = Data(text.utf8)
            @unknown default: throw Failure.malformed
            }
            guard let message = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw Failure.malformed
            }
            if message["method"] as? String == "atoll.authorizationDidChange",
               (message["params"] as? [String: Any])?["isAuthorized"] as? Bool == false {
                throw Failure.denied
            }
            if message["id"] as? String != id { continue } // e.g. activityDidDismiss
            guard let result = message["result"] as? [String: Any] else { throw Failure.rejected }
            return result
        }
    }
}
