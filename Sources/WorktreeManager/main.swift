import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()

withExtendedLifetime(delegate) {
	app.delegate = delegate
	app.setActivationPolicy(.regular)
	app.activate(ignoringOtherApps: true)
	app.run()
}
