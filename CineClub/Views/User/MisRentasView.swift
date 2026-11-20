//
//  MisRentasView.swift
//  CineClub
//

import SwiftUI

struct MisRentasView: View {
    @ObservedObject var viewModel: MisRentasViewModel
    @AppStorage("userId") private var userId: Int = 0

    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    @Namespace private var segmentNamespace
    @State private var selectedRentaForDetail: Renta?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    headerBar
                    estadoSegmentedControl
                    rentasListContent
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .refreshable {
                await viewModel.fetchRentas(userId: userId, estado: viewModel.selectedEstado)
            }
        }
        .sheet(item: $selectedRentaForDetail) { renta in
            RentaDetailSheet(renta: renta)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
                .preferredColorScheme(.dark)
        }
        .task {
            await viewModel.fetchRentas(userId: userId, estado: viewModel.selectedEstado)
        }
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        HStack(spacing: 14) {
            Button(action: onOpenDrawer) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 32, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Abrir menú lateral")

            VStack(alignment: .leading, spacing: 2) {
                Text("HISTORIAL Y SEGUIMIENTO")
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted)

                Text("Mis Rentas")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(Theme.textPrimary)
            }

            Spacer()

            Button(action: onTapProfile) {
                AvatarBadgeView(fullName: userName, size: 44)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Custom Segmented Control

    private var estadoSegmentedControl: some View {
        HStack(spacing: 4) {
            ForEach(RentaEstado.allCases) { estado in
                let isSelected = viewModel.selectedEstado == estado

                Button {
                    guard viewModel.selectedEstado != estado else { return }
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        viewModel.selectedEstado = estado
                    }
                    Task {
                        await viewModel.fetchRentas(userId: userId, estado: estado)
                    }
                } label: {
                    Text(estado.segmentTitle)
                        .font(.system(size: 15, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? .white : Theme.textMuted)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color(hex: "#2B2B2E"))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(Color.white.opacity(0.06), lineWidth: 1)
                                    )
                                    .matchedGeometryEffect(id: "rentaSegment", in: segmentNamespace)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(hex: "#19191B"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }

    // MARK: - Content

    @ViewBuilder
    private var rentasListContent: some View {
        let items = viewModel.filteredRentas

        if viewModel.isLoading && items.isEmpty {
            VStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { _ in
                    skeletonCard
                }
            }
        } else if let errorMessage = viewModel.errorMessage, items.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 34))
                    .foregroundStyle(Theme.statusRed)

                Text("No se pudieron cargar tus rentas")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text(errorMessage)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)

                Button("Reintentar") {
                    Task {
                        await viewModel.fetchRentas(userId: userId, estado: viewModel.selectedEstado)
                    }
                }
                .buttonStyle(CineClubPrimaryButtonStyle())
                .frame(maxWidth: 200)
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
        } else if items.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: emptyIcon(for: viewModel.selectedEstado))
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(Theme.textMuted)

                Text(emptyTitle(for: viewModel.selectedEstado))
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text(emptySubtitle(for: viewModel.selectedEstado))
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 56)
        } else {
            LazyVStack(spacing: 14) {
                ForEach(items) { renta in
                    Button {
                        selectedRentaForDetail = renta
                    } label: {
                        RentaCardView(renta: renta)
                    }
                    .buttonStyle(.plain)
                }
            }
            .overlay(alignment: .top) {
                if viewModel.isLoading {
                    ProgressView()
                        .tint(Theme.accentRed)
                        .padding(8)
                        .background(Circle().fill(Theme.surface.opacity(0.92)))
                }
            }
        }
    }

    private var skeletonCard: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.surfaceElevated)
                .frame(width: 72, height: 102)

            VStack(alignment: .leading, spacing: 10) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(height: 18)
                    .frame(maxWidth: 160)

                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(height: 14)
                    .frame(maxWidth: 190)

                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(height: 14)
                    .frame(maxWidth: 110)
            }

            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }

    private func emptyIcon(for estado: RentaEstado) -> String {
        switch estado {
        case .activa: return "film"
        case .vencida: return "checkmark.seal"
        case .devuelta: return "clock.arrow.circlepath"
        }
    }

    private func emptyTitle(for estado: RentaEstado) -> String {
        switch estado {
        case .activa: return "Sin rentas activas"
        case .vencida: return "¡Todo al día!"
        case .devuelta: return "Aún sin devoluciones"
        }
    }

    private func emptySubtitle(for estado: RentaEstado) -> String {
        switch estado {
        case .activa: return "Cuando rentes una película en mostrador aparecerá aquí con su fecha de entrega."
        case .vencida: return "No tienes rentas vencidas ni recargos pendientes."
        case .devuelta: return "Aquí se guardará tu historial de películas devueltas."
        }
    }
}

// MARK: - Rental Card

private struct RentaCardView: View {
    let renta: Renta

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            // Poster Thumbnail
            AsyncImage(url: renta.resolvedPosterURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                case .empty:
                    posterFallback(showSpinner: renta.resolvedPosterURL != nil)
                case .failure:
                    posterFallback(showSpinner: false)
                @unknown default:
                    posterFallback(showSpinner: false)
                }
            }
            .frame(width: 72, height: 102)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Theme.surfaceBorder, lineWidth: 1)
            )

            // Info Column
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center, spacing: 8) {
                    Text(renta.tituloPelicula)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    RentaEstadoPill(estado: renta.estado)
                }

                Text(renta.formattedDateRange)
                    .font(Theme.Typography.monoBody)
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text(renta.statusDetailText)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(statusDetailColor)
                    .lineLimit(2)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.textMuted)
                .padding(.leading, 2)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }

    private var statusDetailColor: Color {
        switch renta.estado {
        case .activa: return Theme.textSecondary
        case .vencida: return Theme.statusRed
        case .devuelta: return Theme.textMuted
        }
    }

    private func posterFallback(showSpinner: Bool) -> some View {
        ZStack {
            Color(hex: "#252528")
            if showSpinner {
                ProgressView()
                    .tint(Theme.textMuted)
            } else {
                Image(systemName: "film")
                    .font(.system(size: 20))
                    .foregroundStyle(Theme.textMuted)
            }
        }
    }
}

// MARK: - Status Pill

private struct RentaEstadoPill: View {
    let estado: RentaEstado

    var body: some View {
        Text(estado.badgeTitle)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(backgroundColor)
                    .overlay(
                        Capsule()
                            .stroke(foregroundColor.opacity(0.24), lineWidth: 0.8)
                    )
            )
    }

    private var foregroundColor: Color {
        switch estado {
        case .activa: return Theme.statusGreen
        case .vencida: return Theme.statusRed
        case .devuelta: return Theme.textSecondary
        }
    }

    private var backgroundColor: Color {
        switch estado {
        case .activa: return Color(hex: "#102E1D")
        case .vencida: return Color(hex: "#321315")
        case .devuelta: return Color(hex: "#27272A")
        }
    }
}

// MARK: - Rental Detail Sheet

private struct RentaDetailSheet: View {
    let renta: Renta
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()

                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("FOLIO DE RENTA")
                                .font(Theme.Typography.sectionKicker)
                                .tracking(1.4)
                                .foregroundStyle(Theme.textMuted)

                            Text(renta.displayFolio)
                                .font(Theme.Typography.monoLarge)
                                .foregroundStyle(Theme.textPrimary)
                        }

                        Spacer()

                        RentaEstadoPill(estado: renta.estado)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        detailRow(label: "Película", value: renta.tituloPelicula, mono: false)
                        Divider().overlay(Theme.surfaceBorder)
                        detailRow(label: "Periodo", value: renta.formattedDateRange, mono: true)
                        Divider().overlay(Theme.surfaceBorder)
                        detailRow(label: "Seguimiento", value: renta.statusDetailText, mono: false)

                        if let precio = renta.precioTotal, precio > 0 {
                            Divider().overlay(Theme.surfaceBorder)
                            detailRow(label: "Total renta", value: Theme.formatMXN(precio), mono: true)
                        }

                        if let multa = renta.multa, multa > 0 {
                            Divider().overlay(Theme.surfaceBorder)
                            detailRow(
                                label: "Multa por retraso",
                                value: Theme.formatMXN(multa),
                                mono: true,
                                valueColor: Theme.statusRed
                            )
                        }
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous)
                            .fill(Theme.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous)
                                    .stroke(Theme.surfaceBorder, lineWidth: 1)
                            )
                    )

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Detalle de renta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
        }
    }

    private func detailRow(
        label: String,
        value: String,
        mono: Bool,
        valueColor: Color = Theme.textPrimary
    ) -> some View {
        HStack {
            Text(label)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            Text(value)
                .font(mono ? Theme.Typography.monoBody : Theme.Typography.headline)
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
        }
    }
}

#Preview {
    let vm = MisRentasViewModel()
    vm.rentas = Renta.previewSamples
    return MisRentasView(
        viewModel: vm,
        userName: "Laura Mendoza",
        onOpenDrawer: {},
        onTapProfile: {}
    )
    .preferredColorScheme(.dark)
}
