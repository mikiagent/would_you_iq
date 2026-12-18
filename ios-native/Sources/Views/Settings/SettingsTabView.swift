import SwiftUI

struct SettingsTabView: View {
    @Environment(WouldYouIQStore.self) private var store

    @State private var nameDraft: String = ""
    @State private var confirmReset: Bool = false
    @State private var analyticsOptedOut: Bool = Analytics.isOptedOut

    private var appVersionLabel: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "8"
        return "Version \(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile") {
                    HStack {
                        Text("Display Name")
                        Spacer()
                        TextField("Your name", text: $nameDraft)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(AppTheme.violetSoft)
                            .onSubmit {
                                store.updateUserName(nameDraft)
                            }
                            .onChange(of: nameDraft) { _, newValue in
                                store.updateUserName(newValue)
                            }
                    }

                    HStack {
                        Text("Level & XP")
                        Spacer()
                        Text("Lv \(store.levelInfo.level) · \(store.snapshot.user.xp) XP")
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    HStack {
                        Text("Streak & Comparisons")
                        Spacer()
                        Text("🔥 \(store.snapshot.user.streak)d · \(store.snapshot.user.comparisonsTotal) choices")
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Section("Preferences") {
                    Toggle("Haptic Feedback", isOn: Binding(
                        get: { store.snapshot.hapticsEnabled },
                        set: { store.setHapticsEnabled($0) }
                    ))
                    Toggle("Share Anonymous Usage Data", isOn: Binding(
                        get: { !analyticsOptedOut },
                        set: {
                            analyticsOptedOut = !$0
                            Analytics.isOptedOut = !$0
                        }
                    ))
                    .accessibilityIdentifier("settings_usage_data")
                }

                Section("Your Data (Stored On-Device)") {
                    ShareLink(
                        "Export Data (JSON)",
                        item: String(data: store.exportJSONData(), encoding: .utf8) ?? "{}"
                    )

                    Button {
                        store.loadSampleData()
                    } label: {
                        Label("Load Sample Data", systemImage: "wand.and.stars")
                    }

                    Button {
                        store.replayOnboarding()
                    } label: {
                        Label("Replay Onboarding", systemImage: "arrow.counterclockwise")
                    }

                    Button(role: .destructive) {
                        confirmReset = true
                    } label: {
                        Label("Delete All Local Data", systemImage: "trash")
                    }
                    .accessibilityIdentifier("settings_delete_all")
                }

                Section {
                    if let privacyURL = URL(string: "https://mikiagent.github.io/would_you_iq/privacy/") {
                        Link(destination: privacyURL) {
                            Label("Privacy Policy", systemImage: "hand.raised.fill")
                        }
                    }
                    if let supportURL = URL(string: "https://mikiagent.github.io/would_you_iq/support/") {
                        Link(destination: supportURL) {
                            Label("Support", systemImage: "questionmark.circle")
                        }
                    }
                } header: {
                    Text("Privacy & Support")
                } footer: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("WouldYouIQ stores all tasks, rankings, and budget entries locally on your iPhone. No account is needed. Anonymous usage data (which screens and features are used, never what you type) helps improve the app; turn it off above.")
                        Text(appVersionLabel)
                    }
                    .padding(.top, 6)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.bg)
            .navigationTitle("Settings")
        }
        .preferredColorScheme(.dark)
        .onAppear {
            nameDraft = store.snapshot.user.name
        }
        .alert("Delete All Local Data?", isPresented: $confirmReset) {
            Button("Delete Everything", role: .destructive) {
                store.resetAllData()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes all tasks, ELO rankings, budget entries, and progress stored on this device.")
        }
    }
}
