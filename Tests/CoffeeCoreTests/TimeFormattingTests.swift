import Foundation
import Testing

@testable import CoffeeCore

private let utc: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}()

private func date(_ h: Int, _ m: Int) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: h, minute: m))!
}

@Test func formatsRemaining() {
    #expect(formatRemaining(5050) == "1:24:10")
    #expect(formatRemaining(1450) == "24:10")
    #expect(formatRemaining(59.2) == "1:00")
    #expect(formatRemaining(-3) == "0:00")
}

@Test func exactHourStartsAtNextHour() {
    let hours = upcomingFullHours(from: date(14, 0), calendar: utc)
    #expect(hours.first == date(15, 0))
    #expect(hours.last == date(23, 0))
    #expect(hours.count == 9)
}

@Test func noHoursLeftNearMidnight() {
    #expect(upcomingFullHours(from: date(23, 30), calendar: utc).isEmpty)
}
