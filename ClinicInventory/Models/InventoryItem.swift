import Foundation

struct InventoryItem: Codable, Identifiable, Hashable {
    var id: UUID
    var clinicId: UUID
    var barcode: String?
    var name: String
    var category: String
    var unit: String
    var quantity: Int
    var minStock: Int
    var location: String?
    var lotNumber: String?
    @DateOnlyValue var expiryDate: Date?
    var supplier: String?
    var photoPath: String?
    var photoUrl: String?
    var notes: String?
    @TimestampValue var createdAt: Date
    @TimestampValue var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case clinicId = "clinic_id"
        case barcode, name, category, unit, quantity
        case minStock = "min_stock"
        case location
        case lotNumber = "lot_number"
        case expiryDate = "expiry_date"
        case supplier
        case photoPath = "photo_path"
        case photoUrl = "photo_url"
        case notes
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    var isLowStock: Bool {
        InventoryStatus.isLowStock(quantity: quantity, minStock: minStock)
    }

    var expiryStatus: ExpiryStatus {
        InventoryStatus.expiryStatus(expiryDate: expiryDate)
    }

    var hasExpiryAlert: Bool {
        InventoryStatus.isExpiryAlert(expiryDate: expiryDate)
    }

    func matches(search: String) -> Bool {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        let haystacks = [name, barcode, lotNumber, location, supplier, category, notes]
        return haystacks.contains { ($0 ?? "").localizedCaseInsensitiveContains(query) }
    }
}

struct ItemInsert: Encodable {
    var id: UUID
    var clinicId: UUID
    var barcode: String?
    var name: String
    var category: String
    var unit: String
    var quantity: Int
    var minStock: Int
    var location: String?
    var lotNumber: String?
    var expiryDate: String?
    var supplier: String?
    var photoPath: String?
    var photoUrl: String?
    var notes: String?

    enum CodingKeys: String, CodingKey {
        case id
        case clinicId = "clinic_id"
        case barcode, name, category, unit, quantity
        case minStock = "min_stock"
        case location
        case lotNumber = "lot_number"
        case expiryDate = "expiry_date"
        case supplier
        case photoPath = "photo_path"
        case photoUrl = "photo_url"
        case notes
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id.uuidString.lowercased(), forKey: .id)
        try container.encode(clinicId.uuidString.lowercased(), forKey: .clinicId)
        try container.encodeIfPresent(barcode, forKey: .barcode)
        try container.encode(name, forKey: .name)
        try container.encode(category, forKey: .category)
        try container.encode(unit, forKey: .unit)
        try container.encode(quantity, forKey: .quantity)
        try container.encode(minStock, forKey: .minStock)
        try container.encodeIfPresent(location, forKey: .location)
        try container.encodeIfPresent(lotNumber, forKey: .lotNumber)
        try container.encodeIfPresent(expiryDate, forKey: .expiryDate)
        try container.encodeIfPresent(supplier, forKey: .supplier)
        try container.encodeIfPresent(photoPath, forKey: .photoPath)
        try container.encodeIfPresent(photoUrl, forKey: .photoUrl)
        try container.encodeIfPresent(notes, forKey: .notes)
    }
}

struct ItemUpdate: Encodable {
    var barcode: String?
    var name: String
    var category: String
    var unit: String
    var minStock: Int
    var location: String?
    var lotNumber: String?
    var expiryDate: String?
    var supplier: String?
    var photoPath: String?
    var photoUrl: String?
    var notes: String?

    enum CodingKeys: String, CodingKey {
        case barcode, name, category, unit
        case minStock = "min_stock"
        case location
        case lotNumber = "lot_number"
        case expiryDate = "expiry_date"
        case supplier
        case photoPath = "photo_path"
        case photoUrl = "photo_url"
        case notes
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(barcode, forKey: .barcode)
        try container.encode(name, forKey: .name)
        try container.encode(category, forKey: .category)
        try container.encode(unit, forKey: .unit)
        try container.encode(minStock, forKey: .minStock)
        try encodeNullable(location, forKey: .location, into: &container)
        try encodeNullable(lotNumber, forKey: .lotNumber, into: &container)
        try encodeNullable(expiryDate, forKey: .expiryDate, into: &container)
        try encodeNullable(supplier, forKey: .supplier, into: &container)
        try encodeNullable(photoPath, forKey: .photoPath, into: &container)
        try encodeNullable(photoUrl, forKey: .photoUrl, into: &container)
        try encodeNullable(notes, forKey: .notes, into: &container)
    }

    private func encodeNullable(
        _ value: String?,
        forKey key: CodingKeys,
        into container: inout KeyedEncodingContainer<CodingKeys>
    ) throws {
        if let value {
            try container.encode(value, forKey: key)
        } else {
            try container.encodeNil(forKey: key)
        }
    }
}

struct ItemPhotoUpdate: Encodable {
    var photoPath: String
    var photoUrl: String

    enum CodingKeys: String, CodingKey {
        case photoPath = "photo_path"
        case photoUrl = "photo_url"
    }
}
