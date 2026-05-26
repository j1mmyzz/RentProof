import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        NavigationStack {
            ZStack {
                Color.rentProofBackground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        header

                        RentProofCard {
                            VStack(alignment: .leading, spacing: 14) {
                                SectionHeaderText(title: "Move-In Progress")
                                ProgressView(value: progress)
                                    .tint(Color.rentProofGreen)

                                ProgressRow(title: "Lease reviewed", isComplete: appModel.rentProofCase.lease.isComplete)
                                ProgressRow(
                                    title: "Payments checked",
                                    detail: "\(appModel.rentProofCase.payments.completedCount)/\(appModel.rentProofCase.payments.totalCount)",
                                    isComplete: appModel.rentProofCase.payments.completedCount == appModel.rentProofCase.payments.totalCount
                                )
                                ProgressRow(
                                    title: "Areas documented",
                                    detail: "\(appModel.rentProofCase.areas.filter(\.isComplete).count)",
                                    isComplete: !appModel.rentProofCase.areas.isEmpty && appModel.rentProofCase.areas.allSatisfy(\.isComplete)
                                )
                                ProgressRow(title: "Rent reminder set", isComplete: appModel.rentProofCase.rentReminder.isEnabled)
                            }
                        }

                        VStack(spacing: 12) {
                            HomeActionCard(
                                title: "Lease Review",
                                subtitle: "Check the terms before you sign or move in.",
                                icon: "doc.text.magnifyingglass"
                            ) {
                                LeaseReviewView()
                            }
                            HomeActionCard(
                                title: "Move-In Payments",
                                subtitle: "Track deposit, first rent, receipts, and keys.",
                                icon: "creditcard"
                            ) {
                                PaymentsView()
                            }
                            HomeActionCard(
                                title: "Room Walkthrough",
                                subtitle: "Capture videos, condition status, and notes by area.",
                                icon: "video.badge.checkmark"
                            ) {
                                WalkthroughView()
                            }
                            HomeActionCard(
                                title: "Rent Reminder",
                                subtitle: "Set a monthly local reminder for rent day.",
                                icon: "calendar.badge.clock"
                            ) {
                                RentReminderView()
                            }
                            HomeActionCard(
                                title: "Move-In Summary",
                                subtitle: "Review everything you documented.",
                                icon: "checklist.checked"
                            ) {
                                SummaryView()
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("RentProof")
            .toolbar {
                Button("Sign out") {
                    appModel.signOut()
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.title2)
                    .foregroundStyle(Color.rentProofGold)
                Text("Move-in proof, all in one place.")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
            }

            Text("\(appModel.rentProofCase.areas.count) areas added")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.rentProofMint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color.rentProofDeepGreen)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var progress: Double {
        let checks = [
            appModel.rentProofCase.lease.isComplete,
            appModel.rentProofCase.payments.completedCount == appModel.rentProofCase.payments.totalCount,
            !appModel.rentProofCase.areas.isEmpty && appModel.rentProofCase.areas.allSatisfy(\.isComplete),
            appModel.rentProofCase.rentReminder.isEnabled
        ]
        return Double(checks.filter(\.self).count) / Double(checks.count)
    }
}

private struct ProgressRow: View {
    let title: String
    var detail: String?
    let isComplete: Bool

    var body: some View {
        HStack {
            Image(systemName: isComplete ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(isComplete ? Color.rentProofGreen : .secondary)
            Text(title)
                .font(.subheadline)
            Spacer()
            if let detail {
                Text(detail)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct HomeActionCard<Destination: View>: View {
    let title: String
    let subtitle: String
    let icon: String
    let destination: Destination

    init(title: String, subtitle: String, icon: String, @ViewBuilder destination: () -> Destination) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.destination = destination()
    }

    var body: some View {
        NavigationLink {
            destination
        } label: {
            RentProofCard {
                HStack(spacing: 14) {
                    Image(systemName: icon)
                        .font(.title3)
                        .frame(width: 42, height: 42)
                        .foregroundStyle(Color.rentProofGreen)
                        .background(Color.rentProofMint)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.headline)
                            .foregroundStyle(Color.rentProofInk)
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
