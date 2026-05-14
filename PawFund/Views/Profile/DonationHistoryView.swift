import SwiftUI

struct DonationHistoryView: View {
    @StateObject private var vm = DonationHistoryViewModel()

    private var totalAmount: Decimal {
        vm.donations.reduce(0) { $0 + $1.amount }
    }

    private var formattedTotal: String {
        "$\(totalAmount.formatted()) MXN"
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if !vm.donations.isEmpty {
                    summaryHeader
                }

                if vm.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                } else if vm.donations.isEmpty {
                    ContentUnavailableView(
                        "Sin donaciones aún",
                        systemImage: "heart",
                        description: Text("Tus donaciones aparecerán aquí.")
                    )
                    .padding(.top, 60)
                } else {
                    ForEach(vm.donations) { donation in
                        DonationCard(donation: donation)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Mis donaciones")
        .navigationBarTitleDisplayMode(.large)
        .task { await vm.load() }
        .refreshable { await vm.load() }
    }

    private var summaryHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Total donado")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(formattedTotal)
                    .font(.title2.bold())
                    .foregroundStyle(.green)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("Donaciones")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(vm.donations.count)")
                    .font(.title2.bold())
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
    }
}

private struct DonationCard: View {
    let donation: DonationWithCampaign

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy"
        return f
    }()

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(typeColor.opacity(0.15))
                    .frame(width: 48, height: 48)
                Text(donation.campaigns.type.icon)
                    .font(.title3)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(donation.campaigns.title)
                    .font(.subheadline.bold())
                    .lineLimit(1)
                Text(Self.dateFormatter.string(from: donation.createdAt))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text("$\(donation.amount.formatted())")
                    .font(.subheadline.bold())
                    .foregroundStyle(.green)
                statusBadge
            }
        }
        .padding(14)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
    }

    private var statusBadge: some View {
        Text(statusLabel)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(statusColor.opacity(0.15))
            .foregroundStyle(statusColor)
            .clipShape(Capsule())
    }

    private var statusLabel: String {
        switch donation.status {
        case .pending:   return "Pendiente"
        case .confirmed: return "Confirmada"
        case .failed:    return "Fallida"
        case .refunded:  return "Reembolsada"
        }
    }

    private var statusColor: Color {
        switch donation.status {
        case .pending:   return .orange
        case .confirmed: return .green
        case .failed:    return .red
        case .refunded:  return .gray
        }
    }

    private var typeColor: Color {
        switch donation.campaigns.type {
        case .money:    return .green
        case .food:     return .orange
        case .wishlist: return .blue
        case .vet:      return .pink
        }
    }
}
