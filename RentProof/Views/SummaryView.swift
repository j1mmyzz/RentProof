import SwiftUI

struct SummaryView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        let rentCase = appModel.rentProofCase
        let groupedStatuses = Dictionary(grouping: rentCase.areas, by: \.status)

        ZStack {
            Color.rentProofBackground.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    RentProofCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeaderText(title: "Checklist")
                            SummaryRow(title: "Lease reviewed", value: rentCase.lease.isComplete ? "Complete" : "Incomplete")
                            SummaryRow(title: "Move-in payments", value: "\(rentCase.payments.completedCount)/\(rentCase.payments.totalCount)")
                            SummaryRow(title: "Areas documented", value: "\(rentCase.areas.filter(\.isComplete).count)/\(rentCase.areas.count)")
                            SummaryRow(title: "Rent reminder", value: rentCase.rentReminder.isEnabled ? "Enabled" : "Off")
                        }
                    }

                    RentProofCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeaderText(title: "Area Status")
                            SummaryRow(title: "Good", value: "\(groupedStatuses[.good, default: []].count)")
                            SummaryRow(title: "Alright", value: "\(groupedStatuses[.alright, default: []].count)")
                            SummaryRow(title: "Bad", value: "\(groupedStatuses[.bad, default: []].count)")
                        }
                    }

                    RentProofCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeaderText(title: "Notes")
                            ForEach(rentCase.areas.filter { !$0.notes.isEmpty }) { area in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(area.name)
                                        .font(.headline)
                                    Text(area.notes)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            if rentCase.areas.allSatisfy({ $0.notes.isEmpty }) {
                                Text("No notes yet.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Summary")
    }
}

private struct SummaryRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }
}
