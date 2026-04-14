import SwiftUI

struct SettingsView: View {
    @State private var targetLanguage: String = AppSettings.shared.targetLanguage
    @State private var overlayTriggerEnabled: Bool = AppSettings.shared.overlayTriggerEnabled
    @State private var showSaved: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 4) {
                Image(systemName: "character.bubble")
                    .font(.system(size: 28))
                    .foregroundColor(.accentColor)
                Text("InstantTranslator")
                    .font(.headline)
            }
            .padding(.top, 20)
            .padding(.bottom, 16)

            Form {
                Section("Authentication") {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Using Claude CLI")
                            .font(.body)
                        Spacer()
                    }
                    Text("Run 'claude setup-token' in Terminal if not authenticated")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section("Translation") {
                    Picker("Target Language", selection: $targetLanguage) {
                        ForEach(LanguageCatalog.all, id: \.self) { lang in
                            Text(lang).tag(lang)
                        }
                    }

                    Toggle("Enable drag-select preview", isOn: $overlayTriggerEnabled)

                    Text("Select text on a webpage, then press Control to show a translation bubble near the selection.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section("Shortcuts") {
                    HStack {
                        Text("Translate")
                        Spacer()
                        Text("⌥⇧T")
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Fix Grammar")
                        Spacer()
                        Text("⌥⇧G")
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Selection Overlay")
                        Spacer()
                        Text("Select + Control")
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                if showSaved {
                    Text("Saved!")
                        .foregroundColor(.green)
                        .font(.caption)
                        .transition(.opacity)
                }
                Spacer()
                Button("Save") {
                    save()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .frame(width: 400, height: 470)
        .onAppear { load() }
    }

    private func load() {
        targetLanguage = AppSettings.shared.targetLanguage
        overlayTriggerEnabled = AppSettings.shared.overlayTriggerEnabled
    }

    private func save() {
        AppSettings.shared.targetLanguage = targetLanguage
        AppSettings.shared.overlayTriggerEnabled = overlayTriggerEnabled
        withAnimation {
            showSaved = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation {
                showSaved = false
            }
        }
    }
}
