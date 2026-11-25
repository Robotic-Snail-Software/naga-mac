import Foundation
import Testing
@testable import NagaKit

/// A reply with the arguments seen on hardware.
private func reply(_ command: Command, status: UInt8 = 2, _ arguments: [UInt8]) -> [UInt8] {
    var bytes = command.report
    bytes[0] = status
    bytes.replaceSubrange(8..<(8 + arguments.count), with: arguments)
    bytes[88] = Command.checksum(bytes)
    return bytes
}

@Suite struct ReportTests {
    @Test func dpiRequest() throws {
        let bytes = Command.setDPI(try #require(DPI(1800))).report
        #expect(bytes.count == 90)
        #expect(Array(bytes[0..<15]) == [0, 0xFF, 0, 0, 0, 7, 4, 5, 0, 7, 8, 7, 8, 0, 0])
        #expect(bytes[88] == 7 ^ 4 ^ 5)
    }

    @Test func onlyDPIIsWritten() {
        for command in [Command.firmware, .pollingRate, .dpi] { #expect(command.header.id & 0x80 != 0) }
    }

    @Test func parsesReply() throws {
        #expect(try Command.dpi.arguments(ofReply: reply(.dpi, [0, 7, 8, 7, 8])) == [0, 7, 8, 7, 8, 0, 0])
    }

    @Test func refusesBadReplies() {
        var damaged = reply(.dpi, [0, 7, 8, 7, 8])
        damaged[10] ^= 1
        #expect(throws: NagaError.badReply) { try Command.dpi.arguments(ofReply: damaged) }
        #expect(throws: NagaError.badReply) { try Command.firmware.arguments(ofReply: reply(.dpi, [])) }
        #expect(throws: NagaError.rejected(status: 3)) { try Command.dpi.arguments(ofReply: reply(.dpi, status: 3, [])) }
    }

    @Test(arguments: [0, 99, 150, 8300, -100]) func refusesDPI(_ value: Int) { #expect(DPI(value) == nil) }
}

@Suite struct ProfileTests {
    @Test func keypadMapping() {
        let usages = Profile.keypad.usages
        #expect(usages.map(\.from) == Array(0x1E...0x26))
        #expect(usages.map(\.to) == Array(0x59...0x61))
        #expect(KeyMapper.pairs(.keypad).first
            == ["HIDKeyboardModifierMappingSrc": 0x7_0000_001E, "HIDKeyboardModifierMappingDst": 0x7_0000_0059])
        #expect(!Profile.keypad.isActive)
    }

    @Test func lastButtonsFollowNumberRow() { #expect(SideButton.all.suffix(3).map(\.usage) == [0x27, 0x2D, 0x2E]) }

    @Test func ownKeyIsNotMapped() throws {
        var profile = Profile()
        profile[try #require(SideButton(1))] = Key(id: "1")
        #expect(profile.usages.isEmpty)
    }

    @Test func savesAndLoads() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString)/profile.json")
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        #expect(try Profile.load(from: url) == nil)
        try Profile.keypad.save(to: url)
        #expect(try Profile.load(from: url) == .keypad)
    }

    @Test func keysAreUnique() {
        #expect(Set(Key.all.map(\.id)).count == Key.all.count)
        #expect(Set(Key.all.map(\.usage)).count == Key.all.count)
    }
}

@Suite struct ReleaseTests {
    private func json(tag: String = "v0.2.0", url: String = "https://github.com/Robotic-Snail-Software/naga-mac/releases/tag/v0.2.0",
                      draft: Bool = false, prerelease: Bool = false) -> Data {
        Data(#"{"tag_name":"\#(tag)","html_url":"\#(url)","draft":\#(draft),"prerelease":\#(prerelease)}"#.utf8)
    }

    @Test func comparesVersions() throws {
        let release = try #require(Release(json: json()))
        #expect(release.version == "0.2.0")
        for old in ["0.1.0", "0.1.9", "0.1.10", "0.1", "0"] { #expect(release.isNewer(than: old)) }
        for same in ["0.2.0", "0.2", "0.10.0", "1.0.0", "", "beta"] { #expect(!release.isNewer(than: same)) }
    }

    @Test func refusesOtherReplies() {
        #expect(Release(json: json(draft: true)) == nil)
        #expect(Release(json: json(prerelease: true)) == nil)
        #expect(Release(json: json(tag: "v1.0-beta")) == nil)
        #expect(Release(json: json(url: "https://example.com/Robotic-Snail-Software/naga-mac/releases/tag/v0.2.0")) == nil)
        #expect(Release(json: json(url: "http://github.com/Robotic-Snail-Software/naga-mac/releases/tag/v0.2.0")) == nil)
        #expect(Release(json: json(url: "https://github.com/someone/else/releases/tag/v0.2.0")) == nil)
        #expect(Release(json: Data()) == nil)
    }
}

@Suite struct KarabinerTests {
    private func config(ignore: Bool, selected: Bool) -> Data {
        Data("""
            {"profiles":[{"name":"a","selected":\(!selected),"devices":[]},{"name":"b","selected":\(selected),"devices":
            [{"identifiers":{"is_keyboard":true,"vendor_id":5426,"product_id":64},"ignore":\(ignore)}]}]}
            """.utf8)
    }

    @Test func readsSelectedProfile() {
        #expect(Karabiner.ignoresMouse(config(ignore: true, selected: true)))
        #expect(!Karabiner.ignoresMouse(config(ignore: false, selected: true)))
        #expect(!Karabiner.ignoresMouse(config(ignore: true, selected: false)))
        #expect(!Karabiner.ignoresMouse(Data()))
    }
}
