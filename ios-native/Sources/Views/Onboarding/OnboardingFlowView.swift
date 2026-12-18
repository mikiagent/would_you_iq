import SwiftUI

struct OnboardingFlowView: View {
    @Environment(WouldYouIQStore.self) private var store

    enum Step: Int, CaseIterable {
        case name = 0
        case priorities = 1
        case tournament = 2
        case reveal = 3
    }

    @State private var step: Step = .name
    @State private var nameInput: String = ""
    @State private var selectedIds: Set<String> = []
    @State private var seedTasks: [PriorityTask] = []
    @State private var pairs: [(String, String)] = []
    @State private var roundIndex: Int = 0
    @State private var confettiTrigger: Int = 0

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                progressHeader
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                switch step {
                case .name:
                    nameStep
                case .priorities:
                    prioritiesStep
                case .tournament:
                    tournamentStep
                case .reveal:
                    revealStep
                }
            }

            if step == .reveal {
                ConfettiCanvasView(trigger: confettiTrigger)
                    .ignoresSafeArea()
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            Analytics.capture(.onboardingStarted)
            Analytics.screen("onboarding_step_1")
        }
        .onChange(of: step) { _, newStep in
            Analytics.screen("onboarding_step_\(newStep.rawValue + 1)")
        }
    }

    private var progressHeader: some View {
        HStack(spacing: 8) {
            ForEach(Step.allCases, id: \.rawValue) { item in
                Capsule()
                    .fill(item.rawValue <= step.rawValue ? AppTheme.violet : AppTheme.s3)
                    .frame(height: 5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Onboarding step \(step.rawValue + 1) of 4")
    }

    private var nameStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            Spacer()

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(AppTheme.gold)
                    Text("WouldYouIQ")
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(AppTheme.violetSoft)
                }

                Text("Stop guessing what to do next.")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Make quick two-choice decisions. WouldYouIQ learns your true priorities with a personal ELO ranking. Your tasks stay on your iPhone.")
                    .font(.body)
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("WHAT SHOULD WE CALL YOU?")
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textMuted)

                TextField("Your name", text: $nameInput)
                    .textFieldStyle(.plain)
                    .font(.title3.weight(.semibold))
                    .padding(16)
                    .cardSurface(background: AppTheme.s1, cornerRadius: 14)
                    .submitLabel(.continue)
                    .onSubmit {
                        advanceFromName()
                    }
                    .accessibilityIdentifier("onboarding_name_field")
            }

            Spacer()

            VStack(spacing: 12) {
                Button {
                    advanceFromName()
                } label: {
                    Text("Continue")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(AppTheme.violet, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(.white)
                }
                .accessibilityIdentifier("onboarding_continue_name")

                Button {
                    HapticEngine.impact(.light, enabled: store.snapshot.hapticsEnabled)
                    store.loadSampleData()
                } label: {
                    Text("Try with Sample Data")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.s2, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .accessibilityIdentifier("onboarding_sample_data")
            }
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 20)
    }

    private var prioritiesStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Pick at least 4 priorities")
                    .font(.title.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Select the areas you want to rank first (\(selectedIds.count)/4 minimum).")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(.top, 20)

            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(SampleData.onboardingOptions) { option in
                        let isSelected = selectedIds.contains(option.id)
                        Button {
                            HapticEngine.selection(enabled: store.snapshot.hapticsEnabled)
                            if isSelected {
                                selectedIds.remove(option.id)
                            } else {
                                selectedIds.insert(option.id)
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Text(option.emoji)
                                    .font(.title3)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(option.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                    Text("\(option.minutes) min")
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.textMuted)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                            .cardSurface(
                                background: isSelected ? AppTheme.violet.opacity(0.22) : AppTheme.s1,
                                borderColor: isSelected ? AppTheme.violet : AppTheme.border,
                                cornerRadius: 14
                            )
                        }
                        .accessibilityIdentifier("priority_option_\(option.id)")
                    }
                }
                .padding(.bottom, 12)
            }

            Button {
                startTournament()
            } label: {
                Text(selectedIds.count >= 4 ? "Start Quick Ranking" : "Pick \(4 - selectedIds.count) more")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(selectedIds.count >= 4 ? AppTheme.violet : AppTheme.s3, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(selectedIds.count >= 4 ? .white : AppTheme.textMuted)
            }
            .disabled(selectedIds.count < 4)
            .padding(.bottom, 24)
            .accessibilityIdentifier("onboarding_start_tournament")
        }
        .padding(.horizontal, 20)
    }

    private var tournamentStep: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("ROUND \(min(roundIndex + 1, 3)) OF 3")
                    .font(.caption.weight(.bold))
                    .tracking(1.0)
                    .foregroundStyle(AppTheme.violetSoft)
                Text("Which would you do first?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Tap a card to build your starting Priority DNA.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(.top, 24)

            if roundIndex < pairs.count {
                let pair = pairs[roundIndex]
                if let left = seedTasks.first(where: { $0.id == pair.0 }),
                   let right = seedTasks.first(where: { $0.id == pair.1 }) {
                    VStack(spacing: 14) {
                        tournamentCard(task: left, label: "OPTION A", accent: AppTheme.violet, identifier: "tournament_option_a") {
                            pickTournamentWinner(winnerId: left.id, loserId: right.id)
                        }

                        Text("VS")
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(AppTheme.textMuted)

                        tournamentCard(task: right, label: "OPTION B", accent: AppTheme.cyan, identifier: "tournament_option_b") {
                            pickTournamentWinner(winnerId: right.id, loserId: left.id)
                        }
                    }
                    .padding(.top, 8)
                }
            }

            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private func tournamentCard(
        task: PriorityTask,
        label: String,
        accent: Color,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Text(label)
                    .font(.caption2.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(accent)
                Text(task.emoji)
                    .font(.system(size: 46))
                Text(task.title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(task.formattedDuration)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(AppTheme.s3, in: Capsule())
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 26)
            .padding(.horizontal, 16)
            .cardSurface(background: AppTheme.s1, borderColor: accent.opacity(0.45), cornerRadius: 22)
        }
        .accessibilityIdentifier(identifier)
    }

    private var revealStep: some View {
        let topThree = Array(EloEngine.forYouQueue(tasks: seedTasks).prefix(3))
        return VStack(spacing: 20) {
            Spacer()

            VStack(spacing: 8) {
                Text("YOUR PRIORITY DNA")
                    .font(.caption.weight(.bold))
                    .tracking(1.0)
                    .foregroundStyle(AppTheme.gold)
                Text("Ready, \(displayName).")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Here are your top priorities right now. Keep calibrating daily to sharpen your focus.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 10) {
                ForEach(Array(topThree.enumerated()), id: \.element.id) { index, task in
                    HStack(spacing: 12) {
                        Text(index == 0 ? "🥇" : (index == 1 ? "🥈" : "🥉"))
                            .font(.title2)
                        Text(task.emoji)
                            .font(.title2)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.title)
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(task.formattedDuration)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textMuted)
                        }
                        Spacer()
                        Text("ELO \(task.elo)")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(AppTheme.s3, in: Capsule())
                            .foregroundStyle(AppTheme.violetSoft)
                    }
                    .padding(14)
                    .cardSurface(
                        background: AppTheme.s1,
                        borderColor: index == 0 ? AppTheme.gold.opacity(0.6) : AppTheme.border,
                        cornerRadius: 16
                    )
                }
            }

            Spacer()

            Button {
                HapticEngine.notify(.success, enabled: store.snapshot.hapticsEnabled)
                store.completeOnboarding(name: displayName, tasks: seedTasks)
            } label: {
                Text("Start Using WouldYouIQ")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(AppTheme.emerald, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(Color.black.opacity(0.9))
            }
            .padding(.bottom, 24)
            .accessibilityIdentifier("onboarding_finish")
        }
        .padding(.horizontal, 20)
        .onAppear {
            confettiTrigger += 1
        }
    }

    private var displayName: String {
        let trimmed = nameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Friend" : trimmed
    }

    private func advanceFromName() {
        HapticEngine.impact(.light, enabled: store.snapshot.hapticsEnabled)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.9)) {
            step = .priorities
        }
    }

    private func startTournament() {
        let chosen = SampleData.onboardingOptions.filter { selectedIds.contains($0.id) }
        seedTasks = SampleData.buildTasks(from: chosen)
        pairs = SampleData.buildTournamentPairs(for: seedTasks)
        roundIndex = 0
        HapticEngine.impact(.medium, enabled: store.snapshot.hapticsEnabled)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.9)) {
            step = .tournament
        }
    }

    private func pickTournamentWinner(winnerId: String, loserId: String) {
        HapticEngine.impact(.medium, enabled: store.snapshot.hapticsEnabled)
        if let wIdx = seedTasks.firstIndex(where: { $0.id == winnerId }),
           let lIdx = seedTasks.firstIndex(where: { $0.id == loserId }) {
            let updated = EloEngine.updateElo(winner: seedTasks[wIdx].elo, loser: seedTasks[lIdx].elo)
            seedTasks[wIdx].elo = updated.winner
            seedTasks[wIdx].comparisonsCount += 1
            seedTasks[lIdx].elo = updated.loser
            seedTasks[lIdx].comparisonsCount += 1
        }

        if roundIndex + 1 < pairs.count {
            roundIndex += 1
        } else {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                step = .reveal
            }
        }
    }
}
