import XCTest
@testable import ClinicInventory

final class SupabaseRequestBuilderTests: XCTestCase {
    private let builder = SupabaseRequestBuilder(
        baseURL: "https://example.supabase.co",
        apiKey: "sb_publishable_test_key"
    )

    func testGetRequestUsesInventoryAcceptProfileAndAPIKey() {
        let request = builder.get(
            table: "clinics",
            queryItems: [URLQueryItem(name: "select", value: "*")]
        )

        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertEqual(request.value(forHTTPHeaderField: "apikey"), "sb_publishable_test_key")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Accept-Profile"), "inventory")
        XCTAssertNil(request.value(forHTTPHeaderField: "Content-Profile"))
        XCTAssertEqual(request.url?.absoluteString, "https://example.supabase.co/rest/v1/clinics?select=*")
    }

    func testPostPatchDeleteAndRPCIncludeWriteProfiles() {
        let body = Data("{}".utf8)
        let post = builder.post(table: "items", body: body)
        let patch = builder.patch(
            table: "items",
            queryItems: [URLQueryItem(name: "id", value: "eq.1")],
            body: body
        )
        let delete = builder.delete(
            table: "items",
            queryItems: [URLQueryItem(name: "id", value: "eq.1")]
        )
        let rpc = builder.rpc(function: "record_transaction", body: body)

        for request in [post, patch, delete, rpc] {
            XCTAssertEqual(request.value(forHTTPHeaderField: "apikey"), "sb_publishable_test_key")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Accept-Profile"), "inventory")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Profile"), "inventory")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Prefer"), "return=representation")
        }

        XCTAssertEqual(post.httpMethod, "POST")
        XCTAssertEqual(patch.httpMethod, "PATCH")
        XCTAssertEqual(delete.httpMethod, "DELETE")
        XCTAssertEqual(rpc.url?.path, "/rest/v1/rpc/record_transaction")
    }

    func testStorageUploadHeaders() {
        let request = builder.uploadPhoto(path: "clinic/item/photo.jpg", jpegData: Data([0xFF, 0xD8]))
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "apikey"), "sb_publishable_test_key")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "image/jpeg")
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-upsert"), "true")
        XCTAssertEqual(
            request.url?.absoluteString,
            "https://example.supabase.co/storage/v1/object/inventory-photos/clinic/item/photo.jpg"
        )
        XCTAssertEqual(
            builder.publicPhotoURL(path: "clinic/item/photo.jpg"),
            "https://example.supabase.co/storage/v1/object/public/inventory-photos/clinic/item/photo.jpg"
        )
    }
}
