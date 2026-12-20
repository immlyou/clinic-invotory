import Foundation

enum TransactionType: String, Codable, CaseIterable, Identifiable {
    case inbound = "in"
    case outbound = "out"
    case adjust
    case audit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .inbound:
            return "入庫"
        case .outbound:
            return "領用出庫"
        case .adjust:
            return "調整"
        case .audit:
            return "盤點調整"
        }
    }

    var shortTitle: String {
        switch self {
        case .inbound:
            return "入庫"
        case .outbound:
            return "出庫"
        case .adjust:
            return "調整"
        case .audit:
            return "盤點"
        }
    }
}

struct InventoryTransaction: Codable, Identifiable, Hashable {
    var id: UUID
    var clinicId: UUID
    var itemId: UUID
    var type: TransactionType
    var delta: Int
    var quantityAfter: Int
    var lotNumber: String?
    @DateOnlyValue var expiryDate: Date?
    var photoPath: String?
    var photoUrl: String?
    var operatorName: String?
    var note: String?
    @TimestampValue var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case clinicId = "clinic_id"
        case itemId = "item_id"
        case type, delta
        case quantityAfter = "quantity_after"
        case lotNumber = "lot_number"
        case expiryDate = "expiry_date"
        case photoPath = "photo_path"
        case photoUrl = "photo_url"
        case operatorName = "operator_name"
        case note
        case createdAt = "created_at"
    }
}

struct RecordTransactionPayload: Encodable, Equatable {
    var clinicId: UUID
    var itemId: UUID
    var type: TransactionType
    var delta: Int
    var lotNumber: String?
    var expiryDate: String?
    var photoPath: String?
    var photoUrl: String?
    var operatorName: String?
    var note: String?

    enum CodingKeys: String, CodingKey {
        case clinicId = "p_clinic_id"
        case itemId = "p_item_id"
        case type = "p_type"
        case delta = "p_delta"
        case lotNumber = "p_lot_number"
        case expiryDate = "p_expiry_date"
        case photoPath = "p_photo_path"
        case photoUrl = "p_photo_url"
        case operatorName = "p_operator_name"
        case note = "p_note"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(clinicId.uuidString.lowercased(), forKey: .clinicId)
        try container.encode(itemId.uuidString.lowercased(), forKey: .itemId)
        try container.encode(type.rawValue, forKey: .type)
        try container.encode(delta, forKey: .delta)
        try encodeNullable(lotNumber, forKey: .lotNumber, into: &container)
        try encodeNullable(expiryDate, forKey: .expiryDate, into: &container)
        try encodeNullable(photoPath, forKey: .photoPath, into: &container)
        try encodeNullable(photoUrl, forKey: .photoUrl, into: &container)
        try encodeNullable(operatorName, forKey: .operatorName, into: &container)
        try encodeNullable(note, forKey: .note, into: &container)
    }

    private func encodeNullable(
        _ value: String?,
        forKey key: CodingKeys,
        into container: inout KeyedEncodingContainer<CodingKeys>
    ) throws {
        if let value, !value.isEmpty {
            try container.encode(value, forKey: key)
        } else {
            try container.encodeNil(forKey: key)
        }
    }
}
