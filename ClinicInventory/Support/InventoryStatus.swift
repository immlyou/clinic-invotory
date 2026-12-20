import Foundation

enum ExpiryStatus: Equatable {
    case none
    case ok
    case warning
    case expired

    var label: String {
        switch self {
        case .none:
            return "無效期"
        case .ok:
            return "效期正常"
        case .warning:
            return "即將到期"
        case .expired:
            return "已過期"
        }
    }
}

enum InventoryStatus {
    static let expiryWarningDays = 30

    static func isLowStock(quantity: Int, minStock: Int) -> Bool {
        quantity <= minStock
    }

    static func expiryStatus(
        expiryDate: Date?,
        now: Date = Date(),
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> ExpiryStatus {
        guard let expiryDate else { return .none }
        var calendar = calendar
        calendar.timeZone = .current
        let today = calendar.startOfDay(for: now)
        let expiry = calendar.startOfDay(for: expiryDate)
        if expiry < today {
            return .expired
        }
        let warningLimit = calendar.date(byAdding: .day, value: expiryWarningDays, to: today) ?? today
        if expiry <= warningLimit {
            return .warning
        }
        return .ok
    }

    static func isExpiryAlert(expiryDate: Date?, now: Date = Date()) -> Bool {
        switch expiryStatus(expiryDate: expiryDate, now: now) {
        case .expired, .warning:
            return true
        case .none, .ok:
            return false
        }
    }
}

enum ItemCategory: String, CaseIterable, Identifiable {
    case all = "全部"
    case medicine = "藥品"
    case vaccine = "疫苗"
    case consumable = "耗材"
    case medicalSupply = "衛材"
    case devicePart = "儀器配件"
    case other = "其他"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .all:
            return "square.grid.2x2"
        case .medicine:
            return "pills.fill"
        case .vaccine:
            return "syringe.fill"
        case .consumable:
            return "shippingbox.fill"
        case .medicalSupply:
            return "cross.case.fill"
        case .devicePart:
            return "wrench.and.screwdriver.fill"
        case .other:
            return "cube.fill"
        }
    }

    static func symbolName(for category: String) -> String {
        ItemCategory(rawValue: category)?.symbolName ?? "cube.fill"
    }
}

enum AlertFilter: String, CaseIterable, Identifiable {
    case all = "全部"
    case lowStock = "低庫存"
    case expiry = "效期警示"

    var id: String { rawValue }
}
