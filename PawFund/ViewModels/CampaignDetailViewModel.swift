import Foundation
import Combine
import CoreLocation

@MainActor
final class CampaignDetailViewModel: ObservableObject {
    @Published var shelter: Shelter?
    @Published var updates: [CampaignUpdate] = []
    @Published var shelterCoordinate: CLLocationCoordinate2D?
    @Published var isLoading = false

    private let campaign: Campaign

    init(campaign: Campaign) {
        self.campaign = campaign
    }

    func load() async {
        isLoading = true
        async let shelterFetch = ShelterService.fetch(id: campaign.shelterId)
        async let updatesFetch = CampaignService.fetchUpdates(campaignId: campaign.id)
        shelter = try? await shelterFetch
        updates = (try? await updatesFetch) ?? []
        if let s = shelter {
            let query = [s.address, s.city, s.state, "México"]
                .compactMap { $0 }
                .joined(separator: ", ")
            shelterCoordinate = await geocode(query)
        }
        isLoading = false
    }

    private func geocode(_ address: String) async -> CLLocationCoordinate2D? {
        let geocoder = CLGeocoder()
        let placemarks = try? await geocoder.geocodeAddressString(address)
        return placemarks?.first?.location?.coordinate
    }
}
