import Supabase
import Foundation

struct AdoptionService {
    static func fetchAvailable() async throws -> [Dog] {
        return try await supabase
            .from("dogs")
            .select()
            .eq("status", value: "available")
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    static func fetchByShelter(shelterId: UUID) async throws -> [Dog] {
        return try await supabase
            .from("dogs")
            .select()
            .eq("shelter_id", value: shelterId.uuidString)
            .eq("status", value: "available")
            .order("created_at", ascending: false)
            .execute()
            .value
    }
}
