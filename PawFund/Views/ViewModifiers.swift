import SwiftUI

struct PawFundFieldModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

extension View {
    func pawFundField() -> some View {
        modifier(PawFundFieldModifier())
    }
}
