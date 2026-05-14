import SwiftUI
import Supabase

struct DonationView: View {
    @StateObject private var vm: DonationViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showSuccess = false
    @State private var isFavorite = false
    @State private var userId: UUID?

    init(campaign: Campaign) {
        _vm = StateObject(wrappedValue: DonationViewModel(campaign: campaign))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                campaignHeader
                amountSection
                messageSection
                anonymousToggle

                if let error = vm.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                }
            }
            .padding(.bottom, 120)
        }
        .navigationTitle("Donar")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await toggleFavorite() }
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .foregroundStyle(isFavorite ? .red : .primary)
                }
            }
        }
        .safeAreaInset(edge: .bottom) { donateButton }
        .sheet(isPresented: $showSuccess) { successSheet }
        .onChange(of: vm.didSucceed) { _, newVal in
            if newVal { showSuccess = true }
        }
        .task { await loadFavoriteState() }
    }

    private func loadFavoriteState() async {
        guard let session = try? await supabase.auth.session else { return }
        userId = session.user.id
        isFavorite = (try? await FavoriteService.isFavorite(
            shelterId: vm.campaign.shelterId,
            userId: session.user.id
        )) ?? false
    }

    private func toggleFavorite() async {
        guard let uid = userId else { return }
        do {
            if isFavorite {
                try await FavoriteService.remove(shelterId: vm.campaign.shelterId, userId: uid)
            } else {
                try await FavoriteService.add(shelterId: vm.campaign.shelterId, userId: uid)
            }
            isFavorite.toggle()
        } catch { }
    }

    // ─── Resumen de la campaña ───────────────────────────────
    private var campaignHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(vm.campaign.type.icon + " " + vm.campaign.type.label)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.12))
                    .foregroundStyle(.green)
                    .clipShape(Capsule())

                if vm.campaign.urgent {
                    Label("Urgente", systemImage: "exclamationmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.red)
                }
            }

            Text(vm.campaign.title)
                .font(.title3.bold())

            if vm.campaign.goalAmount != nil {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: vm.campaign.progress)
                        .tint(.green)
                    Text("$\(vm.campaign.currentAmount.formatted()) de $\(vm.campaign.goalAmount!.formatted()) MXN")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
        .padding(.top, 8)
    }

    // ─── Selector de monto ───────────────────────────────────
    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("¿Cuánto quieres donar?")
                .font(.headline)
                .padding(.horizontal)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(vm.presets, id: \.self) { preset in
                    presetButton(amount: preset)
                }
                customButton
            }
            .padding(.horizontal)

            if vm.useCustom {
                HStack {
                    Text("$")
                        .foregroundStyle(.secondary)
                    TextField("Monto personalizado", text: $vm.customAmountText)
                        .keyboardType(.decimalPad)
                }
                .pawFundField()
                .padding(.horizontal)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: vm.useCustom)
    }

    @ViewBuilder
    private func presetButton(amount: Decimal) -> some View {
        let selected = !vm.useCustom && vm.selectedPreset == amount
        Button {
            vm.useCustom = false
            vm.selectedPreset = amount
        } label: {
            Text("$\(amount.formatted())")
                .font(.title3.bold())
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(selected ? Color.green : Color(.systemGray6))
                .foregroundStyle(selected ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private var customButton: some View {
        Button {
            vm.useCustom = true
            vm.selectedPreset = nil
        } label: {
            Text("Otro monto")
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(vm.useCustom ? Color.green : Color(.systemGray6))
                .foregroundStyle(vm.useCustom ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    // ─── Mensaje opcional ────────────────────────────────────
    private var messageSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Mensaje para el albergue")
                .font(.headline)
            Text("Opcional")
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField("Ej: ¡Ánimo, los apoyamos! 🐾", text: $vm.message, axis: .vertical)
                .lineLimit(3...5)
                .pawFundField()
        }
        .padding(.horizontal)
    }

    // ─── Toggle anónimo ──────────────────────────────────────
    private var anonymousToggle: some View {
        Toggle(isOn: $vm.isAnonymous) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Donar de forma anónima")
                    .font(.subheadline.weight(.medium))
                Text("Tu nombre no se mostrará públicamente")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .tint(.green)
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal)
    }

    // ─── Botón donar (sticky) ────────────────────────────────
    private var donateButton: some View {
        VStack(spacing: 6) {
            Button {
                Task { await vm.donate() }
            } label: {
                Group {
                    if vm.isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text(vm.donateLabel)
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(vm.canDonate ? Color.green : Color.green.opacity(0.4))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .disabled(!vm.canDonate || vm.isLoading)

            HStack(spacing: 4) {
                Image(systemName: "lock.fill")
                Text("Pago seguro · Próximamente Stripe")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.regularMaterial)
    }

    // ─── Sheet de éxito ──────────────────────────────────────
    private var successSheet: some View {
        VStack(spacing: 20) {
            Spacer()
            Text("🐾")
                .font(.system(size: 72))
            Text("¡Gracias!")
                .font(.largeTitle.bold())
            Text("Tu donación de **$\(vm.effectiveAmount?.formatted() ?? "") MXN** fue registrada.\nEl albergue recibirá una notificación.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button("Volver al inicio") {
                showSuccess = false
                dismiss()
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Color.green)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal)
            .padding(.bottom)
        }
        .presentationDetents([.medium])
    }
}
