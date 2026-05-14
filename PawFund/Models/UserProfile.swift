import Foundation

struct UserProfile: Codable, Identifiable, Sendable {
    let id: UUID
    let email: String
    let name: String?
    let avatarUrl: String?
    let city: String?
    let totalDonated: Decimal
    let badges: [String]
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, email, name, city, badges
        case avatarUrl    = "avatar_url"
        case totalDonated = "total_donated"
        case createdAt    = "created_at"
        case updatedAt    = "updated_at"
    }
}
