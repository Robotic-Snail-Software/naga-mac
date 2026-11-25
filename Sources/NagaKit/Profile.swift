import Foundation

/// A button on the side of the mouse.
public struct SideButton: Hashable, Sendable, Identifiable {
    public let number: Int
    public var id: Int { number }
    /// What the button types without a mapping. Checked on hardware for 1 and 2; the rest are assumed to follow the number row.
    public var usage: Int { number < 11 ? 0x1D + number : 0x22 + number }
    public static let all = (1...12).map(SideButton.init(number:))

    private init(number: Int) { self.number = number }
    public init?(_ number: Int) {
        guard (1...12).contains(number) else { return nil }
        self.number = number
    }

    public var defaultKey: String { ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="][number - 1] }
}

public struct Profile: Equatable, Sendable, Codable {
    /// Whether the app should apply the bindings.
    public var isActive = false
    /// Key IDs by button number. A missing button keeps its own key.
    public private(set) var keys: [Int: String] = [:]

    public init() {}

    /// Side buttons 1-9 type keypad 1-9.
    public static let keypad: Profile = {
        var profile = Profile()
        for n in 1...9 { profile.keys[n] = "keypad_\(n)" }
        return profile
    }()

    public subscript(button: SideButton) -> Key? {
        get { keys[button.number].flatMap(Key.init(id:)) }
        set { keys[button.number] = newValue?.id }
    }

    /// Source and destination HID usages, in button order.
    public var usages: [(from: Int, to: Int)] {
        SideButton.all.compactMap { button in
            self[button].flatMap { $0.usage == button.usage ? nil : (button.usage, $0.usage) }
        }
    }

    public static func load(from url: URL) throws -> Profile? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(Profile.self, from: Data(contentsOf: url))
    }

    public func save(to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: url, options: .atomic)
    }
}
