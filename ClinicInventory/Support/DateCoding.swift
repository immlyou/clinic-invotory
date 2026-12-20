import Foundation

enum DateCoding {
    static let posix = Locale(identifier: "en_US_POSIX")
    static let utc = TimeZone(secondsFromGMT: 0)!

    static let dateOnlyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = posix
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "zh_Hant_TW")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy/MM/dd"
        return formatter
    }()

    static let displayDateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "zh_Hant_TW")
        formatter.dateFormat = "yyyy/MM/dd HH:mm"
        return formatter
    }()

    static func parseDateOnly(_ raw: String) -> Date? {
        dateOnlyFormatter.date(from: String(raw.prefix(10)))
    }

    static func formatDateOnly(_ date: Date) -> String {
        dateOnlyFormatter.string(from: date)
    }

    static func parseTimestamp(_ raw: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: raw) {
            return date
        }

        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        if let date = plain.date(from: raw) {
            return date
        }

        // Postgres may emit 6-digit microseconds, which ISO8601DateFormatter can reject.
        if let dot = raw.firstIndex(of: "."),
           let tzStart = raw[dot...].firstIndex(where: { $0 == "+" || $0 == "-" || $0 == "Z" }) {
            let head = raw[..<dot]
            let fraction = raw[raw.index(after: dot)..<tzStart]
            let millis = String(fraction.prefix(3)).padding(toLength: 3, withPad: "0", startingAt: 0)
            let rebuilt = "\(head).\(millis)\(raw[tzStart...])"
            if let date = fractional.date(from: rebuilt) {
                return date
            }
        }
        return nil
    }

    static func formatTimestamp(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }

    static func startOfDay(_ date: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> Date {
        var calendar = calendar
        calendar.timeZone = .current
        return calendar.startOfDay(for: date)
    }
}

@propertyWrapper
struct DateOnlyValue: Codable, Hashable {
    var wrappedValue: Date?

    init(wrappedValue: Date?) {
        self.wrappedValue = wrappedValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            wrappedValue = nil
            return
        }
        let raw = try container.decode(String.self)
        wrappedValue = DateCoding.parseDateOnly(raw)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if let wrappedValue {
            try container.encode(DateCoding.formatDateOnly(wrappedValue))
        } else {
            try container.encodeNil()
        }
    }
}

@propertyWrapper
struct TimestampValue: Codable, Hashable {
    var wrappedValue: Date

    init(wrappedValue: Date) {
        self.wrappedValue = wrappedValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let date = DateCoding.parseTimestamp(raw) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "無法解析時間：\(raw)")
        }
        wrappedValue = date
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(DateCoding.formatTimestamp(wrappedValue))
    }
}
