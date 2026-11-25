import Darwin
import Foundation

/// Karabiner-Elements takes over devices it modifies, so key mappings on them have no effect. This only looks; it changes nothing.
public enum Karabiner {
    public static var configURL: URL {
        FileManager.default.homeDirectoryForCurrentUser.appending(path: ".config/karabiner/karabiner.json")
    }

    /// True when Karabiner is running and its selected profile does not ignore the mouse's keyboard.
    public static var isLikelyHoldingMouse: Bool {
        isRunning && !((try? Data(contentsOf: configURL)).map(ignoresMouse) ?? false)
    }

    static func ignoresMouse(_ config: Data) -> Bool {
        guard let root = try? JSONSerialization.jsonObject(with: config) as? [String: Any],
              let profiles = root["profiles"] as? [[String: Any]],
              let profile = profiles.first(where: { $0["selected"] as? Bool == true }) ?? profiles.first,
              let devices = profile["devices"] as? [[String: Any]] else { return false }
        return devices.contains { device in
            let ids = device["identifiers"] as? [String: Any]
            return ids?["vendor_id"] as? Int == 0x1532 && ids?["product_id"] as? Int == 0x0040
                && ids?["is_keyboard"] as? Bool == true && device["ignore"] as? Bool == true
        }
    }

    private static var isRunning: Bool {
        var pids = [pid_t](repeating: 0, count: 8192)
        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        guard count > 0 else { return false }
        return pids.prefix(Int(count)).contains { pid in
            var name = [UInt8](repeating: 0, count: 256)
            let length = proc_name(pid, &name, UInt32(name.count))
            guard length > 0 else { return false }
            return ["Karabiner-Core-Service", "karabiner_grabber"].contains(String(decoding: name.prefix(Int(length)), as: UTF8.self))
        }
    }
}
