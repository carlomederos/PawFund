import Supabase
import Foundation

struct FavoriteWithShelter: Codable, Identifiable, Sendable {
    var id: UUID { shelterId }
    let shelterId: UUID
    let shelters: Shelter

    enum CodingKeys: String, CodingKey {
        case shelterId = "shelter_id"
        case shelters
    }
}

struct FavoriteService {
    static func isFavorite(shelterId: UUID, userId: UUID) async throws -> Bool {
        struct Row: Decodable { let shelter_id: UUID }
        let rows: [Row] = try await supabase
            .from("favorites")
            .select("shelter_id")
            .eq("user_id", value: userId.uuidString)
            .eq("shelter_id", value: shelterId.uuidString)
            .execute()
            .value
        return !rows.isEmpty
    }

    static func add(shelterId: UUID, userId: UUID) async throws {
        struct Insert: Encodable { let user_id: UUID; let shelter_id: UUID }
        try await supabase
            .from("favorites")
            .insert(Insert(user_id: userId, shelter_id: shelterId))
            .execute()
    }

    static func remove(shelterId: UUID, userId: UUID) async throws {
        try await supabase
            .from("favorites")
            .delete()
            .eq("user_id", value: userId.uuidString)
            .eq("shelter_id", value: shelterId.uuidString)
            .execute()
    }

    static func fetchAll(userId: UUID) async throws -> [FavoriteWithShelter] {
        return try await supabase
            .from("favorites")
            .select("shelter_id, shelters(id, name, city, state, logo_url, verified, created_at, updated_at)")
            .eq("user_id", value: userId.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
    }
}
