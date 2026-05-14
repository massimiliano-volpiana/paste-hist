import SwiftUI
import Carbon
import AppKit

struct SettingsView: View {
    @ObservedObject private var settings = AppSettings.shared

    var body: some View {
        VStack(spacing: 0) {
            Group {
                // General section
                SettingsSectionLabel("General")

                SettingsRow {
                    Text("Launch at login")
                        .font(.system(size: 13))
                    Spacer()
                    Toggle("", isOn: $settings.launchAtLogin)
                        .toggleStyle(.checkbox)
                        .labelsHidden()
                }

                Divider()

                // History section
                SettingsSectionLabel("History")

                SettingsRow {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Capture images")
                            .font(.system(size: 13))
                        Text("Stored on disk, deleted when the item is removed")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: $settings.captureImages)
                        .toggleStyle(.checkbox)
                        .labelsHidden()
                }

                Divider().padding(.leading, 14)

                SettingsRow {
                    Text("Keep history between restarts")
                        .font(.system(size: 13))
                    Spacer()
                    Toggle("", isOn: $settings.persistHistory)
                        .toggleStyle(.checkbox)
                        .labelsHidden()
                }

                Divider().padding(.leading, 14)

                SettingsRow {
                    Text("Max items")
                        .font(.system(size: 13))
                    Spacer()
                    Stepper("\(settings.maxItems)", value: $settings.maxItems, in: 10...500, step: 10)
                        .font(.system(size: 13))
                        .fixedSize()
                }
            }

            Divider()

            // Shortcut section
            SettingsSectionLabel("Shortcut")

            SettingsRow {
                Text("Open PasteIt")
                    .font(.system(size: 13))
                Spacer()
                KeyRecorderButton(
                    keyCode: $settings.hotkeyKeyCode,
                    modifiers: $settings.hotkeyModifiers
                )
            }

            Divider()
        }
        .background(.regularMaterial)
        .frame(width: 340)
        .fixedSize()
    }
}

private struct SettingsSectionLabel: View {
    let title: String
    init(_ title: String) { self.title = title }
    var body: some View {
        HStack {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 2)
    }
}

private struct SettingsRow<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        HStack { content }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
    }
}

// MARK: - Key recorder

struct KeyRecorderButton: View {
    @Binding var keyCode: UInt32
    @Binding var modifiers: UInt32
    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        Button(action: toggleRecording) {
            Text(isRecording ? "Press shortcut…" : AppSettings.displayString(for: keyCode, modifiers: modifiers))
                .font(.system(size: 12))
                .frame(minWidth: 80)
        }
        .buttonStyle(.bordered)
        .foregroundColor(isRecording ? .accentColor : .primary)
        .onDisappear { stopRecording() }
    }

    private func toggleRecording() {
        isRecording ? stopRecording() : startRecording()
    }

    private func startRecording() {
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { stopRecording(); return nil }
            let mods = event.modifierFlags
            guard mods.contains(.command) || mods.contains(.control) else { return nil }
            var carbonMods: UInt32 = 0
            if mods.contains(.command) { carbonMods |= UInt32(cmdKey) }
            if mods.contains(.shift)   { carbonMods |= UInt32(shiftKey) }
            if mods.contains(.option)  { carbonMods |= UInt32(optionKey) }
            if mods.contains(.control) { carbonMods |= UInt32(controlKey) }
            keyCode   = UInt32(event.keyCode)
            modifiers = carbonMods
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        isRecording = false
        if let m = monitor { NSEvent.removeMonitor(m); monitor = nil }
    }
}
