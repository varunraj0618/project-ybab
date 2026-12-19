import Foundation

struct BabyAge: Equatable {
    var days: Int
    var weeks: Int
    var remainderDays: Int
    var months: Int
    var week: Int
    var correctedDays: Int?
    var usingCorrected: Bool
    var bornEarlyDays: Int
}

enum AgeMath {
    static func parseDate(_ iso: String) -> Date {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        var comps = DateComponents()
        comps.year = parts.indices.contains(0) ? parts[0] : 2026
        comps.month = parts.indices.contains(1) ? parts[1] : 1
        comps.day = parts.indices.contains(2) ? parts[2] : 1
        return Calendar.current.date(from: comps) ?? Date()
    }

    static func isoDate(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 2026, c.month ?? 1, c.day ?? 1)
    }

    static func startOfDay(_ date: Date) -> Date {
        Calendar.current.startOfDay(for: date)
    }

    static func daysBetween(_ a: Date, _ b: Date) -> Int {
        Calendar.current.dateComponents([.day], from: startOfDay(a), to: startOfDay(b)).day ?? 0
    }

    static func addDays(_ date: Date, _ n: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: n, to: date) ?? date
    }

    static func completedMonths(from: Date, to: Date) -> Int {
        let cal = Calendar.current
        let a = cal.dateComponents([.year, .month, .day], from: from)
        let b = cal.dateComponents([.year, .month, .day], from: to)
        var months = ((b.year ?? 0) - (a.year ?? 0)) * 12 + ((b.month ?? 0) - (a.month ?? 0))
        if (b.day ?? 0) < (a.day ?? 0) { months -= 1 }
        return max(0, months)
    }

    static func calculateAge(dateOfBirth: String, today: Date = Date(), dueDate: String? = nil, useCorrected: Bool = false) -> BabyAge {
        let dob = parseDate(dateOfBirth)
        let days = max(0, daysBetween(dob, today))
        let bornEarlyDays = dueDate.map { max(0, daysBetween(dob, parseDate($0))) } ?? 0
        let usingCorrected = useCorrected && bornEarlyDays > 0
        let correctedDays = usingCorrected ? max(0, days - bornEarlyDays) : nil
        let devDays = correctedDays ?? days
        return BabyAge(
            days: days,
            weeks: days / 7,
            remainderDays: days % 7,
            months: completedMonths(from: dob, to: startOfDay(today)),
            week: min(52, max(1, devDays / 7 + 1)),
            correctedDays: correctedDays,
            usingCorrected: usingCorrected,
            bornEarlyDays: bornEarlyDays
        )
    }

    static func weekDateRange(dateOfBirth: String, week: Int, offsetDays: Int = 0) -> (start: Date, end: Date) {
        let start = addDays(parseDate(dateOfBirth), (week - 1) * 7 + offsetDays)
        return (start, addDays(start, 6))
    }

    static func daysUntilWeek(dateOfBirth: String, week: Int, today: Date = Date(), offsetDays: Int = 0) -> Int {
        max(0, daysBetween(today, weekDateRange(dateOfBirth: dateOfBirth, week: week, offsetDays: offsetDays).start))
    }

    static func describeAge(_ age: BabyAge) -> String {
        let w = "\(age.weeks) week\(age.weeks == 1 ? "" : "s")"
        let d = age.remainderDays == 0 ? "" : " \(age.remainderDays) day\(age.remainderDays == 1 ? "" : "s")"
        return w + d
    }

    static func greeting(_ date: Date = Date()) -> String {
        let h = Calendar.current.component(.hour, from: date)
        if h < 5 { return "Still up" }
        if h < 12 { return "Good morning" }
        if h < 18 { return "Good afternoon" }
        return "Good evening"
    }

    static func relativeTime(_ date: Date, now: Date = Date()) -> String {
        let diff = now.timeIntervalSince(date)
        if diff < 60 { return "just now" }
        if diff < 3600 { return "\(Int(diff / 60))m ago" }
        if diff < 86400 { return "\(Int(diff / 3600))h ago" }
        if diff < 86400 * 7 { return "\(Int(diff / 86400))d ago" }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }
}
