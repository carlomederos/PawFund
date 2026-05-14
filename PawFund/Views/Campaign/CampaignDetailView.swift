import SwiftUI
import MapKit
import CoreLocation

struct CampaignDetailView: View {
    let campaign: Campaign
    @StateObject private var vm: CampaignDetailViewModel
    @State private var navigateToDonate = false

    init(campaign: Campaign) {
        self.campaign = campaign
        _vm = StateObject(wrappedValue: CampaignDetailViewModel(campaign: campaign))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                coverHeader
                contentStack
            }
            .padding(.bottom, 100)
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .safeAreaInset(edge: .bottom) { donateButton }
        .navigationDestination(isPresented: $navigateToDonate) {
            DonationView(campaign: campaign)
        }
        .task { await vm.load() }
    }

    // MARK: Cover

    @ViewBuilder
    private var coverHeader: some View {
        ZStack(alignment: .bottomLeading) {
            if let urlString = campaign.coverPhotoUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                            .frame(maxWidth: .infinity).frame(height: 260).clipped()
                    default:
                        placeholderCover
                    }
                }
            } else {
                placeholderCover
            }

            LinearGradient(
                colors: [.clear, .black.opacity(0.55)],
                startPoint: .center,
                endPoint: .bottom
            )
            .frame(height: 260)

            HStack(spacing: 8) {
                if campaign.urgent {
                    Label("Urgente", systemImage: "exclamationmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(.red).foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                Text(campaign.type.icon + " " + campaign.type.label)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
            }
            .padding(16)
        }
    }

    private var placeholderCover: some View {
        LinearGradient(
            colors: [.green.opacity(0.4), .green.opacity(0.7)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .frame(maxWidth: .infinity)
        .frame(height: 260)
        .overlay {
            Image(systemName: "pawprint.fill")
                .font(.system(size: 70))
                .foregroundStyle(.white.opacity(0.35))
        }
    }

    // MARK: Content

    @ViewBuilder
    private var contentStack: some View {
        VStack(alignment: .leading, spacing: 0) {
            titleSection
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(Color(.systemBackground))

            if campaign.goalAmount != nil {
                progressSection
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color(.systemBackground))
            }

            if let desc = campaign.description, !desc.isEmpty {
                descriptionSection(desc)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color(.systemBackground))
                    .padding(.top, 12)
            }

            shelterSection
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(Color(.systemBackground))
                .padding(.top, 12)

            locationSection
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(Color(.systemBackground))
                .padding(.top, 12)

            if !vm.updates.isEmpty {
                updatesSection
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color(.systemBackground))
                    .padding(.top, 12)
            }
        }
    }

    private var titleSection: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(campaign.title)
                .font(.title2.bold())
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            if let days = campaign.daysRemaining {
                VStack(spacing: 2) {
                    Text("\(days)")
                        .font(.title3.bold())
                        .foregroundStyle(.green)
                    Text("días")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(minWidth: 44)
            }
        }
    }

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Divider()
            ProgressView(value: campaign.progress)
                .tint(.green)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("$\(campaign.currentAmount, format: .number)")
                        .font(.headline)
                    Text("recaudados")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if let goal = campaign.goalAmount {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("$\(goal, format: .number)")
                            .font(.headline)
                        Text("meta")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Text("\(Int(campaign.progress * 100))% completado")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.green)
        }
    }

    private func descriptionSection(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Descripción", systemImage: "text.alignleft")
                .font(.headline)
            Text(text)
                .font(.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var shelterSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Albergue", systemImage: "building.2.fill")
                .font(.headline)

            if vm.isLoading && vm.shelter == nil {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.systemGray6))
                    .frame(height: 80)
                    .redacted(reason: .placeholder)
            } else if let shelter = vm.shelter {
                NavigationLink(destination: ShelterDetailView(shelter: shelter)) {
                    HStack(spacing: 12) {
                        shelterLogo(shelter)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 4) {
                                Text(shelter.name).font(.subheadline.bold())
                                if shelter.verified {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.caption).foregroundStyle(.green)
                                }
                            }
                            Text("\(shelter.city), \(shelter.state)")
                                .font(.caption).foregroundStyle(.secondary)
                            if let phone = shelter.phone {
                                Label(phone, systemImage: "phone")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(14)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func shelterLogo(_ shelter: Shelter) -> some View {
        if let urlString = shelter.logoUrl, let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                        .frame(width: 52, height: 52).clipShape(Circle())
                default:
                    defaultShelterIcon
                }
            }
        } else {
            defaultShelterIcon
        }
    }

    private var defaultShelterIcon: some View {
        ZStack {
            Circle().fill(Color.green.opacity(0.15)).frame(width: 52, height: 52)
            Image(systemName: "pawprint.fill").foregroundStyle(.green)
        }
    }

    @ViewBuilder
    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Ubicación", systemImage: "map.fill")
                    .font(.headline)
                Spacer()
                if vm.shelterCoordinate != nil {
                    Button { openInMaps() } label: {
                        Label("Abrir en Mapas", systemImage: "arrow.triangle.turn.up.right.circle")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                    }
                    .buttonStyle(.borderless)
                }
            }

            if let coord = vm.shelterCoordinate, let shelter = vm.shelter {
                Map(initialPosition: .region(MKCoordinateRegion(
                    center: coord,
                    span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
                ))) {
                    Marker(shelter.name, coordinate: coord)
                }
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .allowsHitTesting(false)

                Label(shelter.address ?? "\(shelter.city), \(shelter.state)", systemImage: "mappin")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if vm.isLoading {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.systemGray6))
                    .frame(height: 180)
                    .overlay { ProgressView() }
            } else if let shelter = vm.shelter {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(.systemGray6))
                        .frame(height: 180)
                    VStack(spacing: 8) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(.green)
                        Text("\(shelter.city), \(shelter.state)")
                            .font(.subheadline.weight(.medium))
                    }
                }
            }
        }
    }

    private func openInMaps() {
        guard let coord = vm.shelterCoordinate, let shelter = vm.shelter else { return }
        let location = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        let item = MKMapItem(location: location, address: nil)
        item.name = shelter.name
        item.openInMaps()
    }

    private var updatesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Actualizaciones (\(vm.updates.count))", systemImage: "newspaper.fill")
                .font(.headline)
            ForEach(vm.updates) { update in
                UpdateCard(update: update)
            }
        }
    }

    // MARK: Sticky donate button

    private var donateButton: some View {
        Button {
            navigateToDonate = true
        } label: {
            Text("Donar ahora")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Color.green)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }
}

// MARK: UpdateCard

private struct UpdateCard: View {
    let update: CampaignUpdate

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(update.createdAt.formatted(date: .long, time: .omitted))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(update.content)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)

            if let urlString = update.photoUrl, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                            .frame(maxWidth: .infinity).frame(height: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    default:
                        EmptyView()
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
