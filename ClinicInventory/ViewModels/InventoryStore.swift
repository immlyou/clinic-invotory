import Foundation
import SwiftUI

@MainActor
final class InventoryStore: ObservableObject {
    @Published var clinics: [Clinic] = []
    @Published var items: [InventoryItem] = []
    @Published var transactions: [InventoryTransaction] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var lastSyncAt: Date?

    @AppStorage(AppConfig.selectedClinicIDKey) var selectedClinicID: String = ""
    @AppStorage(AppConfig.operatorNameKey) var defaultOperatorName: String = ""

    private let client = SupabaseClient()

    var selectedClinic: Clinic? {
        clinics.first { $0.id.uuidString.lowercased() == selectedClinicID.lowercased() } ?? clinics.first
    }

    var selectedClinicUUID: UUID? { selectedClinic?.id }

    func item(id: UUID) -> InventoryItem? {
        items.first { $0.id == id }
    }

    func item(barcode: String) -> InventoryItem? {
        let needle = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return nil }
        return items.first { ($0.barcode ?? "") == needle }
    }

    func transactions(for itemId: UUID) -> [InventoryTransaction] {
        transactions.filter { $0.itemId == itemId }
    }

    func bootstrap() async {
        await refreshAll()
    }

    func refreshAll() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            clinics = try await client.fetchClinics()
            if selectedClinicID.isEmpty, let first = clinics.first {
                selectedClinicID = first.id.uuidString.lowercased()
            } else if selectedClinic == nil, let first = clinics.first {
                selectedClinicID = first.id.uuidString.lowercased()
            }
            try await reloadClinicData()
            lastSyncAt = Date()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func selectClinic(_ clinic: Clinic) async {
        selectedClinicID = clinic.id.uuidString.lowercased()
        await refreshClinicData()
    }

    func refreshClinicData() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            try await reloadClinicData()
            lastSyncAt = Date()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func saveItem(draft: ItemDraft, photo: PhotoAttachment?, isNew: Bool) async throws -> InventoryItem {
        guard let clinicId = selectedClinicUUID else {
            throw SupabaseClientError.invalidURL
        }
        let expiry = draft.hasExpiry ? draft.expiryDate.map(DateCoding.formatDateOnly) : nil

        var item: InventoryItem
        if isNew {
            let insert = ItemInsert(
                id: draft.id,
                clinicId: clinicId,
                barcode: draft.normalizedBarcode,
                name: draft.trimmedName,
                category: draft.category,
                unit: draft.unit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "個" : draft.unit,
                quantity: 0,
                minStock: max(0, draft.minStock),
                location: draft.nilIfEmpty(draft.location),
                lotNumber: draft.nilIfEmpty(draft.lotNumber),
                expiryDate: expiry,
                supplier: draft.nilIfEmpty(draft.supplier),
                photoPath: nil,
                photoUrl: nil,
                notes: draft.nilIfEmpty(draft.notes)
            )
            item = try await client.insertItem(insert)
            if draft.quantity > 0 {
                _ = try await client.recordTransaction(
                    RecordTransactionPayload(
                        clinicId: clinicId,
                        itemId: item.id,
                        type: .inbound,
                        delta: draft.quantity,
                        lotNumber: draft.nilIfEmpty(draft.lotNumber),
                        expiryDate: expiry,
                        photoPath: nil,
                        photoUrl: nil,
                        operatorName: defaultOperatorName.nilIfEmpty,
                        note: "建立品項初始入庫"
                    )
                )
                item = try await client.fetchItem(id: item.id)
            }
        } else {
            let update = ItemUpdate(
                barcode: draft.normalizedBarcode,
                name: draft.trimmedName,
                category: draft.category,
                unit: draft.unit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "個" : draft.unit,
                minStock: max(0, draft.minStock),
                location: draft.nilIfEmpty(draft.location),
                lotNumber: draft.nilIfEmpty(draft.lotNumber),
                expiryDate: expiry,
                supplier: draft.nilIfEmpty(draft.supplier),
                photoPath: draft.existingPhotoPath,
                photoUrl: draft.existingPhotoURL,
                notes: draft.nilIfEmpty(draft.notes)
            )
            item = try await client.updateItem(id: draft.id, payload: update)
        }

        if let photo {
            let uploaded = try await client.uploadPhoto(clinicId: clinicId, itemId: item.id, jpegData: photo.jpegData)
            item = try await client.updateItemPhoto(id: item.id, path: uploaded.path, url: uploaded.url)
        }

        try await reloadClinicData()
        return item
    }

    func recordStockChange(
        item: InventoryItem,
        type: TransactionType,
        delta: Int,
        lotNumber: String?,
        expiryDate: Date?,
        photo: PhotoAttachment?,
        operatorName: String?,
        note: String?
    ) async throws {
        guard let clinicId = selectedClinicUUID else {
            throw SupabaseClientError.invalidURL
        }
        var photoPath: String?
        var photoUrl: String?
        if let photo {
            let uploaded = try await client.uploadPhoto(clinicId: clinicId, itemId: item.id, jpegData: photo.jpegData)
            photoPath = uploaded.path
            photoUrl = uploaded.url
        }
        _ = try await client.recordTransaction(
            RecordTransactionPayload(
                clinicId: clinicId,
                itemId: item.id,
                type: type,
                delta: delta,
                lotNumber: lotNumber?.nilIfEmpty,
                expiryDate: expiryDate.map(DateCoding.formatDateOnly),
                photoPath: photoPath,
                photoUrl: photoUrl,
                operatorName: operatorName?.nilIfEmpty ?? defaultOperatorName.nilIfEmpty,
                note: note?.nilIfEmpty
            )
        )
        try await reloadClinicData()
    }

    func deleteItem(_ item: InventoryItem) async throws {
        try await client.deleteItem(id: item.id)
        try await reloadClinicData()
    }

    func testConnection() async throws -> Int {
        try await client.testConnection()
    }

    private func reloadClinicData() async throws {
        guard let clinicId = selectedClinicUUID else {
            items = []
            transactions = []
            return
        }
        async let fetchedItems = client.fetchItems(clinicId: clinicId)
        async let fetchedTransactions = client.fetchTransactions(clinicId: clinicId)
        items = try await fetchedItems
        transactions = try await fetchedTransactions
    }
}

private extension String {
    var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
