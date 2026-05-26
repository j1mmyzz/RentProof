import SwiftUI

extension Color {
    static let rentProofGreen = Color(red: 0.0, green: 0.33, blue: 0.22)
    static let rentProofDeepGreen = Color(red: 0.0, green: 0.18, blue: 0.13)
    static let rentProofMint = Color(red: 0.84, green: 0.96, blue: 0.90)
    static let rentProofGold = Color(red: 0.93, green: 0.74, blue: 0.28)
    static let rentProofBackground = Color(red: 0.95, green: 0.97, blue: 0.94)
    static let rentProofInk = Color(red: 0.07, green: 0.12, blue: 0.10)
}

struct RentProofCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.rentProofGreen.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: Color.rentProofDeepGreen.opacity(0.08), radius: 12, x: 0, y: 8)
    }
}

struct RentProofPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(.white)
            .background(configuration.isPressed ? Color.rentProofDeepGreen : Color.rentProofGreen)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct RentProofSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .foregroundStyle(Color.rentProofGreen)
            .background(configuration.isPressed ? Color.rentProofMint.opacity(0.65) : Color.rentProofMint)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct StatusPill: View {
    let status: AreaStatus

    var body: some View {
        Text(status.rawValue)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundStyle(foregroundColor)
            .background(backgroundColor)
            .clipShape(Capsule())
    }

    private var foregroundColor: Color {
        switch status {
        case .good: .rentProofGreen
        case .alright: .orange
        case .bad: .red
        }
    }

    private var backgroundColor: Color {
        switch status {
        case .good: .rentProofMint
        case .alright: Color.orange.opacity(0.15)
        case .bad: Color.red.opacity(0.12)
        }
    }
}

struct SectionHeaderText: View {
    let title: String

    var body: some View {
        Text(title.uppercased())
            .font(.caption.weight(.bold))
            .foregroundStyle(Color.rentProofGreen)
            .tracking(0.7)
    }
}
