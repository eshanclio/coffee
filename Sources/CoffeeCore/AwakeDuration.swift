import Foundation

public enum AwakeDuration: Codable, Equatable, Hashable, Sendable {
    case indefinite
    case minutes(Int)

    public static let presets: [AwakeDuration] = [
        .indefinite, .minutes(30), .minutes(60), .minutes(120), .minutes(240)
    ]

    public var title: String {
        switch self {
        case .indefinite:
            return "Indefinitely"
        case .minutes(let m):
            if m > 0 && m % 60 == 0 {
                let h = m / 60
                return h == 1 ? "1 hour" : "\(h) hours"
            }
            return m == 1 ? "1 minute" : "\(m) minutes"
        }
    }

    public func endDate(from start: Date) -> Date? {
        switch self {
        case .indefinite: return nil
        case .minutes(let m): return start.addingTimeInterval(TimeInterval(m) * 60)
        }
    }
}
