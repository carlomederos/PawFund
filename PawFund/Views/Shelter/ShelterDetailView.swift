import SwiftUI
import MapKit
import CoreLocation
import Combine
import Supabase

// MARK: - ViewModel

@MainActor
final class ShelterDetailViewModel: ObservableObject {
    @Published var campaigns: [Campaign] = []
    @Published var dogs: [Dog] = []
    @Published var isFavorite = false
    @Published var coordinate: CLLocationCoordinate2D?
    @Published var isLoading = false

    let shelter: Shelter
    private var userId: UUID?

    init(shelter: Shelter) {
        self.shelter = shelter
    }

    func load() async {
        isLoading = true

        async let campaignsFetch = CampaignService.fetchByShelter(shelterId: shelter.id)
        async let dogsFetch = AdoptionService.fetchByShelter(shelterId: shelter.id)
        async let coordFetch = geocode()

        campaigns = (try? await campaignsFetch) ?? []
        dogs = (try? await dogsFetch) ?? []
        coordinate = await coordFetch

        if let session = try? await supabase.auth.session {
            userId = session.user.id
            isFavorite = (try? await FavoriteService.isFavorite(
                shelterId: shelter.id,
                userId: session.user.id
            )) ?? false
        }

        isLoading = false
    }

    func toggleFavorite() async {
        guard let uid = userId else { return }
        do {
            if isFavorite {
                try await FavoriteService.remove(shelterId: shelter.id, userId: uid)
            } else {
                try await FavoriteService.add(shelterId: shelter.id, userId: uid)
            }
            isFavorite.toggle()
        } catch { }
    }

    private func geocode() async -> CLLocationCoordinate2D? {
        let query = [shelter.address, shelter.city, shelter.state, "México"]
            .compactMap { $0 }
            .joined(separator: ", ")
        let geocoder = CLGeocoder()
        let placemarks = try? await geocoder.geocodeAddressString(query)
        return placemarks?.first?.location?.coordinate
    }
}

// MARK: - View

struct ShelterDetailView: View {
    @StateObject private var vm: ShelterDetailViewModel

    init(shelter: Shelter) {
        _vm = StateObject(wrappedValue: ShelterDetailViewModel(shelter: shelter))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                coverHeader
                infoCard
                    .padding(.horizontal, 16)
                    .padding(.top, -36)

                if !vm.campaigns.isEmpty {
                    campaignsSection
                        .padding(.top, 24)
                }

                if !vm.dogs.isEmpty {
                    dogsSection
                        .padding(.top, 24)
                }

                locationSection
                    .padding(.top, 24)

                contactSection
                    .padding(.top, 16)

                Color.clear.frame(height: 32)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await vm.toggleFavorite() }
                } label: {
                    Image(systemName: vm.isFavorite ? "heart.fill" : "heart")
                        .foregroundStyle(vm.isFavorite ? .red : .primary)
                }
            }
        }
        .task { await vm.load() }
    }

    // MARK: Cover

    private var coverHeader: some View {
        ZStack(alignment: .bottomLeading) {
            if let urlString = vm.shelter.coverPhotoUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                            .frame(maxWidth: .infinity).frame(height: 220).clipped()
                    default:
                        placeholderCover
                    }
                }
            } else {
                placeholderCover
            }

            LinearGradient(
                colors: [.clear, .black.opacity(0.4)],
                startPoint: .center,
                endPoint: .bottom
            )
            .frame(height: 220)
        }
        .frame(height: 220)
    }

    private var placeholderCover: some View {
        LinearGradient(
            colors: [.green.opacity(0.5), .green.opacity(0.8)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
        .frame(maxWidth: .infinity).frame(height: 220)
        .overlay {
            Image(systemName: "building.2.fill")
                .font(.system(size: 60))
                .foregroundStyle(.white.opacity(0.3))
        }
    }

    // MARK: Info card (floats over cover)

    private var infoCard: some View {
        HStack(spacing: 16) {
            shelterLogo
                .shadow(color: .black.opacity(0.12), radius: 8, y: 4)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(vm.shelter.name)
                        .font(.title3.bold())
                        .lineLimit(2)
                    if vm.shelter.verified {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                    }
                }
                Text("\(vm.shelter.city), \(vm.shelter.state)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if !vm.isLoading {
                    HStack(spacing: 12) {
                        statPill(value: "\(vm.campaigns.count)", label: "campañas")
                        statPill(value: "\(vm.dogs.count)", label: "en adopción")
                    }
                    .padding(.top, 4)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
    }

    private func statPill(value: String, label: String) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(.green)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    @ViewBuilder
    private var shelterLogo: some View {
        if let urlString = vm.shelter.logoUrl, let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                        .frame(width: 72, height: 72).clipShape(Circle())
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
                .frame(width: 72, height: 72)
                .overlay(Circle().strokeBorder(Color(.systemBackground), lineWidth: 3))
            Image(systemName: "pawprint.fill")
                .font(.system(size: 28))
                .foregroundStyle(.green)
        }
    }

    // MARK: Campaigns

    private var campaignsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "Campañas activas", icon: "megaphone.fill")
                .padding(.horizontal, 20)

            LazyVStack(spacing: 12) {
                ForEach(vm.campaigns) { campaign in
                    NavigationLink(destination: CampaignDetailView(campaign: campaign)) {
                        CompactCampaignRow(campaign: campaign)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: Dogs

    private var dogsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionHeader(title: "En adopción", icon: "pawprint.fill")
                Spacer()
                NavigationLink(destination: AdoptionsView()) {
                    Text("Ver todos")
                        .font(.subheadline)
                        .foregroundStyle(.green)
                }
            }
            .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(vm.dogs) { dog in
                        NavigationLink(destination: DogDetailView(dog: dog)) {
                            DogMiniCard(dog: dog)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: Location

    @ViewBuilder
    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionHeader(title: "Ubicación", icon: "map.fill")
                    .padding(.horizontal, 20)
                Spacer()
                if vm.coordinate != nil {
                    Button { openInMaps() } label: {
                        Label("Abrir en Mapas", systemImage: "arrow.triangle.turn.up.right.circle")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                    }
                    .buttonStyle(.borderless)
                    .padding(.trailing, 20)
                }
            }

            Group {
                if let coord = vm.coordinate {
                    Map(initialPosition: .region(MKCoordinateRegion(
                        center: coord,
                        span: MKCoordinateSpan(latitudeDelta: 0.014, longitudeDelta: 0.014)
                    ))) {
                        Marker(vm.shelter.name, coordinate: coord)
                    }
                    .frame(height: 190)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .allowsHitTesting(false)

                    Label(
                        vm.shelter.address ?? "\(vm.shelter.city), \(vm.shelter.state)",
                        systemImage: "mappin"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                } else if vm.isLoading {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.systemGray6))
                        .frame(height: 190)
                        .overlay { ProgressView() }
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(.systemGray6))
                            .frame(height: 190)
                        VStack(spacing: 8) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 36)).foregroundStyle(.green)
                            Text("\(vm.shelter.city), \(vm.shelter.state)")
                                .font(.subheadline.weight(.medium))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func openInMaps() {
        guard let coord = vm.coordinate else { return }
        let location = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        let item = MKMapItem(location: location, address: nil)
        item.name = vm.shelter.name
        item.openInMaps()
    }

    // MARK: Contact

    @ViewBuilder
    private var contactSection: some View {
        let hasContact = vm.shelter.phone != nil || vm.shelter.email != nil || vm.shelter.website != nil
        if hasContact {
            VStack(alignment: .leading, spacing: 12) {
                sectionHeader(title: "Contacto", icon: "info.circle.fill")
                    .padding(.horizontal, 20)

                VStack(spacing: 0) {
                    if let phone = vm.shelter.phone {
                        contactRow(icon: "phone.fill", text: phone, color: .green)
                    }
                    if let email = vm.shelter.email {
                        if vm.shelter.phone != nil { Divider().padding(.leading, 52) }
                        contactRow(icon: "envelope.fill", text: email, color: .blue)
                    }
                    if let website = vm.shelter.website {
                        if vm.shelter.phone != nil || vm.shelter.email != nil {
                            Divider().padding(.leading, 52)
                        }
                        contactRow(icon: "globe", text: website, color: .orange)
                    }
                }
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal, 16)
            }
        }
    }

    private func contactRow(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(color.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(color)
            }
            Text(text)
                .font(.subheadline)
                .lineLimit(1)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: Helpers

    private func sectionHeader(title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.headline)
    }
}

// MARK: - Compact campaign row

private struct CompactCampaignRow: View {
    let campaign: Campaign

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(typeColor.opacity(0.15))
                    .frame(width: 46, height: 46)
                Text(campaign.type.icon)
                    .font(.title3)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(campaign.title)
                        .font(.subheadline.bold())
                        .lineLimit(1)
                    if campaign.urgent {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
                if campaign.goalAmount != nil {
                    ProgressView(value: campaign.progress)
                        .tint(.green)
                    Text("\(Int(campaign.progress * 100))% · $\(campaign.currentAmount, format: .number) MXN")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
    }

    private var typeColor: Color {
        switch campaign.type {
        case .money:    return .green
        case .food:     return .orange
        case .wishlist: return .blue
        case .vet:      return .pink
        }
    }
}

// MARK: - Dog mini card (horizontal scroll)

private struct DogMiniCard: View {
    let dog: Dog

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Group {
                if let url = dog.firstPhotoUrl {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            placeholderPhoto
                        }
                    }
                } else {
                    placeholderPhoto
                }
            }
            .frame(width: 130, height: 130)
            .clipShape(RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 2) {
                Text(dog.name)
                    .font(.subheadline.bold())
                    .lineLimit(1)
                Text(dog.ageDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 8)
        }
        .frame(width: 130)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.07), radius: 8, y: 3)
    }

    private var placeholderPhoto: some View {
        LinearGradient(
            colors: [.orange.opacity(0.3), .orange.opacity(0.5)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
        .overlay {
            Image(systemName: "pawprint.fill")
                .font(.system(size: 32))
                .foregroundStyle(.white.opacity(0.6))
        }
    }
}
