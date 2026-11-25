import AppKit
import NagaKit
import ServiceManagement
import SwiftUI

struct ContentView: View {
    @Bindable var model: AppModel
    let loginItem: LoginItem
    let updates: UpdateChecker

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            StatusHeader(isConnected: model.isConnected, firmware: model.status?.firmware, pollingRate: model.status?.pollingRate)
            if case .available(let release) = updates.result { UpdateNotice(version: release.version, page: release.page) }
            if model.isConnected && !model.isPermitted { PermissionNotice() }
            if model.karabinerHoldsMouse { KarabinerNotice() }
            HStack(alignment: .top, spacing: 24) {
                ButtonGrid(profile: model.profile, selection: $model.selection)
                BindingEditor(model: model)
            }
            ActiveToggle(model: model)
            LoginToggle(loginItem: loginItem)
            Divider()
            DPIEditor(current: model.status?.dpi.x, isWriting: model.isWritingDPI) { value in
                Task { await model.writeDPI(value) }
            }
        }
        .padding(24)
        .frame(width: 600)
        .alert("Configurator", isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            Button("OK") {}
        } message: {
            Text(model.message ?? "")
        }
    }
}

private struct StatusHeader: View {
    let isConnected: Bool
    let firmware: String?
    let pollingRate: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(isConnected ? "Razer Naga 2014" : "No Razer Naga 2014 found",
                  systemImage: isConnected ? "computermouse.fill" : "computermouse")
                .font(.title2.weight(.semibold))
            if let firmware {
                Text("Firmware \(firmware)\(pollingRate.map { ", \($0) Hz" } ?? "")")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct Notice<Actions: View>: View {
    let text: LocalizedStringKey
    @ViewBuilder let actions: Actions

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange).accessibilityHidden(true)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer()
            actions
        }
        .padding(12)
        .background(.quaternary, in: .rect(cornerRadius: 8))
    }
}

private struct PermissionNotice: View {
    var body: some View {
        Notice(text: "Remapping the side buttons needs Input Monitoring. Turn it on for this app, then reopen it. The app does not record what you type.") {
            Button("Open Settings") {
                KeyMapper.requestPermission()
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
                    NSWorkspace.shared.open(url)
                }
            }
        }
    }
}

private struct KarabinerNotice: View {
    var body: some View {
        Notice(text: "Karabiner-Elements appears to be using this mouse, so bindings set here will have no effect. In Karabiner's Devices settings, turn off Modify events for the Naga.") { EmptyView() }
    }
}

private struct UpdateNotice: View {
    let version: String
    let page: URL

    var body: some View {
        HStack {
            Label("Version \(version) is available.", systemImage: "arrow.down.circle.fill")
            Spacer()
            Link("View Release", destination: page)
        }
        .padding(12)
        .background(.quaternary, in: .rect(cornerRadius: 8))
    }
}

struct UpdateSettings: View {
    @Bindable var updates: UpdateChecker

    var body: some View {
        Form {
            Toggle("Check for updates once a day", isOn: $updates.isAutomatic)
            Text("Asks GitHub for the newest release. GitHub sees your IP address, as with any web request. Nothing about your mouse is sent.")
                .font(.callout).foregroundStyle(.secondary)
            HStack {
                Button("Check Now") { Task { await updates.check() } }.disabled(updates.isChecking)
                switch updates.result {
                case .none: EmptyView()
                case .current: Text("No newer release.")
                case .available(let release): Link("Version \(release.version) is available", destination: release.page)
                case .failed: Text("Could not check for updates.")
                }
            }
        }
        .padding(20)
        .frame(width: 400)
    }
}

private struct ButtonGrid: View {
    let profile: Profile
    @Binding var selection: SideButton?

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(88), spacing: 8), count: 3), spacing: 8) {
            ForEach(SideButton.all) { button in
                SideButtonCell(number: button.number, key: profile[button]?.label ?? button.defaultKey,
                               isBound: profile[button] != nil, isSelected: selection == button) { selection = button }
            }
        }
        .frame(width: 280)
    }
}

private struct SideButtonCell: View {
    let number: Int
    let key: String
    let isBound: Bool
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            VStack(spacing: 2) {
                Text("\(number)").font(.caption).foregroundStyle(.secondary)
                Text(key).fontWeight(isBound ? .semibold : .regular).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(width: 88, height: 52)
            .background(.quaternary, in: .rect(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8).strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Side button \(number), types \(key)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct BindingEditor: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let button = model.selection {
                Text("Side button \(button.number)").font(.headline)
                Picker("Types", selection: Binding(get: { model.profile[button] }, set: { model.bind(button, to: $0) })) {
                    Text("Its own key (\(button.defaultKey))").tag(Key?.none)
                    ForEach(Key.Group.allCases, id: \.self) { group in
                        Section(group.rawValue) {
                            ForEach(Key.all.filter { $0.group == group }) { Text($0.label).tag(Key?.some($0)) }
                        }
                    }
                }
            } else {
                Text("Select a side button to change what it types.").foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ActiveToggle: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Use these bindings", isOn: Binding(get: { model.profile.isActive }, set: { model.setActive($0) }))
                .toggleStyle(.switch)
            Text(caption).font(.callout).foregroundStyle(.secondary)
        }
    }

    private var caption: LocalizedStringKey {
        guard model.profile.isActive else { return "Off. This app is not changing the side buttons." }
        if model.isApplied && model.karabinerHoldsMouse { return "Set, but Karabiner-Elements is using the mouse." }
        return model.isApplied ? "Set, and set again after a replug while this app is open." : "Waiting for the mouse or permission."
    }
}

private struct LoginToggle: View {
    @Bindable var loginItem: LoginItem

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Open at login", isOn: Binding(get: { loginItem.isEnabled }, set: { loginItem.set($0) }))
                .toggleStyle(.switch)
            if loginItem.needsApproval {
                HStack {
                    Text("Allow it in Login Items settings.").font(.callout).foregroundStyle(.secondary)
                    Button("Open Settings") { SMAppService.openSystemSettingsLoginItems() }
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in loginItem.refresh() }
        .alert("Configurator", isPresented: Binding(get: { loginItem.error != nil }, set: { if !$0 { loginItem.error = nil } })) {
            Button("OK") {}
        } message: {
            Text(loginItem.error ?? "")
        }
    }
}

private struct DPIEditor: View {
    let current: Int?
    let isWriting: Bool
    let write: (Int) -> Void
    @State private var value = 1800.0

    var body: some View {
        HStack {
            Slider(value: $value, in: Double(DPI.range.lowerBound)...Double(DPI.range.upperBound)) { Text("Sensitivity") }
                .accessibilityValue("\(rounded) DPI")
            Text("\(rounded) DPI").monospacedDigit().frame(width: 80, alignment: .trailing)
            Button("Set") { write(rounded) }
                .disabled(current == nil || isWriting || rounded == current)
        }
        .disabled(current == nil)
        .onChange(of: current, initial: true) { if let current { value = Double(current) } }
    }

    private var rounded: Int { Int((value / 100).rounded()) * 100 }
}
