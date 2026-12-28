import DrawspeakCore
import SwiftUI
import SafariServices

struct SettingsView: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppPreferences.autoVoice) private var autoVoice = true
    @AppStorage(AppPreferences.drawWithFinger) private var drawWithFinger = false
    @AppStorage(AppPreferences.transcriptionLanguage) private var language = TranscriptionLanguage.automatic.rawValue
    @AppStorage(AppPreferences.refineWithClaude) private var refineWithClaude = true
    @AppStorage(AppPreferences.pullFollowUpsAdditive) private var pullFollowUpsAdditive = true
    @State private var path: [SettingsRoute] = []
    @State private var supportChatOpen = false
    @AppStorage(ProductAnalytics.consentKey) private var analyticsConsent = false

    var body: some View {
        NavigationStack(path: $path) {
            Form {
                Section {
                    Toggle("Record After Marking", isOn: $autoVoice)
                    Toggle("Refine with Claude", isOn: $refineWithClaude)
                    NavigationLink("Refine Instructions") { RefineInstructionsView() }
                    Picker("Language", selection: $language) {
                        ForEach(TranscriptionLanguage.allCases) { option in
                            Text(option.title).tag(option.rawValue)
                        }
                    }
                } header: {
                    Text("Voice")
                } footer: {
                    Text("Audio goes to ElevenLabs; refining sends the marked area and its text to Anthropic.")
                }

                Section {
                    Toggle("Keep Earlier Versions Visible", isOn: $pullFollowUpsAdditive)
                } header: {
                    Text("Pulled Versions")
                } footer: {
                    Text(pullFollowUpsAdditive
                         ? "A newer version of a proposal is added as its own column next to the earlier one."
                         : "A newer version of a proposal replaces the earlier one in the same column. Earlier versions stay in its version menu.")
                }

                MarksSettingsSection()

                Section("Apple Pencil") {
                    Toggle("Draw with Finger", isOn: $drawWithFinger)
                }

                T3ConnectionSection(connection: model.connection) { path.append(.pairing) }

                if ProductAnalytics.shared.configured {
                    Section {
                        Toggle("Share optional product analytics", isOn: Binding(
                            get: { analyticsConsent },
                            set: { value in
                                analyticsConsent = value
                                ProductAnalytics.shared.consentChanged(value)
                            }
                        ))
                    } footer: {
                        Text("Off by default. Sends only confirmed feedback milestone counts and a random local identifier to PostHog in the EU. Network requests expose an IP address to the recipient; no review content, audio, account details or thread identifiers are sent. Turning it off stops future events and removes the local identifier.")
                    }
                }

                Section("About") {
                    if supportChatURL != nil {
                    Button("Support chat") { supportChatOpen = true }
                    Text("AI helps with general questions. Other requests go to our team. Do not include private reviews or pairing codes.").font(.caption)
                    }
                    LabeledContent("Version", value: Bundle.main.versionDescription)
                }
            }
            .navigationDestination(for: SettingsRoute.self) { route in
                switch route {
                case .pairing: T3PairingDestination(connection: model.connection)
                }
            }
            .navigationTitle("Settings")
            #if DEBUG
            .task {
                // Simulator check: push pairing, then change the connection state the way
                // pairing does, and confirm the pushed screen stays.
                guard DebugLaunch.requestedState == .pairing else { return }
                path = [.pairing]
                try? await Task.sleep(for: .seconds(1))
                await model.connection.reconnect()
            }
            #endif
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close, action: dismiss.callAsFunction)
                }
            }
        }
        .tint(.primary)
        .frame(idealHeight: ShellMetrics.settingsHeight)
        .presentationSizing(.form.fitted(horizontal: false, vertical: true))
        .sheet(isPresented: $supportChatOpen) {
            if let url = supportChatURL { SupportChatSafari(url: url) }
        }
    }
}

private struct SupportChatSafari: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

private var supportChatURL: URL? {
    // Public website routing identifier for the anonymous Chatwoot chat. No account data or history token is added.
    var components = URLComponents(string: "https://support.wyderka.cc/widget")
    components?.queryItems = [URLQueryItem(name: "website_token", value: "hEAk1gdJwvxMKLJ1QJJ7Cyfu")]
    return components?.url
}
