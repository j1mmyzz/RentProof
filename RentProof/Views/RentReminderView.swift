import SwiftUI

struct RentReminderView: View {
    @EnvironmentObject private var appModel: AppModel
    @State private var message: String?

    var body: some View {
        ZStack {
            Color.rentProofBackground.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    RentProofCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeaderText(title: "Monthly Rent")
                            Toggle("Enable rent reminders", isOn: $appModel.rentProofCase.rentReminder.isEnabled)
                                .tint(Color.rentProofGreen)
                            TextField("Rent amount", value: $appModel.rentProofCase.rentReminder.rentAmount, format: .currency(code: "USD"))
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                            Stepper(
                                "Day of the month: \(appModel.rentProofCase.rentReminder.dueDay)",
                                value: $appModel.rentProofCase.rentReminder.dueDay,
                                in: 1...28
                            )
                            Text("Example: choose 1 if rent is due on the 1st of every month.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Stepper(
                                "Remind \(appModel.rentProofCase.rentReminder.reminderDaysBefore) days before",
                                value: $appModel.rentProofCase.rentReminder.reminderDaysBefore,
                                in: 0...14
                            )
                        }
                    }

                    Button("Save Reminder") {
                        Task {
                            do {
                                try await appModel.notificationService.scheduleRentReminder(appModel.rentProofCase.rentReminder)
                                try await appModel.save()
                                message = "Reminder saved."
                            } catch {
                                message = error.localizedDescription
                            }
                        }
                    }
                    .buttonStyle(RentProofPrimaryButtonStyle())

                    if let message {
                        Text(message)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Rent Reminder")
    }
}
