//
//  ContentView.swift
//  PawFund
//
//  Created by Carlo Mederos on 11/05/26.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var auth: AuthViewModel

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Inicio", systemImage: "house.fill") }

            NavigationStack {
                MapTabView()
            }
            .tabItem { Label("Mapa", systemImage: "map.fill") }

            NavigationStack {
                DonationHistoryView()
            }
            .tabItem { Label("Mis apoyos", systemImage: "heart.fill") }

            ProfileView(auth: auth)
                .tabItem { Label("Perfil", systemImage: "person.fill") }
        }
        .tint(.green)
    }
}

// ─────────────────────────────────────────
// MARK: Home
// ─────────────────────────────────────────
struct HomeView: View {
    @State private var vm = HomeViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    FilterChipsView(selected: $vm.selectedFilter) { type in
                        Task { await vm.applyFilter(type) }
                    }

                    if vm.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 200)
                    } else if let error = vm.errorMessage {
                        ContentUnavailableView(error, systemImage: "exclamationmark.triangle")
                    } else if vm.campaigns.isEmpty {
                        ContentUnavailableView(
                            "No hay campañas activas",
                            systemImage: "pawprint",
                            description: Text("Vuelve pronto — los albergues pronto publicarán sus campañas.")
                        )
                    } else {
                        LazyVStack(spacing: 16) {
                            ForEach(vm.campaigns) { campaign in
                                NavigationLink(destination: CampaignDetailView(campaign: campaign)) {
                                    CampaignCard(campaign: campaign)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("PawFund 🐾")
            .navigationSubtitle("Apoya albergues cerca de ti")
            .task { await vm.loadCampaigns() }
            .refreshable { await vm.loadCampaigns() }
        }
    }
}

// ─────────────────────────────────────────
// MARK: Filter chips
// ─────────────────────────────────────────
struct FilterChipsView: View {
    @Binding var selected: DonationType?
    let onSelect: (DonationType?) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                chip(label: "Todo", icon: "sparkles", type: nil)
                ForEach(DonationType.allCases, id: \.self) { type in
                    chip(label: type.label, icon: nil, type: type)
                }
            }
            .padding(.horizontal)
        }
    }

    @ViewBuilder
    private func chip(label: String, icon: String?, type: DonationType?) -> some View {
        let isActive = selected == type
        Button {
            onSelect(type)
        } label: {
            HStack(spacing: 4) {
                if let icon { Image(systemName: icon).font(.caption) }
                Text(label)
                    .font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isActive ? Color.green : Color(.systemGray6))
            .foregroundStyle(isActive ? .white : .primary)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// ─────────────────────────────────────────
// MARK: Campaign card
// ─────────────────────────────────────────
struct CampaignCard: View {
    let campaign: Campaign

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Foto de portada
            ZStack(alignment: .topLeading) {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .frame(height: 160)
                    .overlay {
                        Image(systemName: "pawprint.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.tertiary)
                    }

                if campaign.urgent {
                    Label("Urgente", systemImage: "exclamationmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.red)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                        .padding(10)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                // Tipo + título
                HStack {
                    Text(campaign.type.icon + " " + campaign.type.label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    if let days = campaign.daysRemaining {
                        Text("\(days) días")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(campaign.title)
                    .font(.headline)
                    .lineLimit(2)

                // Barra de progreso
                if campaign.goalAmount != nil {
                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(value: campaign.progress)
                            .tint(.green)
                        HStack {
                            Text("$\(campaign.currentAmount, format: .number) MXN recaudados")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(Int(campaign.progress * 100))%")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.green)
                        }
                    }
                }
            }
            .padding(14)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.07), radius: 8, y: 4)
    }
}

#Preview {
    let auth = AuthViewModel()
    ContentView()
        .environmentObject(auth)
}
