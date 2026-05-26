import SwiftUI

@main
struct RentProofApp: App {
    private static let supabaseClient = SupabaseConfig.client

    @StateObject private var appModel = AppModel(
        authService: supabaseClient.map { SupabaseAuthService(client: $0) } ?? MockAuthService(),
        cloudStore: supabaseClient.map { SupabaseCloudStore(client: $0) } ?? LocalJSONCloudStore(),
        notificationService: NotificationService(),
        videoStorageService: VideoStorageService(),
        leasePDFStorageService: LeasePDFStorageService(client: supabaseClient),
        leaseAIReviewService: LeaseAIReviewService()
    )

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appModel)
        }
    }
}

private struct RootView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        Group {
            if appModel.currentUser == nil {
                AuthView()
            } else {
                HomeView()
            }
        }
        .task {
            await appModel.refreshSession()
        }
    }
}
