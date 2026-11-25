/// A key on the HID keyboard page.
public struct Key: Hashable, Sendable, Identifiable {
    public enum Group: String, CaseIterable, Sendable {
        case keypad = "Number Pad", letters = "Letters", digits = "Digits", function = "Function Keys", other = "Other"
    }

    public let usage: Int
    /// Stable name, stored in profiles.
    public let id: String
    public let label: String
    public let group: Group

    public init?(id: String) {
        guard let key = Self.byID[id] else { return nil }
        self = key
    }

    private init(_ usage: Int, _ id: String, _ label: String, _ group: Group) {
        (self.usage, self.id, self.label, self.group) = (usage, id, label, group)
    }

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    public static let all: [Key] = {
        var keys: [Key] = []
        for n in 1...9 { keys.append(Key(0x58 + n, "keypad_\(n)", "Keypad \(n)", .keypad)) }
        for (usage, id, label) in [(0x62, "0", "0"), (0x63, "period", "."), (0x54, "slash", "/"), (0x55, "asterisk", "*"),
                                   (0x56, "hyphen", "-"), (0x57, "plus", "+"), (0x58, "enter", "Enter"), (0x67, "equal", "=")] {
            keys.append(Key(usage, "keypad_" + id, "Keypad " + label, .keypad))
        }
        for (i, letter) in "abcdefghijklmnopqrstuvwxyz".enumerated() {
            keys.append(Key(0x04 + i, String(letter), letter.uppercased(), .letters))
        }
        for n in 1...9 { keys.append(Key(0x1D + n, "\(n)", "\(n)", .digits)) }
        keys.append(Key(0x27, "0", "0", .digits))
        for n in 1...12 { keys.append(Key(0x39 + n, "f\(n)", "F\(n)", .function)) }
        for n in 13...20 { keys.append(Key(0x68 + n - 13, "f\(n)", "F\(n)", .function)) }
        for (usage, id, label) in [
            (0x28, "return", "Return"), (0x29, "escape", "Escape"), (0x2A, "delete", "Delete"), (0x2B, "tab", "Tab"),
            (0x2C, "space", "Space"), (0x2D, "hyphen", "-"), (0x2E, "equal", "="), (0x2F, "left_bracket", "["),
            (0x30, "right_bracket", "]"), (0x31, "backslash", "\\"), (0x33, "semicolon", ";"), (0x34, "quote", "'"),
            (0x35, "grave", "`"), (0x36, "comma", ","), (0x37, "period", "."), (0x38, "slash", "/"),
            (0x4A, "home", "Home"), (0x4B, "page_up", "Page Up"), (0x4C, "forward_delete", "Forward Delete"),
            (0x4D, "end", "End"), (0x4E, "page_down", "Page Down"), (0x4F, "right", "Right Arrow"), (0x50, "left", "Left Arrow"),
            (0x51, "down", "Down Arrow"), (0x52, "up", "Up Arrow"), (0xE0, "left_control", "Control"),
            (0xE1, "left_shift", "Shift"), (0xE2, "left_option", "Option"), (0xE3, "left_command", "Command"),
        ] { keys.append(Key(usage, id, label, .other)) }
        return keys
    }()
}
