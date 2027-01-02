import Foundation
import os

/// Start arguments for the pictures of a debug build ("-page solar -shift 650").
enum Launch {
    static func text(_ key: String) -> String? {
        #if DEBUG
        return UserDefaults.standard.string(forKey: key)
        #else
        return nil
        #endif
    }

    /// A line in the system log, for the runs in the simulator.
    static func note(_ text: @autoclosure () -> String) {
        #if DEBUG
        let line = text()
        log.notice("\(line, privacy: .public)")
        #endif
    }

    private static let log = Logger(subsystem: "de.energiebridge.energie", category: "app")

    /// how far a page is pushed up
    static let shift = text("shift").flatMap { Double($0) } ?? 0
}

/// Numbers as they are written in German.
enum Fmt {
    static let locale = Locale(identifier: "de_DE")
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.firstWeekday = 2
        return calendar
    }

    static func num(_ value: Double, _ digits: Int = 1) -> String {
        let text = value.formatted(.number.precision(.fractionLength(digits)).locale(locale))
        // no "-0,0"
        let zero = text.hasPrefix("-") && !text.contains(where: { "123456789".contains($0) })
        return (zero ? String(text.dropFirst()) : text).replacingOccurrences(of: "-", with: "−")
    }

    static func watts(_ value: Double) -> String {
        abs(value) < 995 ? num(value, 0) + " W" : num(value / 1000, abs(value) < 99_500 ? 1 : 0) + " kW"
    }

    /// two or three significant digits are enough to read at a glance
    static func short(_ value: Double) -> String { num(value, abs(value) < 10 ? 2 : abs(value) < 100 ? 1 : 0) }

    static func kwh(_ value: Double) -> String { num(value, abs(value) < 100 ? 1 : 0) + " kWh" }

    static func euro(_ value: Double) -> String { num(value, abs(value) < 100 ? 2 : 0) + " €" }

    static func percent(_ share: Double) -> String { num(share * 100, 0) + " %" }

    static func time(_ date: Date) -> String { text(date, "HH:mm") }

    static func text(_ date: Date, _ format: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    /// "2027-01-31", "2027-01" → a date (noon resp. the first of the month)
    static func day(_ key: String) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count >= 2 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts.count > 2 ? parts[2] : 1, hour: 12))
    }

    static func key(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func ago(_ date: Date) -> String {
        let minutes = Int(Date().timeIntervalSince(date) / 60)
        if minutes < 1 { return "gerade eben" }
        if minutes < 60 { return "vor \(minutes) min" }
        return minutes < 1440 ? "vor \(minutes / 60) h" : "am " + text(date, "d. MMMM")
    }
}
