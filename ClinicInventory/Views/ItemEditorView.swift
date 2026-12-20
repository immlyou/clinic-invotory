import SwiftUI

enum ItemEditorMode {
    case create(barcode: String)
    case edit(InventoryItem)
}

struct ItemEditorView: View {
    @EnvironmentObject private var store: InventoryStore
    @Environment(\.dismiss) private var dismiss

    let mode: ItemEditorMode
    @State private var draft: ItemDraft
    @State private var photo: PhotoAttachment?
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(mode: ItemEditorMode) {
        self.mode = mode
        switch mode {
        case .create(let barcode):
            _draft = State(initialValue: .empty(barcode: barcode))
        case .edit(let item):
            _draft = State(initialValue: .from(item))
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("基本資料") {
                    TextField("品名", text: $draft.name)
                    TextField("條碼", text: $draft.barcode)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Picker("分類", selection: $draft.category) {
                        ForEach(ItemCategory.allCases.filter { $0 != .all }) { category in
                            Text(category.rawValue).tag(category.rawValue)
                        }
                    }
                    TextField("單位", text: $draft.unit)
                    if isCreate {
                        Stepper("初始數量：\(draft.quantity)", value: $draft.quantity, in: 0...99999)
                    }
                    Stepper("安全庫存：\(draft.minStock)", value: $draft.minStock, in: 0...99999)
                }

                Section("儲位與批次") {
                    TextField("位置", text: $draft.location)
                    TextField("批號", text: $draft.lotNumber)
                    Toggle("有效期", isOn: $draft.hasExpiry)
                    if draft.hasExpiry {
                        DatePicker(
                            "效期",
                            selection: Binding(
                                get: { draft.expiryDate ?? Date() },
                                set: { draft.expiryDate = $0 }
                            ),
                            displayedComponents: .date
                        )
                    }
                    TextField("供應商", text: $draft.supplier)
                    TextField("備註", text: $draft.notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("照片") {
                    PhotoPickerButton(
                        title: "品項照片",
                        attachment: $photo,
                        existingURL: draft.existingPhotoURL
                    )
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(isCreate ? "新增品項" : "編輯品項")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        Task { await save() }
                    }
                    .disabled(draft.trimmedName.isEmpty || isSaving)
                }
            }
            .overlay {
                if isSaving {
                    ProgressView("儲存中…")
                        .padding()
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }

    private var isCreate: Bool {
        if case .create = mode { return true }
        return false
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            _ = try await store.saveItem(draft: draft, photo: photo, isNew: isCreate)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
