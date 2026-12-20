import XCTest
@testable import ClinicInventory

final class ModelCodingTests: XCTestCase {
    func testClinicDecoding() throws {
        let json = """
        {
          "id": "71696f3a-cf40-4782-a04b-704db81281ae",
          "code": "tucheng-qilin",
          "name": "土城齊霖診所",
          "created_at": "2026-12-20T12:43:58.813572+00:00"
        }
        """.data(using: .utf8)!

        let clinic = try JSONDecoder().decode(Clinic.self, from: json)
        XCTAssertEqual(clinic.code, "tucheng-qilin")
        XCTAssertEqual(clinic.name, "土城齊霖診所")
        XCTAssertEqual(clinic.id.uuidString.lowercased(), "71696f3a-cf40-4782-a04b-704db81281ae")
    }

    func testItemDecodesDateOnlyExpiryAndEncodesInsert() throws {
        let json = """
        {
          "id": "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee",
          "clinic_id": "71696f3a-cf40-4782-a04b-704db81281ae",
          "barcode": "4712345678901",
          "name": "生理食鹽水",
          "category": "耗材",
          "unit": "瓶",
          "quantity": 12,
          "min_stock": 5,
          "location": "A-01",
          "lot_number": "LOT-9",
          "expiry_date": "2027-01-15",
          "supplier": "測試供應商",
          "photo_path": null,
          "photo_url": null,
          "notes": "冷藏",
          "created_at": "2026-12-20T12:43:58.813572+00:00",
          "updated_at": "2026-12-20T13:00:00+00:00"
        }
        """.data(using: .utf8)!

        let item = try JSONDecoder().decode(InventoryItem.self, from: json)
        XCTAssertEqual(item.name, "生理食鹽水")
        XCTAssertEqual(item.quantity, 12)
        XCTAssertEqual(DateCoding.formatDateOnly(item.expiryDate!), "2027-01-15")
        XCTAssertTrue(item.matches(search: "LOT-9"))
        XCTAssertTrue(item.matches(search: "A-01"))

        let insert = ItemInsert(
            id: item.id,
            clinicId: item.clinicId,
            barcode: item.barcode,
            name: item.name,
            category: item.category,
            unit: item.unit,
            quantity: 0,
            minStock: item.minStock,
            location: item.location,
            lotNumber: item.lotNumber,
            expiryDate: "2027-01-15",
            supplier: item.supplier,
            photoPath: nil,
            photoUrl: nil,
            notes: item.notes
        )
        let encoded = try JSONEncoder().encode(insert)
        let object = try JSONSerialization.jsonObject(with: encoded) as! [String: Any]
        XCTAssertEqual(object["expiry_date"] as? String, "2027-01-15")
        XCTAssertEqual(object["clinic_id"] as? String, "71696f3a-cf40-4782-a04b-704db81281ae")
        XCTAssertEqual(object["min_stock"] as? Int, 5)
    }

    func testTransactionAndRPCPayloadCoding() throws {
        let json = """
        {
          "id": "bbbbbbbb-bbbb-cccc-dddd-eeeeeeeeeeee",
          "clinic_id": "71696f3a-cf40-4782-a04b-704db81281ae",
          "item_id": "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee",
          "type": "out",
          "delta": -2,
          "quantity_after": 10,
          "lot_number": "LOT-9",
          "expiry_date": "2027-01-15",
          "photo_path": null,
          "photo_url": null,
          "operator_name": "王小明",
          "note": "門診領用",
          "created_at": "2026-12-20T14:01:02.123456+00:00"
        }
        """.data(using: .utf8)!

        let tx = try JSONDecoder().decode(InventoryTransaction.self, from: json)
        XCTAssertEqual(tx.type, .outbound)
        XCTAssertEqual(tx.delta, -2)
        XCTAssertEqual(tx.quantityAfter, 10)
        XCTAssertEqual(DateCoding.formatDateOnly(tx.expiryDate!), "2027-01-15")

        let payload = RecordTransactionPayload(
            clinicId: tx.clinicId,
            itemId: tx.itemId,
            type: .inbound,
            delta: 5,
            lotNumber: "LOT-9",
            expiryDate: "2027-01-15",
            photoPath: nil,
            photoUrl: nil,
            operatorName: "王小明",
            note: "補貨"
        )
        let encoded = try JSONEncoder().encode(payload)
        let object = try JSONSerialization.jsonObject(with: encoded) as! [String: Any]
        XCTAssertEqual(object["p_type"] as? String, "in")
        XCTAssertEqual(object["p_delta"] as? Int, 5)
        XCTAssertEqual(object["p_expiry_date"] as? String, "2027-01-15")
        XCTAssertEqual(object["p_operator_name"] as? String, "王小明")
        XCTAssertTrue(object["p_photo_path"] is NSNull)
    }
}
