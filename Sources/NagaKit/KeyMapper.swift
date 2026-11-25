import Foundation
import IOKit.hid
import IOKit.hidsystem

/// Sets the per-device key mapping on the Naga's keyboard interfaces only.
public enum KeyMapper {
    private static let source = "HIDKeyboardModifierMappingSrc", destination = "HIDKeyboardModifierMappingDst"
    private static let keyboardPage = 0x7_0000_0000

    /// macOS stores a mapping without this permission, and it reads back, but it does nothing.
    public static var isPermitted: Bool { IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted }
    @discardableResult public static func requestPermission() -> Bool { IOHIDRequestAccess(kIOHIDRequestTypeListenEvent) }

    public static var isConnected: Bool { withKeyboards { !$0.isEmpty } }

    public static func apply(_ profile: Profile) throws(NagaError) {
        guard isPermitted else { throw .inputMonitoringDenied }
        try set(pairs(profile))
    }

    public static func clear() throws(NagaError) { try set([]) }

    /// Whether every keyboard interface has exactly this profile's mapping.
    public static func isApplied(_ profile: Profile) -> Bool {
        let wanted = pairs(profile)
        return withKeyboards { services in !services.isEmpty && services.allSatisfy { read($0) == wanted } }
    }

    /// Whether any keyboard interface has a mapping, whoever set it.
    public static var hasMapping: Bool { withKeyboards { $0.contains { !read($0).isEmpty } } }

    static func pairs(_ profile: Profile) -> [[String: Int]] {
        profile.usages.map { [source: keyboardPage | $0.from, destination: keyboardPage | $0.to] }
    }

    private static func set(_ pairs: [[String: Int]]) throws(NagaError) {
        let result: NagaError? = withKeyboards { services in
            if services.isEmpty { return .notConnected }
            for service in services {
                guard IOHIDServiceClientSetProperty(service, kIOHIDUserKeyUsageMapKey as CFString, pairs as CFArray),
                      read(service) == pairs else { return .mappingFailed }
            }
            return nil
        }
        if let result { throw result }
    }

    private static func read(_ service: IOHIDServiceClient) -> [[String: Int]] {
        IOHIDServiceClientCopyProperty(service, kIOHIDUserKeyUsageMapKey as CFString) as? [[String: Int]] ?? []
    }

    private static func withKeyboards<T>(_ body: ([IOHIDServiceClient]) -> T) -> T {
        let client = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)
        let services = IOHIDEventSystemClientCopyServices(client) as? [IOHIDServiceClient] ?? []
        return withExtendedLifetime(client) {
            body(services.filter { service in
                func number(_ key: String) -> Int? { IOHIDServiceClientCopyProperty(service, key as CFString) as? Int }
                return number(kIOHIDVendorIDKey) == 0x1532 && number(kIOHIDProductIDKey) == 0x0040
                    && IOHIDServiceClientConformsTo(service, UInt32(kHIDPage_GenericDesktop), UInt32(kHIDUsage_GD_Keyboard)) != 0
            })
        }
    }
}
