import Foundation

struct Worktree: Equatable {
    let path: String
    let branch: String?
    let head: String?
    let isLocked: Bool
    let isPrunable: Bool
    let isMain: Bool
}

struct RepositorySelection {
    let selectedPath: String
    let resolvedRootPath: String
}

struct CreateWorktreeRequest {
    let targetPath: String
    let branchName: String
    let createNewBranch: Bool
}

struct DeleteWorktreeRequest {
    let path: String
    let force: Bool
}
