import Foundation
import Combine
import Supabase

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var profile: UserProfile?
    @Published var campaignCount = 0
    @Published var isLoading = false
    @Published var isUploadingAvatar = false
    @Published var errorMessage: String?

    func load() async {
        isLoading = true
        errorMessage = nil
        do {
            let session = try await supabase.auth.session
            async let profileFetch = UserService.fetchProfile(userId: session.user.id)
            async let countFetch   = UserService.donationCount(userId: session.user.id)
            (profile, campaignCount) = try await (profileFetch, countFetch)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func uploadAvatar(data: Data) async {
        isUploadingAvatar = true
        errorMessage = nil
        do {
            let session = try await supabase.auth.session
            let url = try await AvatarService.upload(userId: session.user.id, data: data)
            try await UserService.updateAvatar(userId: session.user.id, avatarUrl: url)
            await load()
        } catch {
            errorMessage = "No se pudo guardar la foto: \(error.localizedDescription)"
        }
        isUploadingAvatar = false
    }

    var initials: String {
        let words = (profile?.name ?? profile?.email ?? "?")
            .split(separator: " ")
            .prefix(2)
        return words.compactMap { $0.first }.map(String.init).joined().uppercased()
    }

    var totalDonatedFormatted: String {
        let amount = profile?.totalDonated ?? 0
        return "$\(amount.formatted()) MXN"
    }
}
