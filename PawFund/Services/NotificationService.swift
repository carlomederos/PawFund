import UserNotifications
import UIKit
import Supabase

struct NotificationService {
    static func requestPermission() async {
        let granted = (try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        if granted {
            await MainActor.run {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }

    static func saveToken(_ deviceToken: Data) async {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        guard let session = try? await supabase.auth.session else { return }
        try? await UserService.saveDeviceToken(userId: session.user.id, token: token)
    }
}
