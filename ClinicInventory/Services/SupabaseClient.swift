import Foundation

enum SupabaseClientError: LocalizedError {
    case invalidURL
    case httpStatus(Int, String)
    case decoding(String)
    case emptyResponse
    case uploadFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Supabase 網址無效"
        case .httpStatus(let code, let message):
            return "伺服器錯誤 (\(code))：\(message)"
        case .decoding(let message):
            return "資料解析失敗：\(message)"
        case .emptyResponse:
            return "伺服器沒有回傳資料"
        case .uploadFailed(let message):
            return "照片上傳失敗：\(message)"
        }
    }
}

final class SupabaseClient {
    private let session: URLSession
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(session: URLSession = .shared) {
        self.session = session
        encoder = JSONEncoder()
        decoder = JSONDecoder()
    }

    private var builder: SupabaseRequestBuilder {
        SupabaseRequestBuilder()
    }

    func fetchClinics() async throws -> [Clinic] {
        let request = builder.get(
            table: "clinics",
            queryItems: [
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(name: "order", value: "name.asc")
            ]
        )
        return try await send(request)
    }

    func fetchItems(clinicId: UUID) async throws -> [InventoryItem] {
        let request = builder.get(
            table: "items",
            queryItems: [
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(name: "clinic_id", value: "eq.\(clinicId.uuidString.lowercased())"),
                URLQueryItem(name: "order", value: "name.asc")
            ]
        )
        return try await send(request)
    }

    func fetchItem(id: UUID) async throws -> InventoryItem {
        let request = builder.get(
            table: "items",
            queryItems: [
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(name: "id", value: "eq.\(id.uuidString.lowercased())"),
                URLQueryItem(name: "limit", value: "1")
            ]
        )
        let items: [InventoryItem] = try await send(request)
        guard let item = items.first else { throw SupabaseClientError.emptyResponse }
        return item
    }

    func fetchTransactions(clinicId: UUID, itemId: UUID? = nil, limit: Int = 200) async throws -> [InventoryTransaction] {
        var query = [
            URLQueryItem(name: "select", value: "*"),
            URLQueryItem(name: "clinic_id", value: "eq.\(clinicId.uuidString.lowercased())"),
            URLQueryItem(name: "order", value: "created_at.desc"),
            URLQueryItem(name: "limit", value: "\(limit)")
        ]
        if let itemId {
            query.append(URLQueryItem(name: "item_id", value: "eq.\(itemId.uuidString.lowercased())"))
        }
        return try await send(builder.get(table: "transactions", queryItems: query))
    }

    func insertItem(_ payload: ItemInsert) async throws -> InventoryItem {
        let body = try encoder.encode(payload)
        let items: [InventoryItem] = try await send(builder.post(table: "items", body: body))
        guard let item = items.first else { throw SupabaseClientError.emptyResponse }
        return item
    }

    func updateItem(id: UUID, payload: ItemUpdate) async throws -> InventoryItem {
        let body = try encoder.encode(payload)
        let items: [InventoryItem] = try await send(
            builder.patch(
                table: "items",
                queryItems: [URLQueryItem(name: "id", value: "eq.\(id.uuidString.lowercased())")],
                body: body
            )
        )
        guard let item = items.first else { throw SupabaseClientError.emptyResponse }
        return item
    }

    func updateItemPhoto(id: UUID, path: String, url: String) async throws -> InventoryItem {
        let body = try encoder.encode(ItemPhotoUpdate(photoPath: path, photoUrl: url))
        let items: [InventoryItem] = try await send(
            builder.patch(
                table: "items",
                queryItems: [URLQueryItem(name: "id", value: "eq.\(id.uuidString.lowercased())")],
                body: body
            )
        )
        guard let item = items.first else { throw SupabaseClientError.emptyResponse }
        return item
    }

    func deleteItem(id: UUID) async throws {
        let itemFilter = [URLQueryItem(name: "item_id", value: "eq.\(id.uuidString.lowercased())")]
        _ = try await sendRaw(builder.delete(table: "transactions", queryItems: itemFilter))
        let idFilter = [URLQueryItem(name: "id", value: "eq.\(id.uuidString.lowercased())")]
        _ = try await sendRaw(builder.delete(table: "items", queryItems: idFilter))
    }

    func recordTransaction(_ payload: RecordTransactionPayload) async throws -> InventoryTransaction {
        let body = try encoder.encode(payload)
        let data = try await sendRaw(builder.rpc(function: "record_transaction", body: body))
        if let transaction = try? decoder.decode(InventoryTransaction.self, from: data) {
            return transaction
        }
        if let list = try? decoder.decode([InventoryTransaction].self, from: data), let first = list.first {
            return first
        }
        throw SupabaseClientError.decoding(String(data: data, encoding: .utf8) ?? "無法解析異動結果")
    }

    func uploadPhoto(clinicId: UUID, itemId: UUID, jpegData: Data) async throws -> (path: String, url: String) {
        let filename = "\(UUID().uuidString.lowercased()).jpg"
        let path = "\(clinicId.uuidString.lowercased())/\(itemId.uuidString.lowercased())/\(filename)"
        let request = builder.uploadPhoto(path: path, jpegData: jpegData)
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SupabaseClientError.uploadFailed("無效回應")
        }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw SupabaseClientError.uploadFailed(message)
        }
        return (path, builder.publicPhotoURL(path: path))
    }

    func testConnection() async throws -> Int {
        let clinics = try await fetchClinics()
        return clinics.count
    }

    private func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        let data = try await sendRaw(request)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw SupabaseClientError.decoding(error.localizedDescription)
        }
    }

    @discardableResult
    private func sendRaw(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SupabaseClientError.httpStatus(-1, "無效回應")
        }
        guard (200..<300).contains(http.statusCode) else {
            let message = parseErrorMessage(data) ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            throw SupabaseClientError.httpStatus(http.statusCode, message)
        }
        return data
    }

    private func parseErrorMessage(_ data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return String(data: data, encoding: .utf8)
        }
        if let message = object["message"] as? String { return message }
        if let error = object["error"] as? String { return error }
        if let hint = object["hint"] as? String { return hint }
        return String(data: data, encoding: .utf8)
    }
}
