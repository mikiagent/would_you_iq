import SwiftUI

struct WouldYouArenaView: View {
    @Environment(WouldYouIQStore.self) private var store

    @State private var dragOffset: CGSize = .zero
    @State private var confettiTrigger: Int = 0

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            VStack(spacing: 14) {
                headerBar
                xpAndStreakBar
                dailyProgressPills

                Spacer(minLength: 4)

                if let pair = store.currentArenaPair {
                    arenaStage(pair: pair)
                } else {
                    emptyArenaState
                }

                Spacer(minLength: 4)

                if store.currentArenaPair != nil {
                    actionButtons
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 12)

            if store.showDailyCompletion {
                dailyCompletionOverlay
            }
        }
    }

    private var headerBar: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "bolt.fill")
                    .foregroundStyle(AppTheme.gold)
                Text("WouldYouIQ")
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(AppTheme.violetSoft)
            }

            Spacer()

            HStack(spacing: 4) {
                ForEach(ArenaMode.allCases) { mode in
                    let isSelected = store.arenaMode == mode
                    Button {
                        HapticEngine.selection(enabled: store.snapshot.hapticsEnabled)
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                            store.setArenaMode(mode)
                        }
                    } label: {
                        Text(mode.label)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(
                                isSelected ? AppTheme.violet : Color.clear,
                                in: Capsule()
                            )
                            .foregroundStyle(isSelected ? .white : AppTheme.textSecondary)
                    }
                    .accessibilityIdentifier("arena_mode_\(mode.rawValue)")
                }
            }
            .padding(3)
            .background(AppTheme.s1, in: Capsule())
            .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
        }
    }

    private var xpAndStreakBar: some View {
        let level = store.levelInfo
        return HStack(spacing: 12) {
            Text("Lv \(level.level)")
                .font(.caption.weight(.heavy))
                .foregroundStyle(AppTheme.gold)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppTheme.s3)
                    Capsule()
                        .fill(LinearGradient(colors: [AppTheme.violet, AppTheme.gold], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(8, geo.size.width * level.progress))
                }
            }
            .frame(height: 6)

            Text("\(level.currentXP)/\(level.neededXP) XP")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.textMuted)
                .monospacedDigit()

            Divider()
                .frame(height: 14)
                .overlay(AppTheme.border)

            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .font(.caption)
                    .foregroundStyle(AppTheme.amber)
                Text("\(store.snapshot.user.streak)D")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .cardSurface(background: AppTheme.s1, cornerRadius: 14)
    }

    private var dailyProgressPills: some View {
        let filled = min(EloEngine.dailyTargetRounds, store.arenaProgress % (EloEngine.dailyTargetRounds + 1))
        let displayFilled = store.arenaProgress >= EloEngine.dailyTargetRounds && store.showDailyCompletion
            ? EloEngine.dailyTargetRounds
            : filled
        return HStack(spacing: 8) {
            ForEach(0..<EloEngine.dailyTargetRounds, id: \.self) { idx in
                Capsule()
                    .fill(idx < displayFilled ? AppTheme.violetSoft : AppTheme.s3)
                    .frame(height: 5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Daily calibration progress \(displayFilled) of \(EloEngine.dailyTargetRounds)")
    }

    private func arenaStage(pair: ArenaPair) -> some View {
        let swipeHint = activeSwipeLabel
        return VStack(spacing: 14) {
            Text("WOULD YOU CHOOSE")
                .font(.caption2.weight(.bold))
                .tracking(1.2)
                .foregroundStyle(AppTheme.textMuted)

            ZStack {
                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: "#191538"), Color(hex: "#121325")],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .stroke(swipeHintColor.opacity(abs(dragOffset.width) > 20 || abs(dragOffset.height) > 20 ? 0.85 : 0.4), lineWidth: 1.5)
                            )

                        VStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(AppTheme.violet.opacity(0.24))
                                    .frame(width: 72, height: 72)
                                Text(pair.challenger.emoji)
                                    .font(.system(size: 38))
                            }

                            Text(pair.challenger.title)
                                .font(.title2.weight(.heavy))
                                .foregroundStyle(AppTheme.textPrimary)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.85)
                                .padding(.horizontal, 16)

                            Text(pair.challenger.subtitle)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(AppTheme.s3, in: Capsule())
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .padding(.vertical, 26)

                        if let hint = swipeHint {
                            VStack {
                                HStack {
                                    Text(hint)
                                        .font(.caption.weight(.heavy))
                                        .tracking(0.8)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(swipeHintColor.opacity(0.2), in: Capsule())
                                        .overlay(Capsule().stroke(swipeHintColor, lineWidth: 1.5))
                                        .foregroundStyle(swipeHintColor)
                                    Spacer()
                                }
                                Spacer()
                            }
                            .padding(16)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 225)
                    .offset(dragOffset)
                    .rotationEffect(.degrees(Double(dragOffset.width / 22.0)))
                    .gesture(
                        DragGesture(minimumDistance: 10)
                            .onChanged { value in
                                dragOffset = value.translation
                            }
                            .onEnded { value in
                                handleDragEnded(value: value)
                            }
                    )
                }
            }

            HStack(spacing: 12) {
                Rectangle().fill(AppTheme.border).frame(height: 1)
                Text("OVER")
                    .font(.caption2.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(AppTheme.textMuted)
                Rectangle().fill(AppTheme.border).frame(height: 1)
            }

            HStack(spacing: 10) {
                Image(systemName: "crown.fill")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.gold)
                Text(pair.defender.emoji)
                    .font(.title3)
                Text(pair.defender.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text("\(pair.defender.elo)")
                    .font(.caption.weight(.heavy))
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppTheme.gold.opacity(0.18), in: Capsule())
                    .foregroundStyle(AppTheme.gold)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .cardSurface(
                background: Color(hex: "#151420"),
                borderColor: AppTheme.gold.opacity(0.45),
                cornerRadius: 16
            )
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 8) {
            arenaButton(
                title: "NO",
                systemImage: "arrow.left",
                bg: Color(hex: "#231218"),
                border: AppTheme.coral.opacity(0.45),
                fg: AppTheme.coral,
                identifier: "arena_btn_no"
            ) {
                commit(.defenderWins)
            }

            arenaButton(
                title: "SKIP",
                systemImage: "arrow.up",
                bg: AppTheme.s1,
                border: AppTheme.border,
                fg: AppTheme.textSecondary,
                identifier: "arena_btn_skip"
            ) {
                commit(.skip)
            }

            if store.arenaMode != .projects {
                arenaButton(
                    title: "ESSENTIAL",
                    systemImage: "star.fill",
                    bg: Color(hex: "#211B0D"),
                    border: AppTheme.gold.opacity(0.45),
                    fg: AppTheme.gold,
                    identifier: "arena_btn_essential"
                ) {
                    commit(.markEssential)
                }
            }

            arenaButton(
                title: "YES",
                systemImage: "arrow.right",
                bg: AppTheme.emerald,
                border: AppTheme.emerald,
                fg: Color.black.opacity(0.9),
                identifier: "arena_btn_yes"
            ) {
                commit(.challengerWins)
            }
        }
    }

    private func arenaButton(
        title: String,
        systemImage: String,
        bg: Color,
        border: Color,
        fg: Color,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.caption.weight(.bold))
                Text(title)
                    .font(.caption2.weight(.heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(border, lineWidth: 1))
            .foregroundStyle(fg)
        }
        .accessibilityIdentifier(identifier)
    }

    private var emptyArenaState: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 44))
                .foregroundStyle(AppTheme.emerald)
            Text("Nothing left to debate")
                .font(.title3.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary)
            Text("Add at least two active, non-essential \(store.arenaMode.label.lowercased()) to unlock pairwise ranking.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
        }
        .padding(24)
        .cardSurface(background: AppTheme.s1, cornerRadius: 20)
    }

    private var dailyCompletionOverlay: some View {
        ZStack {
            Color.black.opacity(0.76).ignoresSafeArea()
            ConfettiCanvasView(trigger: confettiTrigger).ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(AppTheme.gold)

                Text("Daily Calibration Complete!")
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)

                Text("Your priority board has been updated from your choices.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 12) {
                    Label("+\(EloEngine.dailyCompletionXP) XP", systemImage: "sparkles")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppTheme.violet.opacity(0.24), in: Capsule())
                        .foregroundStyle(AppTheme.violetSoft)

                    Label("\(store.snapshot.user.streak) Day Streak", systemImage: "flame.fill")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppTheme.amber.opacity(0.2), in: Capsule())
                        .foregroundStyle(AppTheme.amber)
                }

                Button {
                    HapticEngine.impact(.medium, enabled: store.snapshot.hapticsEnabled)
                    store.showDailyCompletion = false
                    store.selectedTab = .forYou
                } label: {
                    Text("See My Priorities")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.emerald, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(Color.black.opacity(0.9))
                }
                .accessibilityIdentifier("arena_see_priorities")

                Button {
                    store.showDailyCompletion = false
                } label: {
                    Text("Keep Ranking")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.vertical, 6)
                }
                .accessibilityIdentifier("arena_keep_ranking")
            }
            .padding(24)
            .cardSurface(background: AppTheme.s1, borderColor: AppTheme.violet.opacity(0.5), cornerRadius: 24)
            .padding(.horizontal, 24)
        }
        .onAppear {
            confettiTrigger += 1
            HapticEngine.notify(.success, enabled: store.snapshot.hapticsEnabled)
        }
    }

    private var activeSwipeLabel: String? {
        if dragOffset.width > 36 { return "YES · PICK THIS" }
        if dragOffset.width < -36 { return "NO · KEEP OVER" }
        if dragOffset.height > 40 && store.arenaMode != .projects { return "PIN ESSENTIAL" }
        if dragOffset.height < -40 { return "SKIP" }
        return nil
    }

    private var swipeHintColor: Color {
        if dragOffset.width > 36 { return AppTheme.emerald }
        if dragOffset.width < -36 { return AppTheme.coral }
        if dragOffset.height > 40 && store.arenaMode != .projects { return AppTheme.gold }
        return AppTheme.violetSoft
    }

    private func handleDragEnded(value: DragGesture.Value) {
        let predictedX = value.predictedEndTranslation.width
        let predictedY = value.predictedEndTranslation.height

        if predictedX > 110 || value.translation.width > 95 {
            commit(.challengerWins)
        } else if predictedX < -110 || value.translation.width < -95 {
            commit(.defenderWins)
        } else if (predictedY > 110 || value.translation.height > 90) && store.arenaMode != .projects {
            commit(.markEssential)
        } else if predictedY < -110 || value.translation.height < -90 {
            commit(.skip)
        } else {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                dragOffset = .zero
            }
        }
    }

    private func commit(_ decision: ArenaDecision) {
        HapticEngine.impact(.medium, enabled: store.snapshot.hapticsEnabled)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            dragOffset = .zero
            store.commitArenaDecision(decision)
        }
    }
}
