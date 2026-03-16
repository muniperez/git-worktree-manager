import AppKit

final class MainWindowController: NSWindowController {
    private let repositoryDiscovery: RepositoryDiscoveryService
    private let repositoryStore: ActiveRepositoryStore
    private let worktreeService: WorktreeService

    private var repositories: [String] = []
    private var activeRepository: String?
    private var worktrees: [Worktree] = []

    private let repositoryPicker = NSPopUpButton(frame: .zero, pullsDown: false)
    private let repositoryPathLabel = NSTextField(labelWithString: "No repository selected")
    private let createButton = NSButton(title: "Create Worktree", target: nil, action: nil)
    private let refreshButton = NSButton(title: "Refresh", target: nil, action: nil)
    private let addRepositoryButton = NSButton(title: "Add/Choose Repository", target: nil, action: nil)
    private let removeRepositoryButton = NSButton(title: "Remove Repository", target: nil, action: nil)
    private let copyRepoPathButton = NSButton(title: "Copy Path", target: nil, action: nil)

    private let tableView = NSTableView(frame: .zero)
    private let emptyStateLabel = NSTextField(labelWithString: "No worktrees yet. Create one to get started.")

    init(
        repositoryDiscovery: RepositoryDiscoveryService,
        repositoryStore: ActiveRepositoryStore,
        worktreeService: WorktreeService
    ) {
        self.repositoryDiscovery = repositoryDiscovery
        self.repositoryStore = repositoryStore
        self.worktreeService = worktreeService

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1120, height: 680),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Worktree Manager"
        super.init(window: window)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func start() {
        loadRepositories()
    }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        let rootStack = NSStackView()
        rootStack.orientation = .vertical
        rootStack.spacing = 12
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rootStack)

        NSLayoutConstraint.activate([
            rootStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            rootStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            rootStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            rootStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16)
        ])

        let headerRow1 = NSStackView()
        headerRow1.orientation = .horizontal
        headerRow1.spacing = 8

        repositoryPicker.target = self
        repositoryPicker.action = #selector(repositorySelectionChanged)
        repositoryPicker.widthAnchor.constraint(greaterThanOrEqualToConstant: 280).isActive = true

        addRepositoryButton.target = self
        addRepositoryButton.action = #selector(addRepositoryTapped)

        removeRepositoryButton.target = self
        removeRepositoryButton.action = #selector(removeRepositoryTapped)

        createButton.target = self
        createButton.action = #selector(createWorktreeTapped)

        refreshButton.target = self
        refreshButton.action = #selector(refreshTapped)

        headerRow1.addArrangedSubview(repositoryPicker)
        headerRow1.addArrangedSubview(addRepositoryButton)
        headerRow1.addArrangedSubview(removeRepositoryButton)
        headerRow1.addArrangedSubview(createButton)
        headerRow1.addArrangedSubview(refreshButton)

        let headerRow2 = NSStackView()
        headerRow2.orientation = .horizontal
        headerRow2.spacing = 8

        repositoryPathLabel.lineBreakMode = .byTruncatingMiddle
        repositoryPathLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        copyRepoPathButton.target = self
        copyRepoPathButton.action = #selector(copyRepositoryPath)

        headerRow2.addArrangedSubview(repositoryPathLabel)
        headerRow2.addArrangedSubview(copyRepoPathButton)

        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .bezelBorder

        setupTableColumns()
        tableView.delegate = self
        tableView.dataSource = self
        tableView.usesAlternatingRowBackgroundColors = true
        tableView.rowHeight = 28
        scrollView.documentView = tableView

        emptyStateLabel.alignment = .center
        emptyStateLabel.textColor = .secondaryLabelColor

        rootStack.addArrangedSubview(headerRow1)
        rootStack.addArrangedSubview(headerRow2)
        rootStack.addArrangedSubview(scrollView)
        rootStack.addArrangedSubview(emptyStateLabel)

        scrollView.heightAnchor.constraint(greaterThanOrEqualToConstant: 420).isActive = true
    }

    private func setupTableColumns() {
        tableView.headerView = NSTableHeaderView()

        let columns: [(identifier: NSUserInterfaceItemIdentifier, title: String, width: CGFloat)] = [
            (NSUserInterfaceItemIdentifier("path"), "Worktree Path", 410),
            (NSUserInterfaceItemIdentifier("branch"), "Branch", 160),
            (NSUserInterfaceItemIdentifier("head"), "Head", 140),
            (NSUserInterfaceItemIdentifier("locked"), "Locked", 60),
            (NSUserInterfaceItemIdentifier("prunable"), "Prunable", 70),
            (NSUserInterfaceItemIdentifier("main"), "Main", 55),
            (NSUserInterfaceItemIdentifier("actions"), "Actions", 170)
        ]

        for column in columns {
            let tableColumn = NSTableColumn(identifier: column.identifier)
            tableColumn.title = column.title
            tableColumn.width = column.width
            tableView.addTableColumn(tableColumn)
        }
    }

    private func loadRepositories() {
        repositories = repositoryStore.loadRepositories()
        let desiredActive = repositoryStore.loadLastActive() ?? repositories.first

        reloadRepositoryPicker()

        if let desiredActive {
            setActiveRepository(desiredActive)
        } else {
            promptForRepositorySelectionOnStartup()
        }
    }

    private func promptForRepositorySelectionOnStartup() {
        if pickAndSetRepository() == nil {
            repositoryPathLabel.stringValue = "No repository selected"
            worktrees = []
            tableView.reloadData()
            refreshEmptyState()
        }
    }

    private func reloadRepositoryPicker() {
        repositoryPicker.removeAllItems()
        if repositories.isEmpty {
            repositoryPicker.addItem(withTitle: "No repositories")
            repositoryPicker.isEnabled = false
        } else {
            repositoryPicker.addItems(withTitles: repositories)
            repositoryPicker.isEnabled = true
        }
    }

    private func setActiveRepository(_ path: String) {
        activeRepository = path
        repositoryStore.saveLastActive(path)

        if let index = repositories.firstIndex(of: path) {
            repositoryPicker.selectItem(at: index)
        }

        repositoryPathLabel.stringValue = path
        refreshWorktrees(showErrors: true)
    }

    private func refreshWorktrees(showErrors: Bool) {
        guard let repo = activeRepository else {
            worktrees = []
            tableView.reloadData()
            refreshEmptyState()
            return
        }

        do {
            worktrees = try worktreeService.listWorktrees(repositoryPath: repo)
            tableView.reloadData()
            refreshEmptyState()
        } catch {
            worktrees = []
            tableView.reloadData()
            refreshEmptyState()
            if showErrors {
                showError(error)
            }
        }
    }

    private func refreshEmptyState() {
        emptyStateLabel.isHidden = !worktrees.isEmpty
    }

    @discardableResult
    private func pickAndSetRepository() -> String? {
        guard let selectedPath = pickDirectory(title: "Choose a directory") else { return nil }

        do {
            let resolution = try repositoryDiscovery.resolveRepository(from: selectedPath)
            if !repositories.contains(resolution.resolvedRootPath) {
                repositories.append(resolution.resolvedRootPath)
                repositoryStore.saveRepositories(repositories)
                reloadRepositoryPicker()
            }
            setActiveRepository(resolution.resolvedRootPath)
            return resolution.resolvedRootPath
        } catch {
            showError(error)
            return nil
        }
    }

    private func pickDirectory(title: String) -> String? {
        let panel = NSOpenPanel()
        panel.title = title
        panel.prompt = "Select"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false

        return panel.runModal() == .OK ? panel.url?.path : nil
    }

    private func showError(_ error: Error) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = (error as? LocalizedError)?.errorDescription ?? "An unexpected error occurred."
        if let reason = (error as? LocalizedError)?.failureReason {
            alert.informativeText = reason
        }
        alert.addButton(withTitle: "OK")
        alert.beginSheetModal(for: window!)
    }

    @objc private func repositorySelectionChanged() {
        guard repositoryPicker.isEnabled else { return }
        let selectedIndex = repositoryPicker.indexOfSelectedItem
        guard repositories.indices.contains(selectedIndex) else { return }
        setActiveRepository(repositories[selectedIndex])
    }

    @objc private func addRepositoryTapped() {
        _ = pickAndSetRepository()
    }

    @objc private func removeRepositoryTapped() {
        guard let repo = activeRepository else { return }

        repositories.removeAll { $0 == repo }
        repositoryStore.saveRepositories(repositories)

        if repositories.isEmpty {
            activeRepository = nil
            repositoryStore.saveLastActive(nil)
            reloadRepositoryPicker()
            worktrees = []
            tableView.reloadData()
            refreshEmptyState()
            repositoryPathLabel.stringValue = "No repository selected"
        } else {
            reloadRepositoryPicker()
            setActiveRepository(repositories[0])
        }
    }

    @objc private func createWorktreeTapped() {
        guard let repo = activeRepository else {
            showSimpleInfo(message: "Select a repository first.")
            return
        }

        let targetPathField = NSTextField(string: "")
        targetPathField.placeholderString = "Target directory"
        let branchField = NSTextField(string: "")
        branchField.placeholderString = "Branch name"
        let newBranchCheckbox = NSButton(checkboxWithTitle: "Create as new branch (-b)", target: nil, action: nil)

        let stack = NSStackView(views: [targetPathField, branchField, newBranchCheckbox])
        stack.orientation = .vertical
        stack.spacing = 8

        let alert = NSAlert()
        alert.messageText = "Create Worktree"
        alert.informativeText = "Provide target directory and branch name."
        alert.accessoryView = stack
        alert.addButton(withTitle: "Create")
        alert.addButton(withTitle: "Browse")
        alert.addButton(withTitle: "Cancel")

        while true {
            let response = alert.runModal()
            if response == .alertSecondButtonReturn {
                if let selected = pickDirectory(title: "Choose target directory") {
                    targetPathField.stringValue = selected
                }
                continue
            }
            if response == .alertThirdButtonReturn {
                return
            }

            let target = targetPathField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            let branch = branchField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !target.isEmpty, !branch.isEmpty else {
                showSimpleInfo(message: "Target path and branch are required.")
                continue
            }

            do {
                try worktreeService.createWorktree(
                    repositoryPath: repo,
                    request: CreateWorktreeRequest(
                        targetPath: target,
                        branchName: branch,
                        createNewBranch: newBranchCheckbox.state == .on
                    )
                )
                showSimpleInfo(message: "Worktree created successfully.")
                refreshWorktrees(showErrors: true)
                return
            } catch {
                showError(error)
                return
            }
        }
    }

    @objc private func refreshTapped() {
        refreshWorktrees(showErrors: true)
    }

    @objc private func copyRepositoryPath() {
        guard let repo = activeRepository else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(repo, forType: .string)
    }

    private func copyToClipboard(_ value: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
    }

    private func showSimpleInfo(message: String) {
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = message
        alert.addButton(withTitle: "OK")
        alert.beginSheetModal(for: window!)
    }

    fileprivate func promptDeleteWorktree(row: Int) {
        guard let repo = activeRepository, worktrees.indices.contains(row) else { return }
        let worktree = worktrees[row]

        if worktree.isMain {
            showSimpleInfo(message: "Main worktree cannot be deleted.")
            return
        }

        let pathLabel = NSTextField(labelWithString: worktree.path)
        pathLabel.lineBreakMode = .byTruncatingMiddle

        let matchField = NSTextField(string: "")
        matchField.placeholderString = "Type exact path to confirm"

        let forceCheckbox = NSButton(checkboxWithTitle: "Force delete", target: nil, action: nil)

        let stack = NSStackView(views: [pathLabel, matchField, forceCheckbox])
        stack.orientation = .vertical
        stack.spacing = 8

        let alert = NSAlert()
        alert.messageText = "Delete Worktree"
        alert.informativeText = "This will remove the worktree from disk."
        alert.accessoryView = stack
        alert.addButton(withTitle: "Confirm Delete")
        alert.addButton(withTitle: "Copy Path")
        alert.addButton(withTitle: "Cancel")

        while true {
            let response = alert.runModal()
            if response == .alertSecondButtonReturn {
                copyToClipboard(worktree.path)
                continue
            }
            if response == .alertThirdButtonReturn {
                return
            }

            guard matchField.stringValue == worktree.path else {
                showSimpleInfo(message: "Path confirmation must match exactly.")
                continue
            }

            if forceCheckbox.state == .on {
                let forceConfirm = NSAlert()
                forceConfirm.alertStyle = .critical
                forceConfirm.messageText = "Confirm Force Delete"
                forceConfirm.informativeText = "Force delete can remove worktree with uncommitted changes. Continue?"
                forceConfirm.addButton(withTitle: "Force Delete")
                forceConfirm.addButton(withTitle: "Cancel")
                if forceConfirm.runModal() != .alertFirstButtonReturn {
                    return
                }
            }

            do {
                try worktreeService.deleteWorktree(
                    repositoryPath: repo,
                    request: DeleteWorktreeRequest(path: worktree.path, force: forceCheckbox.state == .on)
                )
                showSimpleInfo(message: "Worktree deleted successfully.")
                refreshWorktrees(showErrors: true)
                return
            } catch {
                showError(error)
                return
            }
        }
    }
}

extension MainWindowController: NSTableViewDataSource, NSTableViewDelegate {
    func numberOfRows(in tableView: NSTableView) -> Int {
        worktrees.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard worktrees.indices.contains(row), let tableColumn else { return nil }

        let worktree = worktrees[row]
        let identifier = tableColumn.identifier

        if identifier.rawValue == "actions" {
            let container = NSStackView()
            container.orientation = .horizontal
            container.spacing = 4

            let copyButton = NSButton(title: "Copy", target: self, action: #selector(copyWorktreePathButtonTapped(_:)))
            copyButton.tag = row

            let deleteButton = NSButton(title: "Delete", target: self, action: #selector(deleteWorktreeButtonTapped(_:)))
            deleteButton.tag = row
            deleteButton.isEnabled = !worktree.isMain

            container.addArrangedSubview(copyButton)
            container.addArrangedSubview(deleteButton)
            return container
        }

        let text: String
        switch identifier.rawValue {
        case "path":
            text = worktree.path
        case "branch":
            text = worktree.branch ?? "(detached)"
        case "head":
            text = String((worktree.head ?? "").prefix(12))
        case "locked":
            text = worktree.isLocked ? "yes" : ""
        case "prunable":
            text = worktree.isPrunable ? "yes" : ""
        case "main":
            text = worktree.isMain ? "yes" : ""
        default:
            text = ""
        }

        let cellIdentifier = NSUserInterfaceItemIdentifier("\(identifier.rawValue)-cell")
        let cell = tableView.makeView(withIdentifier: cellIdentifier, owner: self) as? NSTableCellView ?? {
            let newCell = NSTableCellView()
            newCell.identifier = cellIdentifier
            let field = NSTextField(labelWithString: "")
            field.translatesAutoresizingMaskIntoConstraints = false
            field.lineBreakMode = .byTruncatingMiddle
            newCell.addSubview(field)
            newCell.textField = field

            NSLayoutConstraint.activate([
                field.leadingAnchor.constraint(equalTo: newCell.leadingAnchor, constant: 4),
                field.trailingAnchor.constraint(equalTo: newCell.trailingAnchor, constant: -4),
                field.centerYAnchor.constraint(equalTo: newCell.centerYAnchor)
            ])
            return newCell
        }()

        cell.textField?.stringValue = text
        return cell
    }

    @objc private func copyWorktreePathButtonTapped(_ sender: NSButton) {
        guard worktrees.indices.contains(sender.tag) else { return }
        let path = worktrees[sender.tag].path
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(path, forType: .string)
    }

    @objc private func deleteWorktreeButtonTapped(_ sender: NSButton) {
        promptDeleteWorktree(row: sender.tag)
    }
}
