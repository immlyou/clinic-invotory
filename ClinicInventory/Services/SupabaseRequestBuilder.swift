import Foundation

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case patch = "PATCH"
    case delete = "DELETE"
}

struct SupabaseRequestBuilder {
    var baseURL: String
    var apiKey: String
    var schema: String = AppConfig.schema

    init(baseURL: String = AppConfig.supabaseURL, apiKey: String = AppConfig.publishableKey) {
        self.baseURL = baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        self.apiKey = apiKey
    }

    func restURL(path: String, queryItems: [URLQueryItem] = []) -> URL {
        var components = URLComponents(string: "\(baseURL)/rest/v1/\(path)")!
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        return components.url!
    }

    func storageUploadURL(path: String) -> URL {
        URL(string: "\(baseURL)/storage/v1/object/\(AppConfig.photoBucket)/\(path)")!
    }

    func publicPhotoURL(path: String) -> String {
        "\(baseURL)/storage/v1/object/public/\(AppConfig.photoBucket)/\(path)"
    }

    func makeRequest(
        url: URL,
        method: HTTPMethod,
        body: Data? = nil,
        preferReturnRepresentation: Bool = false,
        contentType: String = "application/json",
        extraHeaders: [String: String] = [:]
    ) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.httpBody = body
        request.setValue(apiKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue(schema, forHTTPHeaderField: "Accept-Profile")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        switch method {
        case .get:
            break
        case .post, .patch, .delete:
            request.setValue(schema, forHTTPHeaderField: "Content-Profile")
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
            if preferReturnRepresentation {
                request.setValue("return=representation", forHTTPHeaderField: "Prefer")
            }
        }

        for (key, value) in extraHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }
        return request
    }

    func get(table: String, queryItems: [URLQueryItem]) -> URLRequest {
        makeRequest(url: restURL(path: table, queryItems: queryItems), method: .get)
    }

    func post(table: String, body: Data, preferReturnRepresentation: Bool = true) -> URLRequest {
        makeRequest(
            url: restURL(path: table),
            method: .post,
            body: body,
            preferReturnRepresentation: preferReturnRepresentation
        )
    }

    func patch(table: String, queryItems: [URLQueryItem], body: Data) -> URLRequest {
        makeRequest(
            url: restURL(path: table, queryItems: queryItems),
            method: .patch,
            body: body,
            preferReturnRepresentation: true
        )
    }

    func delete(table: String, queryItems: [URLQueryItem]) -> URLRequest {
        makeRequest(
            url: restURL(path: table, queryItems: queryItems),
            method: .delete,
            preferReturnRepresentation: true
        )
    }

    func rpc(function: String, body: Data) -> URLRequest {
        makeRequest(
            url: restURL(path: "rpc/\(function)"),
            method: .post,
            body: body,
            preferReturnRepresentation: true
        )
    }

    func uploadPhoto(path: String, jpegData: Data) -> URLRequest {
        var request = URLRequest(url: storageUploadURL(path: path))
        request.httpMethod = HTTPMethod.post.rawValue
        request.httpBody = jpegData
        request.setValue(apiKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        request.setValue("true", forHTTPHeaderField: "x-upsert")
        return request
    }
}
