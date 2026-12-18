import SwiftUI

struct ExpenseEditorSheet: View {
    @Environment(WouldYouIQStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let existingItem: BudgetItem?

    @State private var emoji: String = "💳"
    @State private var name: String = ""
    @State private var amountText: String = ""
    @State private var category: BudgetCategory = .flexible
    @State private var isEssential: Bool = false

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

                Section("Expense") {
                    TextField("Name (e.g. Gym)", text: $name)
                    TextField("Monthly amount ($)", text: $amountText)
                        .keyboardType(.decimalPad)
                    Picker("Type", selection: $category) {
                        ForEach(BudgetCategory.allCases) { item in
                            Text(item.label).tag(item)
                        }
                    }
                    Toggle("Mark Essential (excluded from ranking)", isOn: $isEssential)
                }

                if let existingItem {
                    Section {
                        Button(role: .destructive) {
                            store.deleteBudgetItem(id: existingItem.id)
                            dismiss()
                        } label: {
                            Label("Delete Expense", systemImage: "trash")
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.bg)
            .navigationTitle(existingItem == nil ? "New Expense" : "Edit Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (Double(amountText) ?? -1) < 0)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if let existingItem {
                emoji = existingItem.emoji
                name = existingItem.name
                amountText = "\(Int(existingItem.monthlyAmount.rounded()))"
                category = existingItem.category
                isEssential = existingItem.isEssential
            }
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let amount = Double(amountText), amount >= 0 else { return }

        var updated = existingItem ?? BudgetItem(name: trimmed, monthlyAmount: amount)
        updated.emoji = emoji
        updated.name = trimmed
        updated.monthlyAmount = amount
        updated.category = category
        updated.isEssential = isEssential
        store.upsertBudgetItem(updated)
        dismiss()
    }
}
