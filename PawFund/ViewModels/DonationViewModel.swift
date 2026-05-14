import Foundation
import Combine
import Supabase

@MainActor
final class DonationViewModel: ObservableObject {
    let campaign: Campaign

    @Published var selectedPreset: Decimal? = 100
    @Published var customAmountText = ""
    @Published var useCustom = false
    @Published var message = ""
    @Published var isAnonymous = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var didSucceed = false

    let presets: [Decimal] = [50, 100, 200, 500]

    var effectiveAmount: Decimal? {
        if useCustom {
            return Decimal(string: customAmountText.filter { $0.isNumber || $0 == "." })
        }
        return selectedPreset
    }

    var canDonate: Bool {
        guard let amount = effectiveAmount else { return false }
        return amount >= 10
    }

    var donateLabel: String {
        if let amount = effectiveAmount, amount >= 10 {
            return "Donar $\(amount.formatted()) MXN →"
        }
        return "Elige un monto"
    }

    init(campaign: Campaign) {
        self.campaign = campaign
    }

    func donate() async {
        guard let amount = effectiveAmount, canDonate else { return }

        isLoading = true
        errorMessage = nil

        do {
            let session = try await supabase.auth.session
            try await DonationService.create(
                campaignId: campaign.id,
                userId: session.user.id,
                amount: amount,
                type: campaign.type,
                message: message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : message,
                anonymous: isAnonymous
            )
            didSucceed = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
