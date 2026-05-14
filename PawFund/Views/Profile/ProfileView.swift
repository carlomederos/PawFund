import SwiftUI
import PhotosUI
import Supabase

@MainActor
struct ProfileView: View {
    let auth: AuthViewModel
    @StateObject private var vm = ProfileViewModel()
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var localAvatarData: Data?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    profileHeader
                    if let err = vm.errorMessage {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    statsRow
                    activitySection
                    accountSection
                    signOutButton
                }
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
        }
        .task { await vm.load() }
        .onChange(of: selectedPhoto) { _, newItem in
            Task {
                guard let data = try? await newItem?.loadTransferable(type: Data.self) else { return }
                localAvatarData = data
                await vm.uploadAvatar(data: data)
            }
        }
    }

    @ViewBuilder
    private var profileHeader: some View {
        let isUploading = vm.isUploadingAvatar
        let localData = localAvatarData
        let avatarUrl = vm.profile?.avatarUrl
        let profileInitials = vm.initials

        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [.green.opacity(0.85), .green],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(maxWidth: .infinity)
            .frame(height: 180)

            VStack(spacing: 10) {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    ZStack(alignment: .bottomTrailing) {
                        AvatarCircleContent(
                            localData: localData,
                            avatarUrl: avatarUrl,
                            initials: profileInitials
                        )
                        .overlay {
                            if isUploading {
                                Circle()
                                    .fill(.black.opacity(0.4))
                                    .frame(width: 80, height: 80)
                                ProgressView().tint(.white)
                            }
                        }
                        if !isUploading {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(5)
                                .background(Color.green)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                                .offset(x: 4, y: 4)
                        }
                    }
                }

                VStack(spacing: 4) {
                    Text(vm.profile?.name ?? "—")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                    Text(vm.profile?.email ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                    if let city = vm.profile?.city, !city.isEmpty {
                        Label(city, systemImage: "mappin")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
            }
            .padding(.bottom, 20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 0))
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            statCard(
                value: vm.totalDonatedFormatted,
                label: "Donado",
                icon: "dollarsign.circle.fill",
                color: .green
            )
            statCard(
                value: "\(vm.campaignCount)",
                label: "Campañas",
                icon: "heart.circle.fill",
                color: .pink
            )
            statCard(
                value: "\(vm.profile?.badges.count ?? 0)",
                label: "Logros",
                icon: "star.circle.fill",
                color: .orange
            )
        }
        .padding(.horizontal)
    }

    private func statCard(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.bold())
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
    }

    private var activitySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("Mi actividad")

            VStack(spacing: 1) {
                NavigationLink(destination: DonationHistoryView()) {
                    menuRow(
                        icon: "heart.fill",
                        color: .pink,
                        label: "Mis donaciones",
                        subtitle: "\(vm.campaignCount) campañas apoyadas"
                    )
                }
                .buttonStyle(.plain)

                Divider().padding(.leading, 64)

                NavigationLink(destination: FavoritesView()) {
                    menuRow(
                        icon: "building.2.fill",
                        color: .orange,
                        label: "Albergues favoritos",
                        subtitle: "Tus albergues guardados"
                    )
                }
                .buttonStyle(.plain)

                Divider().padding(.leading, 64)

                NavigationLink(destination: AdoptionsView()) {
                    menuRow(
                        icon: "pawprint.fill",
                        color: .brown,
                        label: "Adoptar",
                        subtitle: "Perros disponibles"
                    )
                }
                .buttonStyle(.plain)
            }
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
        }
        .padding(.horizontal)
    }

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("Cuenta")

            VStack(spacing: 1) {
                menuRow(
                    icon: "bell.fill",
                    color: .blue,
                    label: "Notificaciones",
                    subtitle: "Próximamente",
                    comingSoon: true
                )

                Divider().padding(.leading, 64)

                NavigationLink(destination: SettingsView()) {
                    menuRow(
                        icon: "gearshape.fill",
                        color: Color(.systemGray),
                        label: "Ajustes",
                        subtitle: "Nombre, ciudad"
                    )
                }
                .buttonStyle(.plain)
            }
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
        }
        .padding(.horizontal)
    }

    private var signOutButton: some View {
        Button {
            Task { await auth.signOut() }
        } label: {
            HStack {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                Text("Cerrar sesión")
                    .fontWeight(.medium)
            }
            .foregroundStyle(.red)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
        }
        .padding(.horizontal)
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .padding(.leading, 4)
    }

    private func menuRow(
        icon: String,
        color: Color,
        label: String,
        subtitle: String,
        comingSoon: Bool = false
    ) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 34, height: 34)
                .background(color)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if comingSoon {
                Text("Pronto")
                    .font(.caption2.weight(.medium))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(.systemGray5))
                    .foregroundStyle(.secondary)
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

private struct AvatarCircleContent: View {
    let localData: Data?
    let avatarUrl: String?
    let initials: String

    var body: some View {
        ZStack {
            Circle()
                .fill(.white.opacity(0.25))
                .frame(width: 80, height: 80)
                .overlay(Circle().stroke(Color.white, lineWidth: 2))

            if let data = localData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 80, height: 80)
                    .clipShape(Circle())
            } else if let urlString = avatarUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 80, height: 80)
                            .clipShape(Circle())
                    default:
                        Text(initials).font(.title.bold()).foregroundStyle(.white)
                    }
                }
            } else {
                Text(initials).font(.title.bold()).foregroundStyle(.white)
            }
        }
    }
}
