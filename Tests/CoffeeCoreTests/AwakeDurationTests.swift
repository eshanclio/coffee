import Foundation
import Testing

@testable import CoffeeCore

@Test func presetTitles() {
    #expect(AwakeDuration.presets.map(\.title) == ["Indefinitely", "30 minutes", "1 hour", "2 hours", "4 hours"])
}

@Test func endDateForMinutes() {
    let t0 = Date(timeIntervalSince1970: 0)
    #expect(AwakeDuration.minutes(30).endDate(from: t0) == t0.addingTimeInterval(1800))
    #expect(AwakeDuration.indefinite.endDate(from: t0) == nil)
}

@Test func codableRoundTrip() throws {
    for d in AwakeDuration.presets {
        let data = try JSONEncoder().encode(d)
        #expect(try JSONDecoder().decode(AwakeDuration.self, from: data) == d)
    }
}
