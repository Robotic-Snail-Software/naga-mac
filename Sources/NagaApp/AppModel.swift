import Foundation
import NagaKit
import Observation

@MainActor @Observable
final class AppModel {
    private(set) var profile: Profile
    private(set) var isConnected = false
    private(set) var status: NagaStatus?
    private(set) var isPermitted = false
    private(set) var karabinerHoldsMouse = false
    private(set) var isApplied = false
    private(set) var isWritingDPI = false
    var selection: SideButton?
    var message: String?

    @ObservationIgnored private let device = NagaDevice()
    @ObservationIgnored private let url: URL
    @ObservationIgnored private var lastApplyFailed = false

    init(url: URL = URL.applicationSupportDirectory.appending(path: "Configurator for the Razer Naga/profile.json")) {
        self.url = url
        do {
            profile = try Profile.load(from: url) ?? .keypad
        } catch {
            // Keep the unreadable file so saving does not destroy it.
            let kept = url.deletingPathExtension().appendingPathExtension("unreadable-\(Int(Date.now.timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: url, to: kept)
            profile = .keypad
            message = "Your saved bindings could not be read, so the defaults are shown. The old file is now \(kept.lastPathComponent)."
        }
        start()
    }

    /// Follows the mouse while the app is open, even with its window closed, and reapplies the bindings after a replug or wake.
    private func start() {
        Task { [weak self] in
            while let self {
                await self.refresh()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    func refresh() async {
        isPermitted = KeyMapper.isPermitted
        karabinerHoldsMouse = Karabiner.isLikelyHoldingMouse
        let connected = KeyMapper.isConnected
        if !connected {
            status = nil
            lastApplyFailed = false
        } else if status == nil {
            status = try? await device.status()
        }
        isConnected = connected
        if profile.isActive, connected, isPermitted, !lastApplyFailed, !KeyMapper.isApplied(profile) { apply() }
        isApplied = connected && isPermitted && profile.isActive && KeyMapper.isApplied(profile)
    }

    func setActive(_ active: Bool) {
        if active && !KeyMapper.isPermitted { KeyMapper.requestPermission() }
        profile.isActive = active
        save()
        if active { apply() } else { clear() }
    }

    func bind(_ button: SideButton, to key: Key?) {
        profile[button] = key
        save()
        if profile.isActive { apply() }
    }

    func writeDPI(_ value: Int) async {
        guard let dpi = DPI(value), !isWritingDPI else { return }
        isWritingDPI = true
        defer { isWritingDPI = false }
        do {
            try await device.setDPI(dpi)
        } catch {
            message = error.description
        }
        status = try? await device.status()
    }

    private func apply() {
        guard isConnected || KeyMapper.isConnected, KeyMapper.isPermitted else { return }
        do {
            try KeyMapper.apply(profile)
            lastApplyFailed = false
            isApplied = true
        } catch {
            lastApplyFailed = true
            isApplied = false
            message = error.description
        }
    }

    private func clear() {
        isApplied = false
        guard KeyMapper.isConnected else { return }
        do { try KeyMapper.clear() } catch { message = error.description }
    }

    private func save() {
        do { try profile.save(to: url) } catch { message = "Your bindings could not be saved: \(error.localizedDescription)" }
    }
}
