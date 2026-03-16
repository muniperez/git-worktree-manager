import Foundation

final class WorktreeService {
    private let runner: GitCommandRunner
    private let fileManager = FileManager.default

    init(runner: GitCommandRunner) {
        self.runner = runner
    }

    func listWorktrees(repositoryPath: String) throws -> [Worktree] {
        let result = try runner.runGit(arguments: ["-C", repositoryPath, "worktree", "list", "--porcelain"])
        guard result.exitCode == 0 else {
            throw AppError.commandFailed(message: "Failed to list worktrees.", stderr: result.stderr)
        }

        let normalizedRepoPath = URL(fileURLWithPath: repositoryPath).standardizedFileURL.path

        let blocks = result.stdout
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return blocks.compactMap { parseWorktreeBlock($0, repositoryPath: normalizedRepoPath) }
    }

    func createWorktree(repositoryPath: String, request: CreateWorktreeRequest) throws {
        guard isValidBranchName(repositoryPath: repositoryPath, branch: request.branchName) else {
            throw AppError.invalidBranchName
        }

        let existing = try listWorktrees(repositoryPath: repositoryPath)
        if existing.contains(where: { URL(fileURLWithPath: $0.path).standardizedFileURL.path == URL(fileURLWithPath: request.targetPath).standardizedFileURL.path }) {
            throw AppError.targetPathConflict(request.targetPath)
        }

        let targetURL = URL(fileURLWithPath: request.targetPath).standardizedFileURL
        let parentPath = targetURL.deletingLastPathComponent().path
        guard fileManager.isWritableFile(atPath: parentPath) else {
            throw AppError.commandFailed(message: "Target parent directory is not writable.", stderr: parentPath)
        }

        var args = ["-C", repositoryPath, "worktree", "add"]
        if request.createNewBranch {
            args += ["-b", request.branchName]
            args += [request.targetPath]
        } else {
            args += [request.targetPath, request.branchName]
        }

        let result = try runner.runGit(arguments: args)
        guard result.exitCode == 0 else {
            throw AppError.commandFailed(message: "Failed to create worktree.", stderr: result.stderr)
        }
    }

    func hasUncommittedChanges(worktreePath: String) throws -> Bool {
        let result = try runner.runGit(arguments: ["-C", worktreePath, "status", "--porcelain"])
        guard result.exitCode == 0 else {
            throw AppError.commandFailed(message: "Failed checking uncommitted changes.", stderr: result.stderr)
        }
        return !result.stdout.isEmpty
    }

    func deleteWorktree(repositoryPath: String, request: DeleteWorktreeRequest) throws {
        let worktrees = try listWorktrees(repositoryPath: repositoryPath)
        let requestedPath = URL(fileURLWithPath: request.path).standardizedFileURL.path
        guard let target = worktrees.first(where: { URL(fileURLWithPath: $0.path).standardizedFileURL.path == requestedPath }) else {
            throw AppError.commandFailed(message: "Worktree not found.", stderr: request.path)
        }

        if target.isMain {
            throw AppError.cannotDeleteMainWorktree
        }

        if !request.force {
            let dirty = try hasUncommittedChanges(worktreePath: request.path)
            if dirty {
                throw AppError.uncommittedChanges(request.path)
            }
        }

        var args = ["-C", repositoryPath, "worktree", "remove"]
        if request.force {
            args.append("--force")
        }
        args.append(request.path)

        let result = try runner.runGit(arguments: args)
        guard result.exitCode == 0 else {
            throw AppError.commandFailed(message: "Failed to delete worktree.", stderr: result.stderr)
        }
    }

    private func isValidBranchName(repositoryPath: String, branch: String) -> Bool {
        guard !branch.isEmpty else { return false }
        do {
            let result = try runner.runGit(arguments: ["-C", repositoryPath, "check-ref-format", "--branch", branch])
            return result.exitCode == 0
        } catch {
            return false
        }
    }

    private func parseWorktreeBlock(_ block: String, repositoryPath: String) -> Worktree? {
        let lines = block.components(separatedBy: "\n")

        var path: String?
        var branch: String?
        var head: String?
        var isLocked = false
        var isPrunable = false
        var isMain = false

        for line in lines {
            if line.hasPrefix("worktree ") {
                path = String(line.dropFirst("worktree ".count))
            } else if line.hasPrefix("HEAD ") {
                head = String(line.dropFirst("HEAD ".count))
            } else if line.hasPrefix("branch refs/heads/") {
                branch = String(line.dropFirst("branch refs/heads/".count))
            } else if line.hasPrefix("locked") {
                isLocked = true
            } else if line.hasPrefix("prunable") {
                isPrunable = true
            } else if line == "bare" {
                return nil
            }
        }

        if let path {
            let normalizedPath = URL(fileURLWithPath: path).standardizedFileURL.path
            isMain = normalizedPath == repositoryPath
            return Worktree(path: normalizedPath, branch: branch, head: head, isLocked: isLocked, isPrunable: isPrunable, isMain: isMain)
        }

        return nil
    }
}
