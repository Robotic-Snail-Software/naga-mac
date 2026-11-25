import Foundation

/// A published release on GitHub.
public struct Release: Equatable, Sendable {
    public static let latestURL = URL(string: "https://api.github.com/repos/Robotic-Snail-Software/naga-mac/releases/latest")!
    private static let pagePrefix = "/Robotic-Snail-Software/naga-mac/releases/"

    public let version: String
    public let page: URL

    /// Reads GitHub's reply. Nil for drafts, prereleases, and anything that does not link to this project's releases.
    public init?(json: Data) {
        struct Reply: Decodable {
            let tag_name: String, html_url: URL, draft: Bool, prerelease: Bool
        }
        guard let reply = try? JSONDecoder().decode(Reply.self, from: json), !reply.draft, !reply.prerelease,
              reply.html_url.scheme == "https", reply.html_url.host() == "github.com",
              reply.html_url.path().hasPrefix(Self.pagePrefix) else { return nil }
        let version = reply.tag_name.hasPrefix("v") ? String(reply.tag_name.dropFirst()) : reply.tag_name
        guard Self.numbers(version) != nil else { return nil }
        (self.version, page) = (version, reply.html_url)
    }

    /// Whether this release is newer than a version such as "0.1.0". False when either cannot be read.
    public func isNewer(than current: String) -> Bool {
        guard let new = Self.numbers(version), let old = Self.numbers(current) else { return false }
        let count = max(new.count, old.count)
        func pad(_ v: [Int]) -> [Int] { v + Array(repeating: 0, count: count - v.count) }
        return pad(old).lexicographicallyPrecedes(pad(new))
    }

    private static func numbers(_ version: String) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false).map { part in
            part.allSatisfy { $0.isASCII && $0.isNumber } ? Int(part) : nil
        }
        return (1...4).contains(parts.count) && !parts.contains(nil) ? parts.compactMap { $0 } : nil
    }
}
