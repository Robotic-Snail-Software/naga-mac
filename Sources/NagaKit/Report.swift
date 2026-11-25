/// The only commands this project sends. Setters are added here after they are tested on hardware.
public enum Command: Equatable, Sendable {
    case firmware, pollingRate, dpi
    case setDPI(DPI)

    static let transaction: UInt8 = 0xFF

    var header: (cls: UInt8, id: UInt8, size: UInt8) {
        switch self {
        case .firmware: (0x00, 0x81, 2)
        case .pollingRate: (0x00, 0x85, 1)
        case .dpi: (0x04, 0x85, 7)
        case .setDPI: (0x04, 0x05, 7)
        }
    }

    var arguments: [UInt8] {
        switch self {
        case .firmware, .pollingRate, .dpi: []
        case .setDPI(let dpi): [0, UInt8(dpi.x >> 8), UInt8(dpi.x & 0xFF), UInt8(dpi.y >> 8), UInt8(dpi.y & 0xFF), 0, 0]
        }
    }

    public var report: [UInt8] {
        var bytes = [UInt8](repeating: 0, count: 90)
        bytes[1] = Self.transaction
        (bytes[6], bytes[7], bytes[5]) = header
        bytes.replaceSubrange(8..<(8 + arguments.count), with: arguments)
        bytes[88] = Self.checksum(bytes)
        return bytes
    }

    /// Checks a reply and returns its arguments.
    public func arguments(ofReply bytes: [UInt8]) throws(NagaError) -> [UInt8] {
        guard bytes.count == 90, bytes[88] == Self.checksum(bytes), bytes[1] == Self.transaction,
              bytes[6] == header.cls, bytes[7] == header.id, bytes[5] <= 80 else { throw .badReply }
        guard bytes[0] == 2 else { throw .rejected(status: bytes[0]) }
        return Array(bytes[8..<(8 + Int(bytes[5]))])
    }

    static func checksum(_ bytes: [UInt8]) -> UInt8 { bytes[2..<88].reduce(0, ^) }
}

/// A sensitivity the app will write: 100 to 8200 in steps of 100.
public struct DPI: Equatable, Sendable {
    public static let range = 100...8200
    public let x: Int, y: Int

    public init?(_ value: Int) {
        guard Self.range.contains(value), value % 100 == 0 else { return nil }
        (x, y) = (value, value)
    }

    /// A value read from the mouse, which may be one this app would not write.
    init(x: Int, y: Int) { (self.x, self.y) = (x, y) }
}

public enum NagaError: Error, Equatable, Sendable, CustomStringConvertible {
    case notConnected, noReply, badReply
    case usb(Int32), rejected(status: UInt8)
    case notVerified(wanted: Int, found: Int)
    case mappingFailed, inputMonitoringDenied

    public var description: String {
        switch self {
        case .notConnected: "No Razer Naga 2014 was found."
        case .noReply: "The mouse did not reply."
        case .badReply: "The mouse sent a reply this app does not understand."
        case .usb(let code): "USB error \(String(UInt32(bitPattern: code), radix: 16))."
        case .rejected(let status): "The mouse rejected the command (status \(status))."
        case .notVerified(let wanted, let found): "The mouse reports \(found) DPI after being set to \(wanted)."
        case .mappingFailed: "macOS did not accept the button mapping."
        case .inputMonitoringDenied: "Input Monitoring permission is needed to remap the side buttons."
        }
    }
}
