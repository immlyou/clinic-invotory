import Foundation

struct Clinic: Codable, Identifiable, Hashable {
    var id: UUID
    var code: String
    var name: String
    @TimestampValue var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, code, name
        case createdAt = "created_at"
    }
}
