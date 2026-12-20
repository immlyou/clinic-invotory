import XCTest
@testable import ClinicInventory

final class InventoryStatusTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    private func date(_ string: String) -> Date {
        DateCoding.parseDateOnly(string)!
    }

    func testLowStockWhenQuantityEqualsOrBelowMinimum() {
        XCTAssertTrue(InventoryStatus.isLowStock(quantity: 5, minStock: 5))
        XCTAssertTrue(InventoryStatus.isLowStock(quantity: 0, minStock: 5))
        XCTAssertFalse(InventoryStatus.isLowStock(quantity: 6, minStock: 5))
    }

    func testExpiryStatusUsesThirtyDayWindow() {
        let now = date("2026-12-20")

        XCTAssertEqual(
            InventoryStatus.expiryStatus(expiryDate: nil, now: now, calendar: calendar),
            .none
        )
        XCTAssertEqual(
            InventoryStatus.expiryStatus(expiryDate: date("2026-12-19"), now: now, calendar: calendar),
            .expired
        )
        XCTAssertEqual(
            InventoryStatus.expiryStatus(expiryDate: date("2026-12-20"), now: now, calendar: calendar),
            .warning
        )
        XCTAssertEqual(
            InventoryStatus.expiryStatus(expiryDate: date("2027-01-19"), now: now, calendar: calendar),
            .warning
        )
        XCTAssertEqual(
            InventoryStatus.expiryStatus(expiryDate: date("2027-01-20"), now: now, calendar: calendar),
            .ok
        )
        XCTAssertTrue(InventoryStatus.isExpiryAlert(expiryDate: date("2026-12-01"), now: now))
        XCTAssertFalse(InventoryStatus.isExpiryAlert(expiryDate: date("2027-06-01"), now: now))
    }
}
