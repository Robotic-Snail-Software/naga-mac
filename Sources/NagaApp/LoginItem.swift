import Observation
import ServiceManagement

/// Whether macOS opens this app at login. macOS owns the setting, so it is read back rather than stored.
@MainActor @Observable
final class LoginItem {
    private(set) var isEnabled = false
    private(set) var needsApproval = false
    var error: String?

    init() { refresh() }

    func refresh() {
        let status = SMAppService.mainApp.status
        isEnabled = status == .enabled || status == .requiresApproval
        needsApproval = status == .requiresApproval
    }

    func set(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            self.error = "Open at login could not be changed: \(error.localizedDescription)"
        }
        refresh()
    }
}
