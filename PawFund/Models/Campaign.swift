import Foundation

enum DonationType: String, Codable, CaseIterable, Sendable {
    case money    = "money"
    case food     = "food"
    case wishlist = "wishlist"
    case vet      = "vet"

    var label: String {
        switch self {
        case .money:    return "Dinero"
        case .food:     return "Comida"
        case .wishlist: return "Objetos"
        case .vet:      return "Veterinario"
        }
    }

    var icon: String {
        switch self {
        case .money:    return "💰"
        case .food:     return "🍖"
        case .wishlist: return "📦"
        case .vet:      return "🏥"
        }
    }
}

enum CampaignStatus: String, Codable, Sendable {
    case draft     = "draft"
    case active    = "active"
    case paused    = "paused"
    case completed = "completed"
    case cancelled = "cancelled"
}

struct Campaign: Codable, Identifiable, Sendable {
    let id: UUID
    let shelterId: UUID
    let type: DonationType
    let title: String
    let description: String?
    let goalAmount: Decimal?
    let currentAmount: Decimal
    let coverPhotoUrl: String?
    let deadline: String?           // "yyyy-MM-dd" — guardado como text para evitar zona horaria
    let urgent: Bool
    let status: CampaignStatus
    let createdAt: Date
    let updatedAt: Date

    var progress: Double {
        guard let goal = goalAmount, goal > 0 else { return 0 }
        return min(Double(truncating: currentAmount as NSDecimalNumber) /
                   Double(truncating: goal as NSDecimalNumber), 1.0)
    }

    var daysRemaining: Int? {
        guard let deadlineStr = deadline,
              let deadlineDate = ISO8601DateFormatter().date(from: deadlineStr + "T00:00:00Z")
        else { return nil }
        let days = Calendar.current.dateComponents([.day], from: .now, to: deadlineDate).day ?? 0
        return max(0, days)
    }

    enum CodingKeys: String, CodingKey {
        case id, type, title, description, urgent, status
        case shelterId      = "shelter_id"
        case goalAmount     = "goal_amount"
        case currentAmount  = "current_amount"
        case coverPhotoUrl  = "cover_photo_url"
        case deadline
        case createdAt      = "created_at"
        case updatedAt      = "updated_at"
    }
}
