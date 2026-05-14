import Foundation
import Combine
import Supabase

@MainActor
final class DonationHistoryViewModel: ObservableObject {
    @Published var donations: [DonationWithCampaign] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load() async {
        isLoading = true
        errorMessage = nil
        do {
            let session = try await supabase.auth.session
            donations = try await DonationService.fetchUserDonations(userId: session.user.id)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
