import Foundation

/// The four stops between home and the plane.
public enum AirportStop: Int, CaseIterable, Identifiable, Sendable {
    case home, bagDrop, security, gate
    public var id: Self { self }

    /// Trayce's own rule of thumb, not the airline's: when to leave, when bag drop closes and when boarding starts.
    /// Security has no time, because nobody can promise how long the line is.
    public func deadline(for departure: Date) -> Date? {
        switch self {
        case .home: departure.addingTimeInterval(-150 * 60)
        case .bagDrop: departure.addingTimeInterval(-45 * 60)
        case .security: nil
        case .gate: departure.addingTimeInterval(-35 * 60)
        }
    }

    /// The stop to open on. In between, only the traveller knows how far they have got, so they tap Next.
    public static func opening(at now: Date, departure: Date) -> Self {
        if now < AirportStop.home.deadline(for: departure)! { return .home }
        if now < AirportStop.bagDrop.deadline(for: departure)! { return .bagDrop }
        return now < AirportStop.gate.deadline(for: departure)! ? .security : .gate
    }

    public var next: Self? { Self(rawValue: rawValue + 1) }
    public var previous: Self? { Self(rawValue: rawValue - 1) }
}
