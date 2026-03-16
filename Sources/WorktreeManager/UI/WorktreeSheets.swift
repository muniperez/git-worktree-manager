import AppKit

final class CreateWorktreeSheetController: NSWindowController, NSTextFieldDelegate {
    private let onSubmit: (CreateWorktreeRequest) throws -> Void

    private let targetField = NSTextField(string: "")
    private let branchField = NSTextField(string: "")
    private let newBranchCheckbox = NSButton(checkboxWithTitle: "Create as new branch (-b)", target: nil, action: nil)
    private let messageLabel = NSTextField(labelWithString: "")

    private let createButton = NSButton(title: "Create", target: nil, action: nil)
    private let chooseTargetButton = NSButton(title: "Choose...", target: nil, action: nil)
    private let cancelButton = NSButton(title: "Cancel", target: nil, action: nil)

    init(onSubmit: @escaping (CreateWorktreeRequest) throws -> Void) {
        self.onSubmit = onSubmit

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 250),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.title = "Create Worktree"
        window.isReleasedWhenClosed = false

        super.init(window: window)
        buildUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(asSheetFor parent: NSWindow) {
        parent.beginSheet(window!)
        DispatchQueue.main.async { [weak self] in
            guard let self, let sheetWindow = self.window else { return }
            sheetWindow.makeFirstResponder(self.targetField)
            self.targetField.currentEditor()?.selectAll(nil)
        }
    }

    private func buildUI() {
        guard let contentView = window?.contentView else { return }

        let root = NSStackView()
        root.orientation = .vertical
        root.spacing = 12
        root.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(root)

        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            root.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            root.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            root.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16)
        ])

        let subtitle = NSTextField(labelWithString: "Choose target directory and branch name.")
        subtitle.textColor = .secondaryLabelColor

        targetField.placeholderString = "Target directory"
        targetField.delegate = self
        targetField.toolTip = "Path where the new worktree directory will be created"
        targetField.setAccessibilityLabel("Target directory")

        branchField.placeholderString = "Branch name"
        branchField.delegate = self
        branchField.toolTip = "Branch to check out in the new worktree"
        branchField.setAccessibilityLabel("Branch name")

        newBranchCheckbox.setAccessibilityLabel("Create as new branch")

        messageLabel.textColor = .systemRed
        messageLabel.isHidden = true

        createButton.bezelStyle = .rounded
        createButton.keyEquivalent = "\r"
        createButton.target = self
        createButton.action = #selector(createTapped)
        createButton.isEnabled = false
        createButton.setAccessibilityLabel("Create worktree")

        chooseTargetButton.target = self
        chooseTargetButton.action = #selector(browseTapped)
        chooseTargetButton.setAccessibilityLabel("Choose target directory")
        chooseTargetButton.toolTip = "Open folder picker"

        let targetControl = NSStackView(views: [targetField, chooseTargetButton])
        targetControl.orientation = .horizontal
        targetControl.spacing = 8
        targetControl.distribution = .fill
        targetControl.alignment = .centerY
        targetControl.translatesAutoresizingMaskIntoConstraints = false

        targetField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        targetField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        cancelButton.target = self
        cancelButton.action = #selector(cancelTapped)
        cancelButton.keyEquivalent = "\u{1b}"
        cancelButton.keyEquivalentModifierMask = []
        cancelButton.setAccessibilityLabel("Cancel create worktree")

        let form = NSStackView(views: [
            makeRow(label: "Target", control: targetControl),
            makeRow(label: "Branch", control: branchField),
            newBranchCheckbox
        ])
        form.orientation = .vertical
        form.spacing = 10
        form.alignment = .leading

        let buttonRow = NSStackView(views: [NSView(), cancelButton, createButton])
        buttonRow.orientation = .horizontal
        buttonRow.spacing = 8
        buttonRow.distribution = .fill

        root.addArrangedSubview(subtitle)
        root.addArrangedSubview(form)
        root.addArrangedSubview(messageLabel)
        root.addArrangedSubview(NSView())
        root.addArrangedSubview(buttonRow)

        window?.initialFirstResponder = targetField
        targetField.nextKeyView = branchField
        branchField.nextKeyView = newBranchCheckbox
        newBranchCheckbox.nextKeyView = cancelButton
        cancelButton.nextKeyView = chooseTargetButton
        chooseTargetButton.nextKeyView = createButton
        createButton.nextKeyView = targetField
    }

    func controlTextDidChange(_ obj: Notification) {
        messageLabel.isHidden = true
        createButton.isEnabled = isInputValid
    }

    @objc private func browseTapped() {
        guard let sheetWindow = window else { return }
        let panel = NSOpenPanel()
        panel.title = "Choose target directory"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Select"

        panel.beginSheetModal(for: sheetWindow) { [weak self] response in
            guard response == .OK, let selectedPath = panel.url?.path else { return }
            self?.targetField.stringValue = selectedPath
            self?.createButton.isEnabled = self?.isInputValid ?? false
        }
    }

    @objc private func cancelTapped() {
        closeSheet()
    }

    @objc private func createTapped() {
        let target = targetField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let branch = branchField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !target.isEmpty, !branch.isEmpty else {
            showInlineError("Target path and branch are required.")
            createButton.isEnabled = false
            return
        }

        do {
            try onSubmit(
                CreateWorktreeRequest(
                    targetPath: target,
                    branchName: branch,
                    createNewBranch: newBranchCheckbox.state == .on
                )
            )
            closeSheet()
        } catch {
            showInlineError((error as? LocalizedError)?.errorDescription ?? "Failed to create worktree.")
        }
    }

    private var isInputValid: Bool {
        !targetField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !branchField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func showInlineError(_ text: String) {
        messageLabel.stringValue = text
        messageLabel.isHidden = false
    }

    private func closeSheet() {
        guard let sheet = window, let parent = sheet.sheetParent else {
            close()
            return
        }
        parent.endSheet(sheet)
    }
}

final class DeleteWorktreeSheetController: NSWindowController, NSTextFieldDelegate {
    private let worktreePath: String
    private let onSubmit: (Bool) throws -> Void

    private let confirmField = NSTextField(string: "")
    private let forceCheckbox = NSButton(checkboxWithTitle: "Force delete", target: nil, action: nil)
    private let messageLabel = NSTextField(labelWithString: "")

    private let deleteButton = NSButton(title: "Delete", target: nil, action: nil)
    private let copyPathButton = NSButton(title: "Copy Path", target: nil, action: nil)
    private let cancelButton = NSButton(title: "Cancel", target: nil, action: nil)

    init(worktreePath: String, onSubmit: @escaping (Bool) throws -> Void) {
        self.worktreePath = worktreePath
        self.onSubmit = onSubmit

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 280),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.title = "Delete Worktree"
        window.isReleasedWhenClosed = false

        super.init(window: window)
        buildUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func present(asSheetFor parent: NSWindow) {
        parent.beginSheet(window!)
        DispatchQueue.main.async { [weak self] in
            guard let self, let sheetWindow = self.window else { return }
            sheetWindow.makeFirstResponder(self.confirmField)
            self.confirmField.currentEditor()?.selectAll(nil)
        }
    }

    private func buildUI() {
        guard let contentView = window?.contentView else { return }

        let root = NSStackView()
        root.orientation = .vertical
        root.spacing = 12
        root.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(root)

        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            root.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),
            root.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),
            root.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16)
        ])

        let warning = NSTextField(labelWithString: "This operation removes the worktree from disk.")
        warning.textColor = .secondaryLabelColor

        let pathField = NSTextField(labelWithString: worktreePath)
        pathField.lineBreakMode = .byTruncatingMiddle
        pathField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        confirmField.placeholderString = "Type the exact path to enable Delete"
        confirmField.delegate = self
        confirmField.toolTip = "Type the full path exactly as shown above"
        confirmField.setAccessibilityLabel("Type exact worktree path to confirm deletion")

        forceCheckbox.setAccessibilityLabel("Force delete this worktree")

        messageLabel.textColor = .systemRed
        messageLabel.isHidden = true

        deleteButton.bezelStyle = .rounded
        deleteButton.keyEquivalent = "\r"
        deleteButton.target = self
        deleteButton.action = #selector(deleteTapped)
        deleteButton.isEnabled = false
        deleteButton.setAccessibilityLabel("Delete worktree")

        copyPathButton.target = self
        copyPathButton.action = #selector(copyPathTapped)
        copyPathButton.setAccessibilityLabel("Copy worktree path")

        cancelButton.target = self
        cancelButton.action = #selector(cancelTapped)
        cancelButton.keyEquivalent = "\u{1b}"
        cancelButton.keyEquivalentModifierMask = []
        cancelButton.setAccessibilityLabel("Cancel delete worktree")

        let form = NSStackView(views: [
            makeRow(label: "Path", control: pathField),
            makeRow(label: "Confirm", control: confirmField),
            forceCheckbox
        ])
        form.orientation = .vertical
        form.spacing = 10
        form.alignment = .leading

        let buttonRow = NSStackView(views: [NSView(), cancelButton, copyPathButton, deleteButton])
        buttonRow.orientation = .horizontal
        buttonRow.spacing = 8
        buttonRow.distribution = .fill

        root.addArrangedSubview(warning)
        root.addArrangedSubview(form)
        root.addArrangedSubview(messageLabel)
        root.addArrangedSubview(NSView())
        root.addArrangedSubview(buttonRow)

        window?.initialFirstResponder = confirmField
        confirmField.nextKeyView = forceCheckbox
        forceCheckbox.nextKeyView = cancelButton
        cancelButton.nextKeyView = copyPathButton
        copyPathButton.nextKeyView = deleteButton
        deleteButton.nextKeyView = confirmField
    }

    func controlTextDidChange(_ obj: Notification) {
        messageLabel.isHidden = true
        deleteButton.isEnabled = confirmField.stringValue == worktreePath
    }

    @objc private func copyPathTapped() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(worktreePath, forType: .string)
    }

    @objc private func cancelTapped() {
        closeSheet()
    }

    @objc private func deleteTapped() {
        guard confirmField.stringValue == worktreePath else {
            showInlineError("Path confirmation must match exactly.")
            deleteButton.isEnabled = false
            return
        }

        if forceCheckbox.state == .on {
            let confirm = NSAlert()
            confirm.alertStyle = .critical
            confirm.messageText = "Confirm Force Delete"
            confirm.informativeText = "Force delete can remove worktree with uncommitted changes. Continue?"
            confirm.addButton(withTitle: "Force Delete")
            confirm.addButton(withTitle: "Cancel")
            if confirm.runModal() != .alertFirstButtonReturn {
                return
            }
        }

        do {
            try onSubmit(forceCheckbox.state == .on)
            closeSheet()
        } catch {
            showInlineError((error as? LocalizedError)?.errorDescription ?? "Failed to delete worktree.")
        }
    }

    private func showInlineError(_ text: String) {
        messageLabel.stringValue = text
        messageLabel.isHidden = false
    }

    private func closeSheet() {
        guard let sheet = window, let parent = sheet.sheetParent else {
            close()
            return
        }
        parent.endSheet(sheet)
    }
}

private func makeRow(label: String, control: NSView) -> NSView {
    let labelField = NSTextField(labelWithString: label)
    labelField.alignment = .right
    labelField.font = NSFont.systemFont(ofSize: 12, weight: .medium)
    labelField.translatesAutoresizingMaskIntoConstraints = false

    control.translatesAutoresizingMaskIntoConstraints = false

    let row = NSStackView(views: [labelField, control])
    row.orientation = .horizontal
    row.spacing = 8
    row.distribution = .fill
    row.alignment = .centerY
    row.translatesAutoresizingMaskIntoConstraints = false

    NSLayoutConstraint.activate([
        row.widthAnchor.constraint(greaterThanOrEqualToConstant: 500),
        labelField.widthAnchor.constraint(equalToConstant: 80),
        control.widthAnchor.constraint(greaterThanOrEqualToConstant: 380),
        control.heightAnchor.constraint(greaterThanOrEqualToConstant: 24)
    ])

    control.setContentHuggingPriority(.defaultLow, for: .horizontal)
    control.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

    return row
}
