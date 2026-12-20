import Foundation
import UIKit

struct ItemDraft: Equatable {
    var id: UUID
    var barcode: String
    var name: String
    var category: String
    var unit: String
    var quantity: Int
    var minStock: Int
    var location: String
    var lotNumber: String
    var expiryDate: Date?
    var hasExpiry: Bool
    var supplier: String
    var notes: String
    var existingPhotoURL: String?
    var existingPhotoPath: String?

    static func empty(barcode: String = "") -> ItemDraft {
        ItemDraft(
            id: UUID(),
            barcode: barcode,
            name: "",
            category: ItemCategory.consumable.rawValue,
            unit: "個",
            quantity: 0,
            minStock: 5,
            location: "",
            lotNumber: "",
            expiryDate: nil,
            hasExpiry: false,
            supplier: "",
            notes: "",
            existingPhotoURL: nil,
            existingPhotoPath: nil
        )
    }

    static func from(_ item: InventoryItem) -> ItemDraft {
        ItemDraft(
            id: item.id,
            barcode: item.barcode ?? "",
            name: item.name,
            category: item.category,
            unit: item.unit,
            quantity: item.quantity,
            minStock: item.minStock,
            location: item.location ?? "",
            lotNumber: item.lotNumber ?? "",
            expiryDate: item.expiryDate,
            hasExpiry: item.expiryDate != nil,
            supplier: item.supplier ?? "",
            notes: item.notes ?? "",
            existingPhotoURL: item.photoUrl,
            existingPhotoPath: item.photoPath
        )
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var normalizedBarcode: String? {
        let value = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    func nilIfEmpty(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

struct PhotoAttachment: Equatable {
    var image: UIImage
    var jpegData: Data
}
