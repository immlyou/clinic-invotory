import SwiftUI

struct InventoryListView: View {
    @EnvironmentObject private var store: InventoryStore
    @State private var searchText = ""
    @State private var category: ItemCategory = .all
    @State private var alertFilter: AlertFilter = .all
    @State private var showAdd = false
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                clinicSelector
                summaryCards
                filterBar
                itemList
            }
            .background(ClinicTheme.groupedBackground)
            .navigationTitle("庫存總覽")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityIdentifier("addItemButton")
                    .disabled(store.selectedClinic == nil)
                }
            }
            .searchable(text: $searchText, prompt: "搜尋名稱、條碼、批號、位置、供應商")
            .refreshable { await store.refreshAll() }
            .sheet(isPresented: $showAdd) {
                ItemEditorView(mode: .create(barcode: ""))
            }
            .navigationDestination(for: UUID.self) { id in
                ItemDetailView(itemID: id)
            }
            .overlay {
                if store.isLoading && store.items.isEmpty && store.clinics.isEmpty {
                    ProgressView("同步雲端資料…")
                }
            }
        }
    }

    private var clinicSelector: some View {
        Menu {
            ForEach(store.clinics) { clinic in
                Button {
                    Task { await store.selectClinic(clinic) }
                } label: {
                    if clinic.id == store.selectedClinic?.id {
                        Label(clinic.name, systemImage: "checkmark")
                    } else {
                        Text(clinic.name)
                    }
                }
            }
        } label: {
            HStack {
                Image(systemName: "cross.case.fill")
                Text(store.selectedClinic?.name ?? "選擇分院")
                    .font(.headline)
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(ClinicTheme.cardBackground)
        }
        .accessibilityIdentifier("clinicSelector")
    }

    private var summaryCards: some View {
        HStack(spacing: 10) {
            SummaryCard(title: "總品項數", value: "\(store.items.count)", tint: ClinicTheme.accent)
            SummaryCard(title: "低庫存警示", value: "\(lowStockCount)", tint: .orange)
            SummaryCard(title: "效期警示", value: "\(expiryCount)", tint: .red)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var filterBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ItemCategory.allCases) { item in
                        FilterChip(title: item.rawValue, selected: category == item) {
                            category = item
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            Picker("警示篩選", selection: $alertFilter) {
                ForEach(AlertFilter.allCases) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
    }

    private var itemList: some View {
        List {
            if let error = store.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.footnote)
            }
            if filteredItems.isEmpty {
                ContentUnavailableView(
                    store.items.isEmpty ? "尚無庫存品項" : "沒有符合的品項",
                    systemImage: "shippingbox",
                    description: Text(store.items.isEmpty ? "點右上角 + 新增，或到掃描頁讀取條碼。" : "請調整搜尋或篩選條件。")
                )
                .listRowBackground(Color.clear)
            } else {
                ForEach(filteredItems) { item in
                    Button {
                        path.append(item.id)
                    } label: {
                        ItemRowView(item: item)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .listStyle(.plain)
    }

    private var filteredItems: [InventoryItem] {
        store.items.filter { item in
            let categoryOK = category == .all || item.category == category.rawValue
            let searchOK = item.matches(search: searchText)
            let alertOK: Bool
            switch alertFilter {
            case .all:
                alertOK = true
            case .lowStock:
                alertOK = item.isLowStock
            case .expiry:
                alertOK = item.hasExpiryAlert
            }
            return categoryOK && searchOK && alertOK
        }
    }

    private var lowStockCount: Int {
        store.items.filter(\.isLowStock).count
    }

    private var expiryCount: Int {
        store.items.filter(\.hasExpiryAlert).count
    }
}

struct SummaryCard: View {
    var title: String
    var value: String
    var tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(ClinicTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct FilterChip: View {
    var title: String
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(selected ? ClinicTheme.accent : ClinicTheme.cardBackground)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct ItemRowView: View {
    var item: InventoryItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RemoteThumb(urlString: item.photoUrl, category: item.category)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(item.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer()
                    Text("\(item.quantity) \(item.unit)")
                        .font(.headline)
                        .foregroundStyle(item.isLowStock ? Color.orange : Color.primary)
                }
                if let barcode = item.barcode, !barcode.isEmpty {
                    Text(barcode)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 8) {
                    if let location = item.location, !location.isEmpty {
                        Label(location, systemImage: "mappin.and.ellipse")
                    }
                    if item.isLowStock {
                        Text("低庫存")
                            .foregroundStyle(.orange)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                expiryBadge
            }
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var expiryBadge: some View {
        if let expiry = item.expiryDate {
            let status = item.expiryStatus
            let color: Color = {
                switch status {
                case .expired: return .red
                case .warning: return .orange
                case .ok, .none: return .secondary
                }
            }()
            Text("批號 \(item.lotNumber ?? "—") · 效期 \(DateCoding.displayDateFormatter.string(from: expiry))")
                .font(.caption.weight(.semibold))
                .foregroundStyle(color)
        } else if let lot = item.lotNumber, !lot.isEmpty {
            Text("批號 \(lot)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
