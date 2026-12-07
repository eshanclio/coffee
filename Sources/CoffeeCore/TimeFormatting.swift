import Foundation

public func formatRemaining(_ interval: TimeInterval) -> String {
    let total = max(0, Int(interval.rounded(.up)))
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    if h > 0 {
        return String(format: "%d:%02d:%02d", h, m, s)
    }
    return String(format: "%d:%02d", m, s)
}

public func upcomingFullHours(from now: Date, calendar: Calendar = .current) -> [Date] {
    var result: [Date] = []
    var cursor = now
    while let next = calendar.nextDate(
        after: cursor,
        matching: DateComponents(minute: 0, second: 0),
        matchingPolicy: .nextTime
    ), calendar.isDate(next, inSameDayAs: now) {
        result.append(next)
        cursor = next
    }
    return result
}
