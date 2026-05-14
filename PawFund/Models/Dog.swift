import Foundation

enum DogStatus: String, Codable, Sendable {
    case available    = "available"
    case adopted      = "adopted"
    case fostered     = "fostered"
    case medicalHold  = "medical_hold"
}

struct Dog: Codable, Identifiable, Sendable {
    let id: UUID
    let shelterId: UUID
    let name: String
    let breed: String?
    let ageMonths: Int?
    let personality: [String]
    let photos: [String]
    let status: DogStatus
    let createdAt: Date

    var ageDescription: String {
        guard let m = ageMonths else { return "Edad desconocida" }
        if m < 12 { return "\(m) \(m == 1 ? "mes" : "meses")" }
        let y = m / 12; let r = m % 12
        if r == 0 { return "\(y) \(y == 1 ? "año" : "años")" }
        return "\(y) \(y == 1 ? "año" : "años") \(r)m"
    }

    var breedDisplay: String { breed ?? "Mestizo" }

    var firstPhotoUrl: URL? { photos.first.flatMap { URL(string: $0) } }

    static func personalityLabel(_ tag: String) -> String {
        switch tag {
        case "playful":         return "Juguetón"
        case "calm":            return "Tranquilo"
        case "good_with_kids":  return "Bueno con niños"
        case "good_with_dogs":  return "Bueno con perros"
        case "good_with_cats":  return "Bueno con gatos"
        case "energetic":       return "Energético"
        case "shy":             return "Tímido"
        case "affectionate":    return "Cariñoso"
        default:                return tag
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, name, breed, personality, photos, status
        case shelterId  = "shelter_id"
        case ageMonths  = "age_months"
        case createdAt  = "created_at"
    }
}
