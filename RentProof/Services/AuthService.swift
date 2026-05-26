import Foundation
import Supabase

@MainActor
protocol AuthServicing {
    var currentUser: AppUser? { get }
    func signIn(email: String, password: String) async throws -> AppUser
    func createAccount(email: String, password: String) async throws -> AccountCreationResult
    func signOut() async throws
}

struct AccountCreationResult {
    let user: AppUser
    let requiresEmailConfirmation: Bool
}

struct MockAuthService: AuthServicing {
    var currentUser: AppUser? { nil }

    func signIn(email: String, password: String) async throws -> AppUser {
        try validate(email: email, password: password)
        return AppUser(id: stableUserID(for: email), email: email)
    }

    func createAccount(email: String, password: String) async throws -> AccountCreationResult {
        try validate(email: email, password: password)
        return AccountCreationResult(
            user: AppUser(id: stableUserID(for: email), email: email),
            requiresEmailConfirmation: false
        )
    }

    func signOut() async throws {}

    private func validate(email: String, password: String) throws {
        guard email.contains("@"), password.count >= 6 else {
            throw AuthError.invalidCredentials
        }
    }

    private func stableUserID(for email: String) -> String {
        email.lowercased().replacingOccurrences(of: ".", with: "-")
    }
}

struct SupabaseAuthService: AuthServicing {
    let client: SupabaseClient

    var currentUser: AppUser? {
        guard let user = client.auth.currentUser else { return nil }
        return AppUser(id: user.id.uuidString, email: user.email ?? "")
    }

    func signIn(email: String, password: String) async throws -> AppUser {
        let session = try await client.auth.signIn(email: email, password: password)
        return AppUser(id: session.user.id.uuidString, email: session.user.email ?? email)
    }

    func createAccount(email: String, password: String) async throws -> AccountCreationResult {
        let response = try await client.auth.signUp(email: email, password: password)
        return AccountCreationResult(
            user: AppUser(id: response.user.id.uuidString, email: response.user.email ?? email),
            requiresEmailConfirmation: response.session == nil
        )
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }
}

enum AuthError: LocalizedError {
    case invalidCredentials

    var errorDescription: String? {
        "Use an email address and a password with at least 6 characters."
    }
}
