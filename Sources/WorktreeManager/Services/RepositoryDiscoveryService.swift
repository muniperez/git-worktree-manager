import Foundation

final class RepositoryDiscoveryService {
    private let fileManager = FileManager.default
    private let runner: GitCommandRunner

    init(runner: GitCommandRunner) {
        self.runner = runner
    }

    func resolveRepository(from selectedDirectory: String) throws -> RepositorySelection {
        let url = URL(fileURLWithPath: selectedDirectory).standardizedFileURL.resolvingSymlinksInPath()
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw AppError.invalidDirectory
        }

        var current = url
        while true {
            let result = try runner.runGit(arguments: ["-C", current.path, "rev-parse", "--show-toplevel"])
            if result.exitCode == 0, !result.stdout.isEmpty {
                return RepositorySelection(selectedPath: url.path, resolvedRootPath: URL(fileURLWithPath: result.stdout).standardizedFileURL.path)
            }

            let parent = current.deletingLastPathComponent()
            if parent.path == current.path {
                throw AppError.repositoryNotFound(url.path)
            }
            current = parent
        }
    }
}
