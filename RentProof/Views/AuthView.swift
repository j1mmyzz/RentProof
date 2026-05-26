import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var appModel: AppModel

    @State private var email = ""
    @State private var password = ""
    @State private var isCreatingAccount = true

    var body: some View {
        NavigationStack {
            ZStack {
                Color.rentProofBackground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 12) {
                            Image(systemName: "house.badge.shield.half.filled")
                                .font(.system(size: 46))
                                .foregroundStyle(Color.rentProofGold)

                            Text("RentProof")
                                .font(.largeTitle.bold())
                                .foregroundStyle(.white)

                            Text("Document your move-in before the semester gets loud.")
                                .font(.headline)
                                .foregroundStyle(Color.rentProofMint)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(24)
                        .background(Color.rentProofDeepGreen)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        RentProofCard {
                            VStack(alignment: .leading, spacing: 16) {
                                SectionHeaderText(title: isCreatingAccount ? "Create Account" : "Welcome Back")

                                TextField("Email", text: $email)
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.emailAddress)
                                    .textFieldStyle(.roundedBorder)

                                SecureField("Password", text: $password)
                                    .textFieldStyle(.roundedBorder)

                                if let message = appModel.errorMessage {
                                    Text(message)
                                        .font(.footnote)
                                        .foregroundStyle(.red)
                                }

                                if let message = appModel.infoMessage {
                                    Label(message, systemImage: "envelope.badge.shield.half.filled")
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(Color.rentProofGreen)
                                        .padding(12)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color.rentProofMint)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                }

                                Button(isCreatingAccount ? "Create account" : "Sign in") {
                                    Task {
                                        if isCreatingAccount {
                                            await appModel.createAccount(email: email, password: password)
                                        } else {
                                            await appModel.signIn(email: email, password: password)
                                        }
                                    }
                                }
                                .buttonStyle(RentProofPrimaryButtonStyle())
                                .disabled(appModel.isLoading)

                                Button(isCreatingAccount ? "I already have an account" : "Create a new account") {
                                    appModel.clearMessages()
                                    isCreatingAccount.toggle()
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.rentProofGreen)
                            }
                        }
                    }
                    .padding(20)
                }
            }
        }
    }
}
