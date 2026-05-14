import SwiftUI
import Combine

// MARK: - ViewModel

@MainActor
final class AdoptionsViewModel: ObservableObject {
    @Published var dogs: [Dog] = []
    @Published var isLoading = false

    func load() async {
        isLoading = true
        dogs = (try? await AdoptionService.fetchAvailable()) ?? []
        isLoading = false
    }
}

// MARK: - View

struct AdoptionsView: View {
    @StateObject private var vm = AdoptionsViewModel()

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            if vm.isLoading {
                loadingGrid
            } else if vm.dogs.isEmpty {
                ContentUnavailableView(
                    "Sin perros disponibles",
                    systemImage: "pawprint.circle",
                    description: Text("Los albergues aún no han publicado perros en adopción.")
                )
                .padding(.top, 60)
            } else {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(vm.dogs) { dog in
                        NavigationLink(destination: DogDetailView(dog: dog)) {
                            DogCard(dog: dog)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Adoptar")
        .navigationBarTitleDisplayMode(.large)
        .task { await vm.load() }
        .refreshable { await vm.load() }
    }

    private var loadingGrid: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            ForEach(0..<6, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.systemGray5))
                    .frame(height: 220)
                    .redacted(reason: .placeholder)
            }
        }
        .padding(16)
    }
}

// MARK: - Dog card

struct DogCard: View {
    let dog: Dog

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            photoView
                .frame(height: 160)
                .clipped()

            VStack(alignment: .leading, spacing: 6) {
                Text(dog.name)
                    .font(.subheadline.bold())
                    .lineLimit(1)

                Text("\(dog.breedDisplay) · \(dog.ageDescription)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                if let tag = dog.personality.first {
                    PersonalityChip(label: Dog.personalityLabel(tag))
                }
            }
            .padding(12)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.07), radius: 8, y: 3)
    }

    @ViewBuilder
    private var photoView: some View {
        if let url = dog.firstPhotoUrl {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    dogPlaceholder
                }
            }
        } else {
            dogPlaceholder
        }
    }

    private var dogPlaceholder: some View {
        LinearGradient(
            colors: [.orange.opacity(0.3), .orange.opacity(0.6)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay {
            Image(systemName: "pawprint.fill")
                .font(.system(size: 36))
                .foregroundStyle(.white.opacity(0.6))
        }
    }
}

// MARK: - Personality chip (shared)

struct PersonalityChip: View {
    let label: String

    var body: some View {
        Text(label)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.orange.opacity(0.15))
            .foregroundStyle(.orange)
            .clipShape(Capsule())
    }
}
