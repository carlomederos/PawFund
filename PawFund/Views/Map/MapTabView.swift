import SwiftUI
import MapKit
import CoreLocation
import Combine

// MARK: - View

struct MapTabView: View {
    @StateObject private var vm = MapViewModel()
    @State private var selectedAnnotation: ShelterAnnotation?
    @State private var position: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 20.6597, longitude: -103.3496),
            span: MKCoordinateSpan(latitudeDelta: 1.2, longitudeDelta: 1.2)
        )
    )

    var body: some View {
        ZStack(alignment: .bottom) {
            mapLayer
            calloutOverlay
        }
        .overlay(alignment: .center) { loadingOverlay }
        .navigationTitle("Mapa")
        .navigationBarTitleDisplayMode(.inline)
        .task { await vm.load() }
    }

    private var mapLayer: some View {
        Map(position: $position) {
            ForEach(vm.annotations) { annotation in
                Annotation(annotation.shelter.name, coordinate: annotation.coordinate, anchor: .bottom) {
                    ShelterMapPin(isSelected: selectedAnnotation?.id == annotation.id)
                        .onTapGesture { selectAnnotation(annotation) }
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic))
        .ignoresSafeArea(edges: .top)
        .onTapGesture { withAnimation { selectedAnnotation = nil } }
    }

    @ViewBuilder
    private var calloutOverlay: some View {
        if let annotation = selectedAnnotation {
            ShelterCalloutCard(
                shelter: annotation.shelter,
                onDismiss: { withAnimation { selectedAnnotation = nil } }
            )
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }

    @ViewBuilder
    private var loadingOverlay: some View {
        if vm.isLoading {
            VStack(spacing: 10) {
                ProgressView()
                Text("Cargando albergues…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        } else if vm.annotations.isEmpty && !vm.isLoading {
            ContentUnavailableView(
                "Sin albergues en el mapa",
                systemImage: "map",
                description: Text("No se encontraron albergues verificados cerca.")
            )
        }
    }

    private func selectAnnotation(_ annotation: ShelterAnnotation) {
        withAnimation(.spring(response: 0.35)) {
            selectedAnnotation = annotation
            position = .region(MKCoordinateRegion(
                center: annotation.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.06, longitudeDelta: 0.06)
            ))
        }
    }
}

// MARK: - ViewModel

@MainActor
final class MapViewModel: ObservableObject {
    @Published var annotations: [ShelterAnnotation] = []
    @Published var isLoading = false

    func load() async {
        isLoading = true
        let shelters = (try? await ShelterService.fetchVerified()) ?? []
        var result: [ShelterAnnotation] = []

        for shelter in shelters {
            let query = [shelter.address, shelter.city, shelter.state, "México"]
                .compactMap { $0 }
                .joined(separator: ", ")
            if let coord = await geocode(query) {
                result.append(ShelterAnnotation(shelter: shelter, coordinate: coord))
            }
        }

        annotations = result
        isLoading = false
    }

    private func geocode(_ address: String) async -> CLLocationCoordinate2D? {
        let geocoder = CLGeocoder()
        let placemarks = try? await geocoder.geocodeAddressString(address)
        return placemarks?.first?.location?.coordinate
    }
}

// MARK: - Annotation model

struct ShelterAnnotation: Identifiable {
    let id: UUID
    let shelter: Shelter
    let coordinate: CLLocationCoordinate2D

    init(shelter: Shelter, coordinate: CLLocationCoordinate2D) {
        self.id = shelter.id
        self.shelter = shelter
        self.coordinate = coordinate
    }
}

// MARK: - Pin view

private struct ShelterMapPin: View {
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(isSelected ? Color.green : Color.white)
                    .frame(width: 46, height: 46)
                    .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 21))
                    .foregroundStyle(isSelected ? .white : .green)
            }
            Image(systemName: "arrowtriangle.down.fill")
                .font(.system(size: 10))
                .foregroundStyle(isSelected ? Color.green : Color.white)
                .offset(y: -2)
        }
        .animation(.spring(response: 0.3), value: isSelected)
    }
}

// MARK: - Callout card

private struct ShelterCalloutCard: View {
    let shelter: Shelter
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            shelterLogo

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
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
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let phone = shelter.phone {
                    Label(phone, systemImage: "phone")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            VStack(spacing: 8) {
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)

                NavigationLink(destination: ShelterDetailView(shelter: shelter)) {
                    Text("Ver")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.green)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.12), radius: 16, y: 4)
    }

    @ViewBuilder
    private var shelterLogo: some View {
        if let urlString = shelter.logoUrl, let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                        .frame(width: 52, height: 52).clipShape(Circle())
                default:
                    defaultIcon
                }
            }
        } else {
            defaultIcon
        }
    }

    private var defaultIcon: some View {
        ZStack {
            Circle()
                .fill(Color.green.opacity(0.15))
                .frame(width: 52, height: 52)
            Image(systemName: "pawprint.fill")
                .foregroundStyle(.green)
                .font(.title3)
        }
    }
}
