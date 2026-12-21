import AppKit
import UniformTypeIdentifiers

enum ShareInput {
    enum Invalid: LocalizedError {
        case files, application
        var errorDescription: String? {
            switch self {
            case .files: return "Select 1–50 local files. Folders, aliases, links and text are not supported."
            case .application: return "The BOOX Send application could not be found."
            }
        }
    }

    static func fileURL(_ item: NSURL?) throws -> URL {
        guard let url = item?.filePathURL, url.isFileURL else { throw Invalid.files }
        return url
    }

    static func validate(_ urls: [URL]) throws {
        guard (1...50).contains(urls.count) else { throw Invalid.files }
        for url in urls {
            guard url.isFileURL else { throw Invalid.files }
            let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .isAliasFileKey]
            let values = try url.resourceValues(forKeys: keys)
            guard values.isRegularFile == true, values.isSymbolicLink != true,
                  values.isAliasFile != true else { throw Invalid.files }
        }
    }

    // Use the containing app, even if a different release is registered with Launch Services.
    static func containingApp(for plugin: Bundle) throws -> URL {
        let app = plugin.bundleURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        guard app.pathExtension == "app",
              let pluginID = plugin.bundleIdentifier, pluginID.hasSuffix(".Share") else {
            throw Invalid.application
        }
        let id = String(pluginID.dropLast(".Share".count))
        let current = NSWorkspace.shared.urlsForApplications(withBundleIdentifier: id)
        guard current.contains(where: { $0.path == app.path }) else { throw Invalid.application }
        return app
    }
}

@objc(BooxShareViewController)
final class ShareViewController: NSViewController {
    private var started = false

    override func loadView() {
        let label = NSTextField(labelWithString: "Opening BOOX Send…")
        label.alignment = .center
        label.frame = NSRect(x: 0, y: 0, width: 240, height: 40)
        view = label
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        guard let context = extensionContext, !started else { return }
        started = true
        Task {
            do {
                let app = try ShareInput.containingApp(for: Bundle.main)
                let providers = context.inputItems.compactMap { $0 as? NSExtensionItem }.flatMap { $0.attachments ?? [] }
                let type = UTType.fileURL.identifier
                guard (1...50).contains(providers.count),
                      providers.allSatisfy({ $0.hasItemConformingToTypeIdentifier(type) }) else {
                    throw ShareInput.Invalid.files
                }
                var files: [URL] = []
                var accessed: [URL] = []
                defer { accessed.forEach { $0.stopAccessingSecurityScopedResource() } }
                for provider in providers {
                    let url: URL = try await withCheckedThrowingContinuation { continuation in
                        provider.loadObject(ofClass: NSURL.self) { item, error in
                            if let error { continuation.resume(throwing: error); return }
                            continuation.resume(with: Result { try ShareInput.fileURL(item as? NSURL) })
                        }
                    }
                    if url.startAccessingSecurityScopedResource() { accessed.append(url) }
                    files.append(url)
                }
                try ShareInput.validate(files)
                // Only the app stages data. Pass file URLs through Launch Services, never a URL scheme.
                let config = NSWorkspace.OpenConfiguration()
                config.activates = false
                _ = try await NSWorkspace.shared.open(files, withApplicationAt: app, configuration: config)
                context.completeRequest(returningItems: [], completionHandler: nil)
            } catch {
                context.cancelRequest(withError: error)
            }
        }
    }
}
