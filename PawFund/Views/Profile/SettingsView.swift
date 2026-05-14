import SwiftUI
import Supabase

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var city = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 60, height: 60)
                        Text(nameInitial)
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                    }
                    Text(name.trimmingCharacters(in: .whitespaces).isEmpty ? "Tu nombre" : name)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(name.trimmingCharacters(in: .whitespaces).isEmpty ? .secondary : .primary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            Section("Información personal") {
                LabeledContent("Nombre") {
                    TextField("Tu nombre", text: $name)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("Ciudad") {
                    TextField("Guadalajara", text: $city)
                        .multilineTextAlignment(.trailing)
                }
            }

            if let error = errorMessage {
                Section {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                }
            }
        }
        .navigationTitle("Ajustes")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar") {
                    Task { await save() }
                }
                .disabled(isLoading || name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .task { await loadProfile() }
    }

    private var nameInitial: String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return trimmed.first.map(String.init).map { $0.uppercased() } ?? "?"
    }

    private func loadProfile() async {
        guard let session = try? await supabase.auth.session else { return }
        if let profile = try? await UserService.fetchProfile(userId: session.user.id) {
            name = profile.name ?? ""
            city = profile.city ?? ""
        }
    }

    private func save() async {
        isLoading = true
        errorMessage = nil
        do {
            let session = try await supabase.auth.session
            try await UserService.updateProfile(
                userId: session.user.id,
                name: name.trimmingCharacters(in: .whitespaces),
                city: city.trimmingCharacters(in: .whitespaces)
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
