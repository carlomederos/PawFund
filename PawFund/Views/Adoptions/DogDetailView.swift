import SwiftUI

struct DogDetailView: View {
    let dog: Dog
    @State private var shelter: Shelter?
    @State private var photoIndex = 0
    @State private var showAdoptSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                photoSection
                infoSection
            }
            .padding(.bottom, 100)
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { adoptButton }
        .sheet(isPresented: $showAdoptSheet) { adoptSheet }
        .task { shelter = try? await ShelterService.fetch(id: dog.shelterId) }
    }

    // MARK: Photos

    @ViewBuilder
    private var photoSection: some View {
        if dog.photos.isEmpty {
            dogPlaceholder.frame(height: 300)
        } else {
            TabView(selection: $photoIndex) {
                ForEach(dog.photos.indices, id: \.self) { i in
                    if let url = URL(string: dog.photos[i]) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable().scaledToFill()
                                    .frame(maxWidth: .infinity).frame(height: 300).clipped()
                            default:
                                dogPlaceholder.frame(height: 300)
                            }
                        }
                        .tag(i)
                    }
                }
            }
            .frame(height: 300)
            .tabViewStyle(.page(indexDisplayMode: dog.photos.count > 1 ? .always : .never))
        }
    }

    private var dogPlaceholder: some View {
        LinearGradient(
            colors: [.orange.opacity(0.35), .orange.opacity(0.65)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
        .frame(maxWidth: .infinity)
        .overlay {
            Image(systemName: "pawprint.fill")
                .font(.system(size: 70))
                .foregroundStyle(.white.opacity(0.4))
        }
    }

    // MARK: Info

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerCard
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(Color(.systemBackground))

            if !dog.personality.isEmpty {
                personalityCard
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color(.systemBackground))
                    .padding(.top, 12)
            }

            shelterCard
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(Color(.systemBackground))
                .padding(.top, 12)
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(dog.name)
                .font(.title.bold())

            HStack(spacing: 16) {
                Label(dog.breedDisplay, systemImage: "dog.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Label(dog.ageDescription, systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var personalityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Personalidad", systemImage: "heart.text.square.fill")
                .font(.headline)
            FlowLayout(spacing: 8) {
                ForEach(dog.personality, id: \.self) { tag in
                    PersonalityChip(label: Dog.personalityLabel(tag))
                }
            }
        }
    }

    @ViewBuilder
    private var shelterCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Albergue", systemImage: "building.2.fill")
                .font(.headline)

            if let s = shelter {
                HStack(spacing: 12) {
                    shelterLogo(s)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 4) {
                            Text(s.name).font(.subheadline.bold())
                            if s.verified {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.caption).foregroundStyle(.green)
                            }
                        }
                        Text("\(s.city), \(s.state)")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(14)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            } else {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.systemGray6)).frame(height: 72)
                    .redacted(reason: .placeholder)
            }
        }
    }

    @ViewBuilder
    private func shelterLogo(_ s: Shelter) -> some View {
        if let urlStr = s.logoUrl, let url = URL(string: urlStr) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                        .frame(width: 48, height: 48).clipShape(Circle())
                default: defaultShelterIcon
                }
            }
        } else { defaultShelterIcon }
    }

    private var defaultShelterIcon: some View {
        ZStack {
            Circle().fill(Color.green.opacity(0.15)).frame(width: 48, height: 48)
            Image(systemName: "pawprint.fill").foregroundStyle(.green)
        }
    }

    // MARK: Adopt button

    private var adoptButton: some View {
        Button { showAdoptSheet = true } label: {
            Text("Solicitar adopción")
                .font(.headline).foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Color.orange)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    // MARK: Adopt sheet

    private var adoptSheet: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "pawprint.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(.orange)

            VStack(spacing: 8) {
                Text("¡Gracias por tu interés!")
                    .font(.title2.bold())
                Text("Hemos enviado tu solicitud al albergue.\nEn breve se pondrán en contacto contigo para conocer a \(dog.name).")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button {
                showAdoptSheet = false
            } label: {
                Text("Entendido")
                    .font(.headline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Color.orange)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, 32)
            }

            Spacer()
        }
        .presentationDetents([.medium])
    }
}

// MARK: - FlowLayout (wrap chips)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        return CGSize(
            width: proposal.width ?? 0,
            height: rows.map { $0.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0 }.reduce(0, +) + CGFloat(max(0, rows.count - 1)) * spacing
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            let h = row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
            for view in row {
                let size = view.sizeThatFits(.unspecified)
                view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += h + spacing
        }
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [[LayoutSubview]] {
        let maxWidth = proposal.width ?? 0
        var rows: [[LayoutSubview]] = [[]]
        var rowWidth: CGFloat = 0
        for view in subviews {
            let w = view.sizeThatFits(.unspecified).width
            if rowWidth + w > maxWidth && !rows[rows.count - 1].isEmpty {
                rows.append([])
                rowWidth = 0
            }
            rows[rows.count - 1].append(view)
            rowWidth += w + spacing
        }
        return rows
    }
}
