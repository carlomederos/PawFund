import Supabase
import Foundation

struct UserService {
    static func fetchProfile(userId: UUID) async throws -> UserProfile {
        return try await supabase
            .from("users")
            .select()
            .eq("id", value: userId.uuidString)
            .single()
            .execute()
            .value
    }

    static func updateAvatar(userId: UUID, avatarUrl: String) async throws {
        struct Update: Encodable { let avatar_url: String }
        try await supabase
            .from("users")
            .update(Update(avatar_url: avatarUrl))
            .eq("id", value: userId.uuidString)
            .execute()
    }

    static func updateProfile(userId: UUID, name: String, city: String) async throws {
        struct Update: Encodable { let name: String; let city: String }
        try await supabase
            .from("users")
            .update(Update(name: name, city: city))
            .eq("id", value: userId.uuidString)
            .execute()
    }

    static func saveDeviceToken(userId: UUID, token: String) async throws {
        struct Update: Encodable { let device_token: String }
        try await supabase
            .from("users")
            .update(Update(device_token: token))
            .eq("id", value: userId.uuidString)
            .execute()
    }

    static func donationCount(userId: UUID) async throws -> Int {
        struct Row: Decodable { let campaign_id: UUID }
        let rows: [Row] = try await supabase
            .from("donations")
            .select("campaign_id")
            .eq("user_id", value: userId.uuidString)
            .execute()
            .value
        return Set(rows.map { $0.campaign_id }).count
    }
}
