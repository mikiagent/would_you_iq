import SwiftUI

struct FocusRunnerSheet: View {
    @Environment(WouldYouIQStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let task: PriorityTask

    @State private var remainingSeconds: Int
    @State private var totalSeconds: Int
    @State private var isRunning: Bool = false

    init(task: PriorityTask) {
        self.task = task
        let secs = max(5, task.timeEstimateMinutes) * 60
        _remainingSeconds = State(initialValue: secs)
        _totalSeconds = State(initialValue: secs)
    }

    private var liveTask: PriorityTask {
        store.snapshot.tasks.first(where: { $0.id == task.id }) ?? task
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 22) {
                        VStack(spacing: 6) {
                            Text(liveTask.emoji)
                                .font(.system(size: 46))
                            Text(liveTask.title)
                                .font(.title2.weight(.heavy))
                                .foregroundStyle(AppTheme.textPrimary)
                                .multilineTextAlignment(.center)
                        }

                        timerRing

                        HStack(spacing: 12) {
                            Button {
                                isRunning.toggle()
                                HapticEngine.impact(.light, enabled: store.snapshot.hapticsEnabled)
                            } label: {
                                Label(isRunning ? "Pause" : "Start", systemImage: isRunning ? "pause.fill" : "play.fill")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(isRunning ? AppTheme.amber : AppTheme.violet, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .foregroundStyle(isRunning ? Color.black.opacity(0.9) : .white)
                            }
                            .accessibilityIdentifier("runner_toggle_timer")

                            Button {
                                remainingSeconds += 300
                                totalSeconds = max(totalSeconds, remainingSeconds)
                            } label: {
                                Text("+5m")
                                    .font(.subheadline.weight(.bold))
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)
                                    .cardSurface(background: AppTheme.s2, cornerRadius: 14)
                                    .foregroundStyle(AppTheme.textPrimary)
                            }

                            Button {
                                isRunning = false
                                remainingSeconds = totalSeconds
                            } label: {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.subheadline.weight(.bold))
                                    .padding(14)
                                    .cardSurface(background: AppTheme.s2, cornerRadius: 14)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            .accessibilityLabel("Reset timer")
                        }

                        if !liveTask.subtasks.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("ACTION STEPS")
                                    .font(.caption.weight(.bold))
                                    .tracking(0.8)
                                    .foregroundStyle(AppTheme.textMuted)

                                ForEach(liveTask.subtasks) { sub in
                                    Button {
                                        HapticEngine.selection(enabled: store.snapshot.hapticsEnabled)
                                        store.toggleSubtask(taskId: liveTask.id, subtaskId: sub.id)
                                    } label: {
                                        HStack(alignment: .top, spacing: 10) {
                                            Image(systemName: sub.isDone ? "checkmark.circle.fill" : "circle")
                                                .font(.title3)
                                                .foregroundStyle(sub.isDone ? AppTheme.emerald : AppTheme.violetSoft)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("\(sub.emoji) \(sub.title)")
                                                    .font(.subheadline.weight(.bold))
                                                    .foregroundStyle(sub.isDone ? AppTheme.textMuted : AppTheme.textPrimary)
                                                    .strikethrough(sub.isDone)
                                                if !sub.why.isEmpty {
                                                    Text(sub.why)
                                                        .font(.caption)
                                                        .foregroundStyle(AppTheme.textSecondary)
                                                }
                                            }
                                            Spacer()
                                        }
                                        .padding(12)
                                        .cardSurface(background: AppTheme.s1, cornerRadius: 14)
                                    }
                                }
                            }
                        }

                        Button {
                            HapticEngine.notify(.success, enabled: store.snapshot.hapticsEnabled)
                            if !liveTask.isDone {
                                store.toggleTaskDone(id: liveTask.id)
                            }
                            dismiss()
                        } label: {
                            Label("Complete Task (+\(EloEngine.taskDoneXP) XP)", systemImage: "checkmark.circle.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(AppTheme.emerald, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .foregroundStyle(Color.black.opacity(0.9))
                        }
                        .accessibilityIdentifier("runner_complete_task")
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Focus Runner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .accessibilityIdentifier("runner_close")
                }
            }
        }
        .preferredColorScheme(.dark)
        .task(id: isRunning) {
            guard isRunning else { return }
            while !Task.isCancelled && isRunning && remainingSeconds > 0 {
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled && isRunning && remainingSeconds > 0 {
                    remainingSeconds -= 1
                }
            }
            if remainingSeconds == 0 {
                isRunning = false
                HapticEngine.notify(.success, enabled: store.snapshot.hapticsEnabled)
            }
        }
    }

    private var timerRing: some View {
        let progress = totalSeconds > 0 ? Double(remainingSeconds) / Double(totalSeconds) : 0
        return ZStack {
            Circle()
                .stroke(AppTheme.s3, lineWidth: 14)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    LinearGradient(colors: [AppTheme.violet, AppTheme.emerald], startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.25), value: progress)

            VStack(spacing: 4) {
                Text(formattedTime)
                    .font(.system(size: 42, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.textPrimary)
                Text(isRunning ? "FOCUSING" : "READY")
                    .font(.caption.weight(.bold))
                    .tracking(1.0)
                    .foregroundStyle(AppTheme.textMuted)
            }
        }
        .frame(width: 210, height: 210)
    }

    private var formattedTime: String {
        let mins = remainingSeconds / 60
        let secs = remainingSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}
