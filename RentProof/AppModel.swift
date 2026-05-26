import Foundation
import Combine

@MainActor
final class AppModel: ObservableObject {
    private let authService: AuthServicing
    private let cloudStore: CloudStoring
    let notificationService: NotificationService
    let videoStorageService: VideoStorageService
    let leasePDFStorageService: LeasePDFStorageService
    let leaseAIReviewService: LeaseAIReviewService

    @Published var currentUser: AppUser?
    @Published var rentProofCase = RentProofCase()
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var infoMessage: String?

    init(
        authService: AuthServicing,
        cloudStore: CloudStoring,
        notificationService: NotificationService,
        videoStorageService: VideoStorageService,
        leasePDFStorageService: LeasePDFStorageService,
        leaseAIReviewService: LeaseAIReviewService
    ) {
        self.authService = authService
        self.cloudStore = cloudStore
        self.notificationService = notificationService
        self.videoStorageService = videoStorageService
        self.leasePDFStorageService = leasePDFStorageService
        self.leaseAIReviewService = leaseAIReviewService
        self.currentUser = authService.currentUser
    }

    func refreshSession() async {
        guard let user = authService.currentUser else { return }
        await run {
            self.currentUser = user
            self.rentProofCase = try await self.cloudStore.loadCase(for: user.id) ?? RentProofCase()
        }
    }

    func signIn(email: String, password: String) async {
        await run {
            let user = try await self.authService.signIn(email: email, password: password)
            self.currentUser = user
            self.rentProofCase = try await self.cloudStore.loadCase(for: user.id) ?? RentProofCase()
        }
    }

    func createAccount(email: String, password: String) async {
        await run {
            let result = try await self.authService.createAccount(email: email, password: password)
            if result.requiresEmailConfirmation {
                self.infoMessage = "Check your email to confirm your account, then come back and sign in."
            } else {
                self.currentUser = result.user
                self.rentProofCase = try await self.cloudStore.loadCase(for: result.user.id) ?? RentProofCase()
                try await self.save()
            }
        }
    }

    func clearMessages() {
        errorMessage = nil
        infoMessage = nil
    }

    func signOut() {
        Task {
            do {
                try await authService.signOut()
                currentUser = nil
                rentProofCase = RentProofCase()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func save() async throws {
        guard let currentUser = self.currentUser else { return }
        try await self.cloudStore.save(self.rentProofCase, for: currentUser.id)
    }

    func saveQuietly() {
        Task { try? await self.save() }
    }

    private func run(_ operation: @MainActor @escaping () async throws -> Void) async {
        self.isLoading = true
        self.errorMessage = nil
        self.infoMessage = nil
        do {
            try await operation()
        } catch {
            self.errorMessage = error.localizedDescription
        }
        self.isLoading = false
    }
}
