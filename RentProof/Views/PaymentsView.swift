import SwiftUI

struct PaymentsView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        ZStack {
            Color.rentProofBackground.ignoresSafeArea()

            ScrollView {
                RentProofCard {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeaderText(title: "Before Move-In")
                        Toggle("Security deposit paid", isOn: $appModel.rentProofCase.payments.securityDepositPaid)
                        Toggle("First month rent paid", isOn: $appModel.rentProofCase.payments.firstMonthRentPaid)
                        Toggle("Payment receipt saved", isOn: $appModel.rentProofCase.payments.receiptSaved)
                        Toggle("Keys/access confirmed", isOn: $appModel.rentProofCase.payments.keysConfirmed)
                    }
                    .tint(Color.rentProofGreen)
                }
                .padding(20)
            }
        }
        .navigationTitle("Payments")
        .onChange(of: appModel.rentProofCase.payments) {
            appModel.saveQuietly()
        }
    }
}
