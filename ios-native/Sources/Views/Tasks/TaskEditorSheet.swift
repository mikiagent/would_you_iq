import SwiftUI

struct TaskEditorSheet: View {
    @Environment(WouldYouIQStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let existingTask: PriorityTask?

    @State private var emoji: String = "⚡"
    @State private var title: String = ""
    @State private var detail: String = ""
    @State private var minutes: Int = 25
    @State private var deadline: Deadline = .none
    @State private var isEssential: Bool = false
    @State private var projectId: String = "personal"

    var body: some View {
        NavigationStack {
            Form {
                Section("Emoji") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 10) {
                        ForEach(SampleData.emojiPalette, id: \.self) { item in
                            Button {
                                emoji = item
                            } label: {
                                Text(item)
                                    .font(.title2)
                                    .frame(width: 44, height: 44)
                                    .background(emoji == item ? AppTheme.violet.opacity(0.3) : AppTheme.s2, in: RoundedRectangle(cornerRadius: 10))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(emoji == item ? AppTheme.violet : Color.clear, lineWidth: 1.5)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Task") {
                    TextField("Task title", text: $title)
                    TextField("Why it matters (optional)", text: $detail, axis: .vertical)
                        .lineLimit(2...4)
                    Stepper("Duration: \(minutes) min", value: $minutes, in: 5...240, step: 5)
                }

                Section("Priority & Schedule") {
                    Picker("Deadline", selection: $deadline) {
                        ForEach(Deadline.allCases) { item in
                            Text(item.label).tag(item)
                        }
                    }

                    Picker("Project", selection: $projectId) {
                        ForEach(store.snapshot.projects) { project in
                            Text(project.name).tag(project.id)
                        }
                    }

                    Toggle("Pin as Essential (#1)", isOn: $isEssential)
                }

                if let existingTask {
                    Section {
                        Button(role: .destructive) {
                            store.deleteTask(id: existingTask.id)
                            dismiss()
                        } label: {
                            Label("Delete Task", systemImage: "trash")
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.bg)
            .navigationTitle(existingTask == nil ? "New Task" : "Edit Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if let existingTask {
                emoji = existingTask.emoji
                title = existingTask.title
                detail = existingTask.detail
                minutes = existingTask.timeEstimateMinutes
                deadline = existingTask.deadline
                isEssential = existingTask.isEssential
                projectId = existingTask.projectId
            } else {
                projectId = store.snapshot.projects.first?.id ?? "personal"
            }
        }
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }

        var updated = existingTask ?? PriorityTask(title: trimmedTitle)
        updated.emoji = emoji
        updated.title = trimmedTitle
        updated.detail = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.timeEstimateMinutes = minutes
        updated.deadline = deadline
        updated.isEssential = isEssential
        updated.projectId = projectId

        store.upsertTask(updated)
        dismiss()
    }
}
