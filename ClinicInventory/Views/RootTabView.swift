import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var store: InventoryStore

    var body: some View {
        TabView {
            InventoryListView()
                .tabItem { Label("庫存", systemImage: "shippingbox.fill") }

            ScanView()
                .tabItem { Label("掃描", systemImage: "barcode.viewfinder") }

            HistoryView()
                .tabItem { Label("異動", systemImage: "clock.arrow.circlepath") }

            SettingsView()
                .tabItem { Label("設定", systemImage: "gearshape.fill") }
        }
        .task {
            await store.bootstrap()
        }
    }
}
