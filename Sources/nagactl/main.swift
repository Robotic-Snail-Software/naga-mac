import Foundation
import NagaKit

let usage = """
    nagactl status            show the mouse's settings
    nagactl dpi <value>       set the sensitivity and read it back
    nagactl bind 1=keypad_1   map side buttons until the mouse is unplugged; replaces earlier mappings
    nagactl unbind            remove the mapping
    nagactl keys              list key names
    """

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let arguments = Array(CommandLine.arguments.dropFirst())
do {
    switch arguments.first {
    case "status" where arguments.count == 1:
        let s = try await NagaDevice().status()
        print("Firmware          \(s.firmware)")
        print("DPI               \(s.dpi.x == s.dpi.y ? "\(s.dpi.x)" : "\(s.dpi.x) x \(s.dpi.y)")")
        print("Polling rate      \(s.pollingRate.map { "\($0) Hz" } ?? "unknown")")
        print("Key mapping       \(KeyMapper.hasMapping ? "set" : "none")")
        print("Input Monitoring  \(KeyMapper.isPermitted ? "granted" : "not granted")")
        if Karabiner.isLikelyHoldingMouse { print("Karabiner-Elements is running and is not set to ignore this mouse.") }
    case "dpi" where arguments.count == 2:
        guard let value = Int(arguments[1]), let dpi = DPI(value) else { fail("DPI must be 100 to 8200 in steps of 100.") }
        try await NagaDevice().setDPI(dpi)
        print("\(value) DPI, read back")
    case "bind" where arguments.count > 1:
        var profile = Profile()
        for argument in arguments.dropFirst() {
            let parts = argument.split(separator: "=", maxSplits: 1).map(String.init)
            guard parts.count == 2, let number = Int(parts[0]), let button = SideButton(number), let key = Key(id: parts[1])
            else { fail("Not a binding: \(argument)") }
            profile[button] = key
        }
        try KeyMapper.apply(profile)
        print("Mapping set")
    case "unbind" where arguments.count == 1:
        try KeyMapper.clear()
        print("Mapping removed")
    case "keys": print(Key.all.map(\.id).joined(separator: "\n"))
    default: fail(usage)
    }
} catch {
    fail("\(error)")
}
