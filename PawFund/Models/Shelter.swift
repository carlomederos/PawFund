import Foundation

struct Shelter: Codable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let description: String?
    let city: String
    let state: String
    let address: String?
    let phone: String?
    let email: String?
    let website: String?
    let logoUrl: String?
    let coverPhotoUrl: String?
    let verified: Bool
    let verifiedAt: Date?
    let stripeAccountId: String?
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name, description, city, state, address, phone, email, website
        case logoUrl        = "logo_url"
        case coverPhotoUrl  = "cover_photo_url"
        case verified
        case verifiedAt     = "verified_at"
        case stripeAccountId = "stripe_account_id"
        case createdAt      = "created_at"
        case updatedAt      = "updated_at"
    }
}
