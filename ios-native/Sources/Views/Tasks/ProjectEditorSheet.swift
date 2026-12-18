import SwiftUI

struct ProjectEditorSheet: View {
    @Environment(WouldYouIQStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var code: String = ""
    @State private var selectedColor: String = "#8B7BFF"

    private let colorChoices = ["#F59E0B", "#8B7BFF", "#34D399", "#22D3EE", "#F87171"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Project Details") {
                    TextField("Project name (e.g. Health)", text: $name)
                    TextField("Short tag (e.g. HEALTH)", text: $code)
                        .textInputAutocapitalization(.characters)
                }

                Section("Accent Color") {
                    HStack(spacing: 14) {
                        ForEach(colorChoices, id: \.self) { hex in
                            Button {
                                selectedColor = hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 32, height: 32)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white, lineWidth: selectedColor == hex ? 2.5 : 0)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.bg)
            .navigationTitle("New Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let cleanedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        let cleanedCode = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                        let project = TaskProject(
                            code: cleanedCode.isEmpty ? String(cleanedName.prefix(6)).uppercased() : cleanedCode,
                            name: cleanedName,
                            colorHex: selectedColor
                        )
                        store.upsertProject(project)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
