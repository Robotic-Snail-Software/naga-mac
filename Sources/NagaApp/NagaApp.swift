import AppKit
import SwiftUI

/// Keeps the app running with its window closed, so bindings are set again after a replug.
private final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

@main
struct NagaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel()

    var body: some Scene {
        Window("Configurator for the Razer Naga", id: "main") {
            ContentView(model: model)
        }
        .windowResizability(.contentSize)
    }
}
