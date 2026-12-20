import SwiftUI

@main
struct ClinicInventoryApp: App {
    @StateObject private var store = InventoryStore()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(store)
                .tint(ClinicTheme.accent)
        }
    }
}
