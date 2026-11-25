import AppKit
import SwiftUI

/// Keeps the app running with its window closed, so bindings are set again after a replug.
private final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Opened by macOS at login: stay in the background.
    func applicationDidFinishLaunching(_ notification: Notification) {
        let event = NSAppleEventManager.shared().currentAppleEvent
        guard event?.eventID == kAEOpenApplication,
              event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem else { return }
        for window in NSApp.windows where window.canBecomeMain { window.close() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

@main
struct NagaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel()
    @State private var loginItem = LoginItem()
    @State private var updates = UpdateChecker()

    var body: some Scene {
        Window("Configurator for the Razer Naga", id: "main") {
            ContentView(model: model, loginItem: loginItem, updates: updates)
        }
        .windowResizability(.contentSize)

        Settings {
            UpdateSettings(updates: updates)
        }
    }
}
