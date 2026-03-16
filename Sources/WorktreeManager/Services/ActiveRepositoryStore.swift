import Foundation

final class ActiveRepositoryStore {
    private enum Keys {
        static let repositories = "saved.repositories"
        static let lastActive = "saved.lastActiveRepository"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadRepositories() -> [String] {
        defaults.stringArray(forKey: Keys.repositories) ?? []
    }

    func saveRepositories(_ repositories: [String]) {
        let unique = Array(Set(repositories)).sorted()
        defaults.set(unique, forKey: Keys.repositories)
    }

    func loadLastActive() -> String? {
        defaults.string(forKey: Keys.lastActive)
    }

    func saveLastActive(_ path: String?) {
        defaults.set(path, forKey: Keys.lastActive)
    }
}
