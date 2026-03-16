import Foundation

enum AppError: LocalizedError {
    case gitUnavailable
    case invalidDirectory
    case repositoryNotFound(String)
    case invalidBranchName
    case targetPathConflict(String)
    case cannotDeleteMainWorktree
    case uncommittedChanges(String)
    case commandFailed(message: String, stderr: String)

    var errorDescription: String? {
        switch self {
        case .gitUnavailable:
            return "Git is not installed or not accessible from this app."
        case .invalidDirectory:
            return "The selected path is not a valid directory."
        case .repositoryNotFound(let path):
            return "No Git repository could be found at or above: \(path)"
        case .invalidBranchName:
            return "The branch name is not valid."
        case .targetPathConflict(let path):
            return "A worktree already exists at path: \(path)"
        case .cannotDeleteMainWorktree:
            return "The main worktree cannot be deleted."
        case .uncommittedChanges(let path):
            return "Uncommitted changes were detected in worktree: \(path)"
        case .commandFailed(let message, _):
            return message
        }
    }

    var failureReason: String? {
        switch self {
        case .commandFailed(_, let stderr):
            return stderr.isEmpty ? nil : stderr
        default:
            return nil
        }
    }
}
