import Foundation

struct CampaignUpdate: Codable, Identifiable, Sendable {
    let id: UUID
    let campaignId: UUID
    let shelterId: UUID
    let content: String
    let photoUrl: String?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, content
        case campaignId = "campaign_id"
        case shelterId  = "shelter_id"
        case photoUrl   = "photo_url"
        case createdAt  = "created_at"
    }
}
