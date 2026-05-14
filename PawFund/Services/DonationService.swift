import Supabase
import Foundation

struct DonationService {
    static func fetchUserDonations(userId: UUID) async throws -> [DonationWithCampaign] {
        return try await supabase
            .from("donations")
            .select("id, campaign_id, amount, type, status, message, anonymous, created_at, campaigns(title, type)")
            .eq("user_id", value: userId.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    private struct InsertDonation: Encodable {
        let campaign_id: UUID
        let user_id: UUID
        let amount: Decimal
        let type: String
        let message: String?
        let anonymous: Bool
    }

    static func create(
        campaignId: UUID,
        userId: UUID,
        amount: Decimal,
        type: DonationType,
        message: String?,
        anonymous: Bool
    ) async throws {
        try await supabase
            .from("donations")
            .insert(InsertDonation(
                campaign_id: campaignId,
                user_id: userId,
                amount: amount,
                type: type.rawValue,
                message: message,
                anonymous: anonymous
            ))
            .execute()
    }
}
