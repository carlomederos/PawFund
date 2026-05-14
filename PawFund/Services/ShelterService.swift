import Supabase
import Foundation

struct ShelterService {
    static func fetchVerified() async throws -> [Shelter] {
        return try await supabase
            .from("shelters")
            .select()
            .eq("verified", value: true)
            .order("name")
            .execute()
            .value
    }

    static func fetch(id: UUID) async throws -> Shelter {
        return try await supabase
            .from("shelters")
            .select()
            .eq("id", value: id.uuidString)
            .single()
            .execute()
            .value
    }
}
