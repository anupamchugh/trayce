import QuickLook
import SwiftUI
import TrayceCore

struct ChangesView: View {
    @Environment(TripStore.self) private var store
    let trip: Trip
    @State private var preview: URL?
    @State private var firstID: UUID?
    @State private var secondID: UUID?
    private static let issueDateStyle = Date.FormatStyle(
        date: .abbreviated, time: .shortened, timeZone: TimeZone(identifier: "Asia/Kolkata")!
    )

    var body: some View {
        List {
            if let second = trip.all.first(where: { $0.id == secondID && $0.id != first.id })
                ?? trip.all.first(where: { $0.id != first.id }),
               let comparison = SupersedeResolver.trips(from: [first, second]).first,
               let copyA = comparison.stale.first {
                let copyB = comparison.current
                let sameIssueDate = copyA.booking.issuedAt != nil && copyA.booking.issuedAt == copyB.booking.issuedAt
                let check = comparison.needsReview || (sameIssueDate && !comparison.changes.isEmpty)

                if trip.all.count > 2 {
                    Section("Choose copies") {
                        copyPicker("Selected copy", selection: Binding(
                            get: { first.id },
                            set: {
                                firstID = $0
                                secondID = second.id
                            }
                        ), excluding: second)
                        copyPicker("Compare with", selection: Binding(
                            get: { second.id },
                            set: { secondID = $0 }
                        ), excluding: first)
                    }
                }

                Section {
                    if check {
                        Label(sameIssueDate
                              ? "Check with the airline. The copies disagree and show the same issue date."
                              : "Check with the airline. The copies disagree and at least one has an incomplete or missing issue date.",
                              systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                    if comparison.changes.isEmpty {
                        Text("These copies show the same booking details.")
                    }
                    ForEach(comparison.changes, id: \.field) { change in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(change.field).font(.headline)
                            Text("Copy A · \(change.old == "—" ? "Not shown" : change.old)")
                            Text("Copy B · \(change.new == "—" ? "Not shown" : change.new)")
                        }
                    }
                } header: {
                    Text("\(copyB.booking.flightLabel) · \(copyB.booking.origin) → \(copyB.booking.destination)")
                }
                Section("Documents") {
                    documentRow(copyA, label: "Copy A")
                    documentRow(copyB, label: "Copy B")
                    if let issuedA = copyA.booking.issuedAt,
                       let issuedB = copyB.booking.issuedAt, issuedA < issuedB {
                        Text("Copy B has the later issue date.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                Section {
                    Text("Add another copy of this flight booking in the Trip tab to compare changes.")
                }
                Section("Documents") {
                    documentRow(first, label: "Saved copy")
                }
            }

            Section {
                Label("For live flight status, check with the airline.",
                      systemImage: "info.circle")
                    .font(.footnote)
            }
        }
        .navigationTitle("What changed")
        .quickLookPreview($preview)
    }

    private var first: TripDocument {
        trip.all.first { $0.id == firstID } ?? trip.current
    }

    private func copyPicker(_ title: String, selection: Binding<UUID>, excluding other: TripDocument) -> some View {
        Picker(title, selection: selection) {
            ForEach(trip.all.filter { $0.id != other.id }) { doc in
                Text("\(doc.fileName) · \(doc.source.label) · \(doc.receivedAt.formatted(date: .abbreviated, time: .shortened))")
                    .tag(doc.id)
            }
        }
    }

    private func documentRow(_ doc: TripDocument, label: String) -> some View {
        Button {
            preview = store.fileURL(for: doc)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(label) · \(doc.fileName)")
                Text(doc.source.label)
                if let issued = doc.booking.issuedAt {
                    Text("Issued \(issued.formatted(Self.issueDateStyle)) IST")
                } else {
                    Text("Issue date incomplete or missing")
                }
                Text("Received \(doc.receivedAt.formatted(date: .abbreviated, time: .shortened))")
            }
        }
    }
}
