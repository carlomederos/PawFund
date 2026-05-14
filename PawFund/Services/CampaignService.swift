import Supabase
import Foundation

struct CampaignService {
    static func fetchActive(type: DonationType? = nil) async throws -> [Campaign] {
        let base = supabase
            .from("campaigns")
            .select()
            .eq("status", value: "active")

        if let type {
            return try await base
                .eq("type", value: type.rawValue)
                .order("urgent", ascending: false)
                .order("created_at", ascending: false)
                .execute()
                .value
        } else {
            return try await base
                .order("urgent", ascending: false)
                .order("created_at", ascending: false)
                .execute()
                .value
        }
    }

    static func fetchUrgent(limit: Int = 5) async throws -> [Campaign] {
        return try await supabase
            .from("campaigns")
            .select()
            .eq("status", value: "active")
            .eq("urgent", value: true)
            .order("created_at", ascending: false)
            .limit(limit)
            .execute()
            .value
    }

    static func fetchByShelter(shelterId: UUID) async throws -> [Campaign] {
        return try await supabase
            .from("campaigns")
            .select()
            .eq("shelter_id", value: shelterId.uuidString)
            .eq("status", value: "active")
            .order("urgent", ascending: false)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    static func fetchUpdates(campaignId: UUID) async throws -> [CampaignUpdate] {
        return try await supabase
            .from("updates")
            .select()
            .eq("campaign_id", value: campaignId.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
    }
}
