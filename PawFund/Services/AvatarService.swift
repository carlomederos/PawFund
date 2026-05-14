import Supabase
import Foundation
import UIKit

struct AvatarService {
    static func upload(userId: UUID, data: Data) async throws -> String {
        let path = "\(userId.uuidString)/avatar.jpg"

        let compressed = UIImage(data: data)
            .flatMap { resize($0, maxSize: 400) }
            .flatMap { $0.jpegData(compressionQuality: 0.75) }
            ?? data

        try await supabase.storage
            .from("avatars")
            .upload(path, data: compressed, options: FileOptions(contentType: "image/jpeg", upsert: true))

        let url = try supabase.storage.from("avatars").getPublicURL(path: path)
        // Append a timestamp so AsyncImage doesn't serve a stale cached image
        return url.absoluteString + "?t=\(Int(Date().timeIntervalSince1970))"
    }

    private static func resize(_ image: UIImage, maxSize: CGFloat) -> UIImage? {
        let size = image.size
        guard size.width > maxSize || size.height > maxSize else { return image }
        let scale = maxSize / max(size.width, size.height)
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: newSize).image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
