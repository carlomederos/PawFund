import Foundation

@Observable
final class HomeViewModel {
    var campaigns: [Campaign] = []
    var isLoading = false
    var errorMessage: String?
    var selectedFilter: DonationType? = nil

    func loadCampaigns() async {
        isLoading = true
        errorMessage = nil
        do {
            campaigns = try await CampaignService.fetchActive(type: selectedFilter)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func applyFilter(_ type: DonationType?) async {
        selectedFilter = type
        await loadCampaigns()
    }
}
