import SwiftUI

struct QuickTransactionSheet: View {
    @EnvironmentObject private var store: InventoryStore
    @Environment(\.dismiss) private var dismiss

    let item: InventoryItem
    var initialType: TransactionType = .inbound

    @State private var type: TransactionType
    @State private var delta: Int = 1
    @State private var countedQuantity: Int
    @State private var lotNumber: String
    @State private var expiryDate: Date
    @State private var hasExpiry: Bool
    @State private var operatorName: String
    @State private var note: String = ""
    @State private var photo: PhotoAttachment?
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(item: InventoryItem, initialType: TransactionType = .inbound) {
        self.item = item
        self.initialType = initialType
        _type = State(initialValue: initialType)
        _countedQuantity = State(initialValue: item.quantity)
        _lotNumber = State(initialValue: item.lotNumber ?? "")
        _expiryDate = State(initialValue: item.expiryDate ?? Date())
        _hasExpiry = State(initialValue: item.expiryDate != nil)
        _operatorName = State(initialValue: "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        RemoteThumb(urlString: item.photoUrl, category: item.category, size: 52)
                        VStack(alignment: .leading) {
                            Text(item.name).font(.headline)
                            Text("目前庫存 \(item.quantity) \(item.unit)")
                                .foregroundStyle(.secondary)
                        }
                    }
                    Picker("異動類型", selection: $type) {
                        Text("入庫").tag(TransactionType.inbound)
                        Text("領用出庫").tag(TransactionType.outbound)
                        Text("盤點調整").tag(TransactionType.audit)
                    }
                    .pickerStyle(.segmented)
                }

                if type == .audit {
                    Section("盤點數量") {
                        Stepper("實際數量：\(countedQuantity)", value: $countedQuantity, in: 0...99999)
                        Text("差異 \(signed(countedQuantity - item.quantity))")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section("數量") {
                        Stepper("異動數量：\(delta)", value: $delta, in: 1...99999)
                        HStack {
                            ForEach([1, 5, 10], id: \.self) { value in
                                Button("+\(value)") { applyQuick(value) }
                                    .buttonStyle(.bordered)
                            }
                        }
                        HStack {
                            ForEach([1, 5], id: \.self) { value in
                                Button("-\(value)") { applyQuick(-value) }
                                    .buttonStyle(.bordered)
                            }
                        }
                    }
                }

                Section("批號與效期") {
                    TextField("批號", text: $lotNumber)
                    Toggle("更新效期", isOn: $hasExpiry)
                    if hasExpiry {
                        DatePicker("效期", selection: $expiryDate, displayedComponents: .date)
                    }
                }

                Section("存證") {
                    TextField("操作人員", text: $operatorName)
                    TextField("備註", text: $note, axis: .vertical)
                    PhotoPickerButton(title: "出入庫照片", attachment: $photo, existingURL: nil)
                }

                if let errorMessage {
                    Section { Text(errorMessage).foregroundStyle(.red) }
                }
            }
            .navigationTitle("快速出入庫")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("確認") { Task { await submit() } }
                        .disabled(isSaving || computedDelta == 0 && type == .audit)
                }
            }
            .onAppear {
                if operatorName.isEmpty {
                    operatorName = store.defaultOperatorName
                }
            }
            .overlay {
                if isSaving {
                    ProgressView("寫入雲端…")
                        .padding()
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }

    private var computedDelta: Int {
        switch type {
        case .inbound:
            return abs(delta)
        case .outbound:
            return -abs(delta)
        case .adjust, .audit:
            return countedQuantity - item.quantity
        }
    }

    private func applyQuick(_ value: Int) {
        if value > 0 {
            type = .inbound
            delta = value
        } else {
            type = .outbound
            delta = abs(value)
        }
    }

    private func signed(_ value: Int) -> String {
        value > 0 ? "+\(value)" : "\(value)"
    }

    private func submit() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await store.recordStockChange(
                item: item,
                type: type,
                delta: computedDelta,
                lotNumber: lotNumber,
                expiryDate: hasExpiry ? expiryDate : nil,
                photo: photo,
                operatorName: operatorName,
                note: note
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
