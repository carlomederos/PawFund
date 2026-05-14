import SwiftUI
import Supabase

struct FavoritesView: View {
    @State private var favorites: [FavoriteWithShelter] = []
    @State private var isLoading = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                } else if favorites.isEmpty {
                    ContentUnavailableView(
                        "Sin favoritos aún",
                        systemImage: "building.2",
                        description: Text("Guarda albergues desde las campañas para verlos aquí.")
                    )
                    .padding(.top, 60)
                } else {
                    ForEach(favorites) { fav in
                        NavigationLink(destination: ShelterDetailView(shelter: fav.shelters)) {
                            ShelterFavoriteCard(
                                favorite: fav,
                                onRemove: { await removeFavorite(fav) }
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Favoritos")
        .navigationBarTitleDisplayMode(.large)
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        isLoading = true
        guard let session = try? await supabase.auth.session else {
            isLoading = false
            return
        }
        favorites = (try? await FavoriteService.fetchAll(userId: session.user.id)) ?? []
        isLoading = false
    }

    private func removeFavorite(_ fav: FavoriteWithShelter) async {
        guard let session = try? await supabase.auth.session else { return }
        try? await FavoriteService.remove(shelterId: fav.shelterId, userId: session.user.id)
        favorites.removeAll { $0.id == fav.id }
    }
}

private struct ShelterFavoriteCard: View {
    let favorite: FavoriteWithShelter
    let onRemove: () async -> Void

    private var shelter: Shelter { favorite.shelters }

    var body: some View {
        HStack(spacing: 14) {
            shelterLogo

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(shelter.name)
                        .font(.headline)
                        .lineLimit(1)
                    if shelter.verified {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }
                Text("\(shelter.city), \(shelter.state)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                Task { await onRemove() }
            } label: {
                Image(systemName: "heart.fill")
                    .font(.title3)
                    .foregroundStyle(.green)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
    }

    @ViewBuilder
    private var shelterLogo: some View {
        if let urlString = shelter.logoUrl, let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 48)
                        .clipShape(Circle())
                default:
                    defaultLogoCircle
                }
            }
        } else {
            defaultLogoCircle
        }
    }

    private var defaultLogoCircle: some View {
        ZStack {
            Circle()
                .fill(Color.green.opacity(0.15))
                .frame(width: 48, height: 48)
            Image(systemName: "pawprint.fill")
                .foregroundStyle(.green)
                .font(.system(size: 20))
        }
    }
}
