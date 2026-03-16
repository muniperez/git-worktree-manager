import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var mainWindowController: MainWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if #available(macOS 10.12, *) {
            NSWindow.allowsAutomaticWindowTabbing = false
        }

        applyAppIconIfAvailable()

        let runner = GitCommandRunner()
        let repositoryDiscovery = RepositoryDiscoveryService(runner: runner)
        let repositoryStore = ActiveRepositoryStore()
        let worktreeService = WorktreeService(runner: runner)

        let controller = MainWindowController(
            repositoryDiscovery: repositoryDiscovery,
            repositoryStore: repositoryStore,
            worktreeService: worktreeService
        )
        self.mainWindowController = controller
        controller.showWindow(nil)
        DispatchQueue.main.async {
            controller.start()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private func applyAppIconIfAvailable() {
        let fileManager = FileManager.default

        let bundleCandidates = [
            Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
            Bundle.main.url(forResource: "icon", withExtension: "png")
        ].compactMap { $0 }

        let sourceRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let workspaceCandidates = [
            URL(fileURLWithPath: fileManager.currentDirectoryPath).appendingPathComponent("Assets/icon.png"),
            sourceRoot.appendingPathComponent("Assets/icon.png")
        ]

        for iconURL in bundleCandidates + workspaceCandidates {
            guard fileManager.fileExists(atPath: iconURL.path) else { continue }
            guard let image = NSImage(contentsOf: iconURL) else { continue }
            NSApplication.shared.applicationIconImage = image
            return
        }
    }
}
