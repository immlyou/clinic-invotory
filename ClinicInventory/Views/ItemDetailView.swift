import SwiftUI

struct ItemDetailView: View {
    @EnvironmentObject private var store: InventoryStore
    @Environment(\.dismiss) private var dismiss

    let itemID: UUID
    @State private var showEdit = false
    @State private var showDelete = false
    @State private var transactionType: TransactionType?
    @State private var showPhoto = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if let item = store.item(id: itemID) {
                content(item)
            } else {
                ContentUnavailableView("找不到品項", systemImage: "exclamationmark.triangle")
            }
        }
        .navigationTitle("品項詳情")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func content(_ item: InventoryItem) -> some View {
        List {
            Section {
                photoBanner(item)
                LabeledContent("分類", value: item.category)
                LabeledContent("條碼", value: item.barcode?.isEmpty == false ? item.barcode! : "—")
                LabeledContent("數量", value: "\(item.quantity) \(item.unit)")
                LabeledContent("安全庫存", value: "\(item.minStock)")
                LabeledContent("位置", value: item.location ?? "—")
                LabeledContent("批號", value: item.lotNumber ?? "—")
                LabeledContent("效期", value: item.expiryDate.map { DateCoding.displayDateFormatter.string(from: $0) } ?? "—")
                LabeledContent("供應商", value: item.supplier ?? "—")
                if let notes = item.notes, !notes.isEmpty {
                    LabeledContent("備註", value: notes)
                }
            }

            Section("快速操作") {
                Button("入庫") { transactionType = .inbound }
                Button("出庫") { transactionType = .outbound }
                Button("編輯") { showEdit = true }
                Button("刪除", role: .destructive) { showDelete = true }
            }

            Section("異動紀錄") {
                let history = store.transactions(for: item.id)
                if history.isEmpty {
                    Text("尚無異動").foregroundStyle(.secondary)
                } else {
                    ForEach(history) { tx in
                        TransactionRowView(transaction: tx, itemName: item.name)
                    }
                }
            }

            if let errorMessage {
                Section { Text(errorMessage).foregroundStyle(.red) }
            }
        }
        .sheet(isPresented: $showEdit) {
            ItemEditorView(mode: .edit(item))
        }
        .sheet(item: $transactionType) { type in
            QuickTransactionSheet(item: item, initialType: type)
        }
        .fullScreenCover(isPresented: $showPhoto) {
            PhotoPreviewView(urlString: item.photoUrl)
        }
        .confirmationDialog("確定刪除此品項？相關異動也會一併刪除。", isPresented: $showDelete, titleVisibility: .visible) {
            Button("刪除", role: .destructive) {
                Task { await delete(item) }
            }
        }
    }

    @ViewBuilder
    private func photoBanner(_ item: InventoryItem) -> some View {
        Button {
            if item.photoUrl != nil { showPhoto = true }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(ClinicTheme.accentSoft)
                    .frame(height: 180)
                if let urlString = item.photoUrl, let url = URL(string: urlString) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            Image(systemName: ItemCategory.symbolName(for: item.category))
                                .font(.largeTitle)
                                .foregroundStyle(ClinicTheme.accent)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: ItemCategory.symbolName(for: item.category))
                            .font(.largeTitle)
                        Text(item.name).font(.headline)
                    }
                    .foregroundStyle(ClinicTheme.accent)
                }
            }
        }
        .buttonStyle(.plain)
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
    }

    private func delete(_ item: InventoryItem) async {
        do {
            try await store.deleteItem(item)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct TransactionRowView: View {
    var transaction: InventoryTransaction
    var itemName: String?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RemoteThumb(urlString: transaction.photoUrl, category: "耗材", size: 44)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(itemName ?? transaction.type.title)
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(deltaText)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(transaction.delta >= 0 ? Color.green : Color.red)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background((transaction.delta >= 0 ? Color.green : Color.red).opacity(0.12))
                        .clipShape(Capsule())
                }
                Text("\(transaction.type.title) · 結餘 \(transaction.quantityAfter)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack {
                    if let operatorName = transaction.operatorName, !operatorName.isEmpty {
                        Text(operatorName)
                    }
                    Text(DateCoding.displayDateTimeFormatter.string(from: transaction.createdAt))
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                if let note = transaction.note, !note.isEmpty {
                    Text(note).font(.caption)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var deltaText: String {
        transaction.delta > 0 ? "+\(transaction.delta)" : "\(transaction.delta)"
    }
}
