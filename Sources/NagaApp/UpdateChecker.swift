import Foundation
import NagaKit
import Observation

/// Asks GitHub for the newest release, at most once a day. Sends nothing about the mouse, and installs nothing.
@MainActor @Observable
final class UpdateChecker {
    enum Result: Equatable { case none, current, available(Release), failed }

    private(set) var result = Result.none
    private(set) var isChecking = false
    var isAutomatic: Bool {
        didSet { UserDefaults.standard.set(isAutomatic, forKey: Self.automaticKey) }
    }

    private static let automaticKey = "checkForUpdates", lastKey = "lastUpdateCheck"
    @ObservationIgnored private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"

    init() {
        isAutomatic = UserDefaults.standard.object(forKey: Self.automaticKey) as? Bool ?? true
        Task { [weak self] in
            while let self {
                await self.checkIfDue()
                try? await Task.sleep(for: .seconds(3600))
            }
        }
    }

    private func checkIfDue() async {
        let last = UserDefaults.standard.object(forKey: Self.lastKey) as? Date ?? .distantPast
        // A clock set back must not stop the checks, so a date in the future counts as due.
        guard isAutomatic, abs(last.timeIntervalSinceNow) > 86_400 else { return }
        await check()
    }

    func check() async {
        guard !isChecking else { return }
        isChecking = true
        defer { isChecking = false }
        UserDefaults.standard.set(Date.now, forKey: Self.lastKey)
        var request = URLRequest(url: Release.latestURL, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Configurator", forHTTPHeaderField: "User-Agent")
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        guard let (data, response) = try? await session.data(for: request), let http = response as? HTTPURLResponse else {
            result = .failed
            return
        }
        switch http.statusCode {
        case 200:
            guard let release = Release(json: data) else { result = .failed; return }
            result = release.isNewer(than: version) ? .available(release) : .current
        case 404: result = .current  // No release has been published.
        default: result = .failed
        }
    }
}
