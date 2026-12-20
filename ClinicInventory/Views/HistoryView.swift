import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var store: InventoryStore

    var body: some View {
        NavigationStack {
            List {
                if store.transactions.isEmpty {
                    ContentUnavailableView(
                        "尚無異動紀錄",
                        systemImage: "clock",
                        description: Text("完成入庫、出庫或盤點後會顯示在這裡。")
                    )
                } else {
                    ForEach(store.transactions) { tx in
                        TransactionRowView(
                            transaction: tx,
                            itemName: store.item(id: tx.itemId)?.name
                        )
                    }
                }
            }
            .navigationTitle(store.selectedClinic.map { "異動紀錄 · \($0.name)" } ?? "異動紀錄")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await store.refreshClinicData() }
        }
    }
}
