import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var mainWindowController: MainWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if #available(macOS 10.12, *) {
            NSWindow.allowsAutomaticWindowTabbing = false
        }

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
}
