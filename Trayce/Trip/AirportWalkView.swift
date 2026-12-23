import SwiftUI
import TrayceCore

/// One screen for each stop from home to the gate, with the one thing to do there.
struct AirportWalkView: View {
    @Environment(BagCheckModel.self) private var bag
    @Environment(\.dismiss) private var dismiss
    let trip: Trip
    @State private var stop: AirportStop

    init(trip: Trip, start: AirportStop? = nil) {
        self.trip = trip
        _stop = State(initialValue: start ?? .opening(at: .now, departure: trip.current.booking.departure))
    }

    private var b: Booking { trip.current.booking }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                path
                VStack(alignment: .leading, spacing: 6) {
                    Text(stop.name).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    Text(headline).font(.largeTitle.bold()).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                card
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("\(b.origin) → \(b.destination)")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { buttons }
    }

    /// The way through the airport. Tap a stop to look ahead.
    private var path: some View {
        HStack(spacing: 0) {
            ForEach(AirportStop.allCases) { each in
                if each != .home {
                    Capsule().fill(each.rawValue <= stop.rawValue ? Color.accentColor : Color(.systemGray4)).frame(height: 4)
                }
                Button { withAnimation(.snappy) { stop = each } } label: {
                    Image(systemName: each.rawValue < stop.rawValue ? "checkmark" : each.symbol)
                        .font(.headline).frame(width: 44, height: 44)
                        .foregroundStyle(each.rawValue <= stop.rawValue ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                        .background(each.rawValue <= stop.rawValue ? Color.accentColor : Color(.systemGray5), in: .circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(each.name)
                .accessibilityAddTraits(each == stop ? .isSelected : [])
            }
        }
    }

    private var headline: String {
        let time = stop.deadline(for: b.departure)?.formatted(date: .omitted, time: .shortened) ?? ""
        return switch stop {
        case .home: "Leave by \(time)"
        case .bagDrop: "Drop bags by \(time)"
        case .security: bag.trayCount > 0 ? "Your trays are planned" : "Plan your trays"
        case .gate: "Boarding \(time)"
        }
    }

    @ViewBuilder private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            switch stop {
            case .home:
                fact("Go to", b.terminal.map { "\(b.origin), \($0)" } ?? "\(b.origin). Your ticket names no terminal")
                fact("Flight", "\(b.flightLabel), \(b.departure.formatted(.dateTime.weekday().day().month().hour().minute()))")
                if trip.needsReview {
                    link("Your copies disagree. Check with the airline", "exclamationmark.triangle.fill", .orange) { ChangesView(trip: trip) }
                } else if !trip.changes.isEmpty {
                    link("This is your newest ticket. See what changed", "checkmark.seal.fill", .green) { ChangesView(trip: trip) }
                }
                if !bag.flags.isEmpty {
                    link("Look at first: \(bag.flags.joined(separator: ", "))", "suitcase.fill", .orange) { TrayPlanView() }
                }
            case .bagDrop:
                fact("Show this PNR and your ID", b.pnr, large: true)
                if let passenger = b.passenger { fact("Name on the ticket", passenger) }
                note("No bag to drop? Go straight to security.")
            case .security:
                if bag.trayLines.isEmpty {
                    note("Photograph what you packed in the Bag tab, and Trayce sorts it into trays.")
                } else {
                    ForEach(bag.trayLines, id: \.self) { Text($0).font(.title3.weight(.semibold)) }
                    link("See the whole plan", "tray.2.fill", .accentColor) { TrayPlanView() }
                }
                note("Officers still check, and they have the final say.")
            case .gate:
                HStack(alignment: .top, spacing: 40) {
                    fact("Gate", b.gate ?? "Not on your ticket", large: b.gate != nil)
                    fact("Seat", b.seat ?? "Not on your ticket", large: b.seat != nil)
                }
                link("Open my boarding pass", "barcode", .accentColor) { BoardingView(trip: trip) }
                note("The gate comes from your ticket, not live data. Check the airport screens.")
            }
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 22))
    }

    private func fact(_ title: String, _ value: String, large: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            Text(value).font(large ? .system(.largeTitle, design: .rounded).bold() : .title3.weight(.semibold))
        }
        .accessibilityElement(children: .combine)
    }

    private func note(_ text: String) -> some View { Text(text).font(.subheadline).foregroundStyle(.secondary) }

    private func link(_ title: String, _ symbol: String, _ color: Color, @ViewBuilder to screen: () -> some View) -> some View {
        NavigationLink(destination: screen) {
            Label { Text(title).foregroundStyle(.primary).multilineTextAlignment(.leading) } icon: { Image(systemName: symbol).foregroundStyle(color) }
                .frame(minHeight: 44)
        }
    }

    private var buttons: some View {
        HStack(spacing: 12) {
            if let previous = stop.previous {
                Button("Back") { withAnimation(.snappy) { stop = previous } }.buttonStyle(.bordered)
            }
            if let next = stop.next {
                Button { withAnimation(.snappy) { stop = next } } label: { Text("Next: \(next.name)").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent)
            } else {
                Button { dismiss() } label: { Text("Done").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent)
            }
        }
        .controlSize(.large).padding()
    }
}

private extension AirportStop {
    var name: String {
        switch self {
        case .home: "Leave home"
        case .bagDrop: "Bag drop"
        case .security: "Security"
        case .gate: "Gate"
        }
    }
    var symbol: String {
        switch self {
        case .home: "house.fill"
        case .bagDrop: "suitcase.rolling.fill"
        case .security: "tray.2.fill"
        case .gate: "airplane.departure"
        }
    }
}
