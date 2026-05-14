import Foundation

// Donación con resumen de campaña (para historial)
struct DonationWithCampaign: Codable, Identifiable, Sendable {
    let id: UUID
    let campaignId: UUID
    let amount: Decimal
    let type: DonationType
    let status: DonationStatus
    let message: String?
    let anonymous: Bool
    let createdAt: Date
    let campaigns: CampaignSummary

    struct CampaignSummary: Codable, Sendable {
        let title: String
        let type: DonationType
    }

    enum CodingKeys: String, CodingKey {
        case id, amount, type, status, message, anonymous, campaigns
        case campaignId = "campaign_id"
        case createdAt  = "created_at"
    }
}

enum DonationStatus: String, Codable, Sendable {
    case pending   = "pending"
    case confirmed = "confirmed"
    case failed    = "failed"
    case refunded  = "refunded"
}

struct Donation: Codable, Identifiable, Sendable {
    let id: UUID
    let campaignId: UUID
    let userId: UUID
    let amount: Decimal
    let type: DonationType
    let status: DonationStatus
    let stripePaymentId: String?
    let oxxoReference: String?
    let message: String?
    let anonymous: Bool
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, amount, type, status, message, anonymous
        case campaignId      = "campaign_id"
        case userId          = "user_id"
        case stripePaymentId = "stripe_payment_id"
        case oxxoReference   = "oxxo_reference"
        case createdAt       = "created_at"
        case updatedAt       = "updated_at"
    }
}
