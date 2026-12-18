import SwiftUI

struct ForYouTabView: View {
    @Environment(WouldYouIQStore.self) private var store

    @State private var skipIndex: Int = 0
    @State private var runnerTask: PriorityTask?
    @State private var confettiTrigger: Int = 0
    @State private var cardDragY: CGFloat = 0

    var body: some View {
        let queue = store.forYouQueue
        let activeTask = queue.isEmpty ? nil : queue[skipIndex % queue.count]

        ZStack {
            AppTheme.bg.ignoresSafeArea()
            ConfettiCanvasView(trigger: confettiTrigger).ignoresSafeArea()

            VStack(spacing: 16) {
                headerBar(queueCount: queue.count)

                Spacer(minLength: 4)

                if let task = activeTask {
                    let rankPosition = (queue.firstIndex(where: { $0.id == task.id }) ?? 0) + 1
                    focusCard(task: task, rank: rankPosition)
                        .offset(y: cardDragY)
                        .gesture(
                            DragGesture(minimumDistance: 12)
                                .onChanged { value in
                                    if value.translation.height < 0 {
                                        cardDragY = value.translation.height * 0.65
                                    }
                                }
                                .onEnded { value in
                                    if value.translation.height < -80 || value.predictedEndTranslation.height < -110 {
                                        skipToNext(queueCount: queue.count)
                                    }
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                        cardDragY = 0
                                    }
                                }
                        )
                } else {
                    emptyState
                }

                Spacer(minLength: 4)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .sheet(item: $runnerTask) { task in
            FocusRunnerSheet(task: task)
        }
    }

    private func headerBar(queueCount: Int) -> some View {
        HStack {
            Text("For You")
                .font(.largeTitle.weight(.heavy))
                .foregroundStyle(AppTheme.textPrimary)

            Spacer()

            if queueCount > 0 {
                Text("\((skipIndex % queueCount) + 1) of \(queueCount)")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.s1, in: Capsule())
                    .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private func focusCard(task: PriorityTask, rank: Int) -> some View {
        VStack(spacing: 18) {
            HStack {
                HStack(spacing: 6) {
                    Text(rank == 1 ? "🥇" : (rank == 2 ? "🥈" : (rank == 3 ? "🥉" : "#\(rank)")))
                    Text("#\(rank) Priority")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.gold)
                    if task.isEssential {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.gold)
                    }
                }

                Spacer()

                Text("ELO \(task.elo)")
                    .font(.caption.weight(.heavy))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppTheme.gold.opacity(0.15), in: Capsule())
                    .overlay(Capsule().stroke(AppTheme.gold.opacity(0.4), lineWidth: 1))
                    .foregroundStyle(AppTheme.gold)
            }

            VStack(spacing: 12) {
                Text(task.emoji)
                    .font(.system(size: 62))

                Text(task.title)
                    .font(.title.weight(.heavy))
                    .foregroundStyle(AppTheme.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Label(task.formattedDuration, systemImage: "timer")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)

                    if let deadline = task.deadline.shortLabel {
                        Text("· \(deadline)")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(task.deadline == .today ? AppTheme.coral : AppTheme.amber)
                    }
                }

                if !task.detail.isEmpty {
                    Text(task.detail)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 6)
                }
            }

            if !task.subtasks.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(task.completedSubtasksCount) of \(task.subtasks.count) steps ready")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.violetSoft)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(AppTheme.s2, in: Capsule())
            }

            VStack(spacing: 10) {
                Button {
                    HapticEngine.impact(.medium, enabled: store.snapshot.hapticsEnabled)
                    runnerTask = task
                    Analytics.capture(.focusStarted)
                } label: {
                    Label("Start Focus", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(AppTheme.emerald, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(Color.black.opacity(0.9))
                }
                .accessibilityIdentifier("foryou_start_focus")

                HStack(spacing: 10) {
                    Button {
                        HapticEngine.notify(.success, enabled: store.snapshot.hapticsEnabled)
                        confettiTrigger += 1
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            store.toggleTaskDone(id: task.id)
                            skipIndex = 0
                        }
                    } label: {
                        Label("Done", systemImage: "checkmark")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(AppTheme.s2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(AppTheme.emerald)
                    }
                    .accessibilityIdentifier("foryou_mark_done")

                    Button {
                        skipToNext(queueCount: store.forYouQueue.count)
                    } label: {
                        Label("Skip", systemImage: "forward.fill")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(AppTheme.s2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .accessibilityIdentifier("foryou_skip")
                }
            }

            Label("Swipe up to skip", systemImage: "arrow.up")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.textMuted)
        }
        .padding(22)
        .cardSurface(
            background: AppTheme.s1,
            borderColor: task.isEssential ? AppTheme.gold.opacity(0.45) : AppTheme.border,
            cornerRadius: 24
        )
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "sparkles")
                .font(.system(size: 46))
                .foregroundStyle(AppTheme.emerald)
            Text("All caught up!")
                .font(.title2.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary)
            Text("Every active task is complete. Add a new task in Tasks or calibrate more priorities.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .cardSurface(background: AppTheme.s1, cornerRadius: 22)
    }

    private func skipToNext(queueCount: Int) {
        guard queueCount > 1 else { return }
        HapticEngine.selection(enabled: store.snapshot.hapticsEnabled)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.88)) {
            skipIndex = (skipIndex + 1) % queueCount
        }
    }
}
