import CNagaUSB

public struct NagaStatus: Equatable, Sendable {
    public let firmware: String
    /// Reports per second, or nil for a value not in the protocol notes.
    public let pollingRate: Int?
    public let dpi: DPI
}

/// Talks to the mouse. An actor so that only one exchange runs at a time.
public actor NagaDevice {
    public init() {}

    public func status() throws(NagaError) -> NagaStatus {
        let firmware = try send(.firmware), rate = try send(.pollingRate)
        guard firmware.count >= 2, let code = rate.first else { throw .badReply }
        return NagaStatus(firmware: "\(firmware[0]).\(firmware[1])", pollingRate: [1: 1000, 2: 500, 8: 125][code], dpi: try dpi())
    }

    public func dpi() throws(NagaError) -> DPI {
        let a = try send(.dpi)
        guard a.count >= 5 else { throw .badReply }
        return DPI(x: Int(a[1]) << 8 | Int(a[2]), y: Int(a[3]) << 8 | Int(a[4]))
    }

    /// Writes the sensitivity and reads it back.
    public func setDPI(_ dpi: DPI) throws(NagaError) {
        _ = try send(.setDPI(dpi))
        let found = try self.dpi()
        guard found == dpi else { throw .notVerified(wanted: dpi.x, found: found.x) }
    }

    private func send(_ command: Command) throws(NagaError) -> [UInt8] {
        var reply = [UInt8](repeating: 0, count: 90)
        switch naga_exchange(command.report, &reply) {
        case 0: return try command.arguments(ofReply: reply)
        case Int32(NAGA_NOT_FOUND): throw .notConnected
        case Int32(NAGA_NO_REPLY): throw .noReply
        case let code: throw .usb(code)
        }
    }
}
