//
//  AdminDashboardView.swift
//  CineClub
//

import SwiftUI

struct AdminDashboardView: View {
    @ObservedObject var viewModel: AdminDashboardViewModel
    @ObservedObject var peliculasViewModel: AdminPeliculasViewModel
    @ObservedObject var rentasViewModel: AdminRentasViewModel

    let userName: String
    let onOpenDrawer: () -> Void
    let onSelectSection: (AdminSection) -> Void

    @State private var showNuevaRentaSheet: Bool = false
    @State private var showNuevaPeliculaSheet: Bool = false
    @State private var showReturnPickerSheet: Bool = false
    @State private var selectedRentaForDevolucion: Renta?

    private let kpiColumns: [GridItem] = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    headerBar
                    quickActionsSection
                    kpiGridSection
                    urgentRentalsSection
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .refreshable {
                await viewModel.loadDashboard()
            }
        }
        // Nueva Renta Wizard Sheet
        .sheet(isPresented: $showNuevaRentaSheet) {
            NuevaRentaSheet(viewModel: rentasViewModel) {
                Task {
                    await viewModel.loadDashboard()
                    await peliculasViewModel.fetchPeliculas()
                }
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        // Nueva Película Form Sheet
        .sheet(isPresented: $showNuevaPeliculaSheet) {
            PeliculaFormSheet(
                peliculaToEdit: nil,
                availableGenres: peliculasViewModel.generos,
                isSubmitting: peliculasViewModel.isSubmitting
            ) { request in
                let created = await peliculasViewModel.createPelicula(request)
                if created {
                    await viewModel.loadDashboard()
                }
                return created
            }
        }
        // Quick Return Picker Sheet (triggered by "Registrar devolución")
        .sheet(isPresented: $showReturnPickerSheet) {
            QuickReturnPickerSheet(
                rentas: rentasViewModel.pendingReturnRentas.isEmpty
                    ? viewModel.rentas.filter { $0.estado != .devuelta }
                    : rentasViewModel.pendingReturnRentas,
                viewModel: rentasViewModel
            ) { chosenRenta in
                showReturnPickerSheet = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    selectedRentaForDevolucion = chosenRenta
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .preferredColorScheme(.dark)
        }
        // Direct Devolución Sheet (from Urgent Rentals row or Quick Return Picker)
        .sheet(item: $selectedRentaForDevolucion) { renta in
            DevolucionSheet(initialRenta: renta, viewModel: rentasViewModel) {
                Task {
                    await viewModel.loadDashboard()
                    await peliculasViewModel.fetchPeliculas()
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .task {
            await viewModel.loadDashboard()
            if peliculasViewModel.generos.count <= 1 {
                await peliculasViewModel.fetchGeneros()
            }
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
            .accessibilityLabel("Abrir menú de administración")

            VStack(alignment: .leading, spacing: 3) {
                Text(viewModel.formattedCurrentDateUppercase)
                    .font(.system(size: 10.5, weight: .semibold))
                    .tracking(1.3)
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text(viewModel.greeting(for: userName))
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 6)

            Button {
                onSelectSection(.perfil)
            } label: {
                AvatarBadgeView(fullName: userName, size: 44)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Quick Actions (3 Row Buttons)

    private var quickActionsSection: some View {
        VStack(spacing: 10) {
            quickActionRow(
                icon: "plus",
                title: "+ Nueva Renta",
                subtitle: "Registrar salida de película en mostrador"
            ) {
                showNuevaRentaSheet = true
            }

            quickActionRow(
                icon: "movieclapper",
                title: "Nueva Película",
                subtitle: "Agregar título al catálogo físico"
            ) {
                showNuevaPeliculaSheet = true
            }

            quickActionRow(
                icon: "arrow.uturn.left",
                title: "Registrar devolución",
                subtitle: "Marcar entrega y calcular recargos"
            ) {
                Task { await rentasViewModel.fetchRentas() }
                showReturnPickerSheet = true
            }
        }
    }

    private func quickActionRow(
        icon: String,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(hex: "#2C1214"))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Theme.accentRed.opacity(0.24), lineWidth: 1)
                        )

                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.accentRed)
                }
                .frame(width: 42, height: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)

                    Text(subtitle)
                        .font(.system(size: 12.5, weight: .regular))
                        .foregroundStyle(Theme.textMuted)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textMuted)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Theme.surfaceBorder, lineWidth: 1)
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 2x2 KPI Cards Grid

    private var kpiGridSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let errorMessage = viewModel.errorMessage {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(Theme.statusRed)
                    Text(errorMessage)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.statusRed)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Reintentar") {
                        Task { await viewModel.loadDashboard() }
                    }
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(.white)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                        .fill(Theme.statusRed.opacity(0.12))
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                                .stroke(Theme.statusRed.opacity(0.3), lineWidth: 1)
                        )
                )
            }

            LazyVGrid(columns: kpiColumns, spacing: 14) {
                kpiCard(
                    icon: "clock",
                    iconColor: Theme.statusGreen,
                    iconBackground: Color(hex: "#142B1E"),
                    title: "Rentas activas",
                    value: AdminDashboardViewModel.formatCount(viewModel.rentasActivasCount),
                    subtitle: "\(viewModel.rentas.count) en historial",
                    subtitleColor: Theme.textMuted
                )

                kpiCard(
                    icon: "exclamationmark.triangle",
                    iconColor: Theme.statusRed,
                    iconBackground: Color(hex: "#2E1416"),
                    title: "Vencidas",
                    value: AdminDashboardViewModel.formatCount(viewModel.rentasVencidasCount),
                    subtitle: viewModel.rentasVencidasCount > 0 ? "Requieren atención" : "Sin retrasos",
                    subtitleColor: viewModel.rentasVencidasCount > 0 ? Theme.statusRed : Theme.statusGreen
                )

                kpiCard(
                    icon: "film",
                    iconColor: Theme.statusGreen,
                    iconBackground: Color(hex: "#142B1E"),
                    title: "Disponibles",
                    value: AdminDashboardViewModel.formatCount(viewModel.peliculasDisponiblesCount),
                    subtitle: "\(viewModel.porcentajeCatalogoDisponible)% del catálogo",
                    subtitleColor: Theme.textMuted
                )

                kpiCard(
                    icon: "person.2",
                    iconColor: Theme.statusGreen,
                    iconBackground: Color(hex: "#142B1E"),
                    title: "Usuarios",
                    value: AdminDashboardViewModel.formatCount(viewModel.usuariosCount),
                    subtitle: "Miembros activos",
                    subtitleColor: Theme.textMuted
                )
            }
        }
    }

    private func kpiCard(
        icon: String,
        iconColor: Color,
        iconBackground: Color,
        title: String,
        value: String,
        subtitle: String,
        subtitleColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(iconBackground)

                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(iconColor)
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)

                if viewModel.isLoading && viewModel.rentas.isEmpty && viewModel.peliculas.isEmpty {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Theme.surfaceElevated)
                        .frame(width: 68, height: 34)
                } else {
                    Text(value)
                        .font(.system(size: 32, weight: .heavy).monospacedDigit())
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                Text(subtitle)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(subtitleColor)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(hex: "#19191B"))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }

    // MARK: - Urgent Rentals Section

    private var urgentRentalsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("ATENCIÓN REQUERIDA")
                        .font(Theme.Typography.sectionKicker)
                        .tracking(1.6)
                        .foregroundStyle(Theme.textMuted)

                    Text("Rentas urgentes")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                }

                Spacer()

                Button("Ver todas") {
                    onSelectSection(.rentas)
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.accentRed)
                .buttonStyle(.plain)
            }

            VStack(spacing: 0) {
                if viewModel.isLoading && viewModel.rentas.isEmpty {
                    HStack {
                        Spacer()
                        ProgressView()
                            .tint(Theme.accentRed)
                            .padding(.vertical, 28)
                        Spacer()
                    }
                } else if viewModel.rentasUrgentes.isEmpty {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Theme.statusGreen)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Sin rentas urgentes")
                                .font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("No hay rentas vencidas ni entregas programadas para hoy.")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(18)
                } else {
                    let urgentList = Array(viewModel.rentasUrgentes.prefix(6))
                    ForEach(Array(urgentList.enumerated()), id: \.element.id) { index, renta in
                        Button {
                            selectedRentaForDevolucion = renta
                        } label: {
                            urgentRentalRow(renta)
                        }
                        .buttonStyle(.plain)

                        if index < urgentList.count - 1 {
                            Rectangle()
                                .fill(Theme.surfaceBorder)
                                .frame(height: 1)
                                .padding(.horizontal, 16)
                        }
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(hex: "#19191B"))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Theme.surfaceBorder, lineWidth: 1)
                    )
            )
        }
    }

    private func urgentRentalRow(_ renta: Renta) -> some View {
        let isOverdue = renta.isEffectivelyOverdue
        let badgeColor: Color = isOverdue ? Theme.statusRed : Color(hex: "#F5C518")
        let badgeBackground: Color = isOverdue ? Color(hex: "#2E1416") : Color(hex: "#2C2512")

        return HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(badgeBackground)

                Image(systemName: "clock")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(badgeColor)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.peliculaTitle(for: renta))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)

                Text("Cliente: \(viewModel.clienteName(for: renta)) · Folio #\(renta.displayFolio)")
                    .font(.system(size: 12.5, weight: .regular))
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(2)
            }

            Spacer(minLength: 6)

            VStack(alignment: .trailing, spacing: 4) {
                Text(renta.urgentStatusLabel)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(Theme.statusRed)
                    .lineLimit(1)

                Text(Theme.formatMXN(renta.estimatedLateFee))
                    .font(Theme.Typography.monoCaption)
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(1)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.textMuted)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .contentShape(Rectangle())
    }
}

// MARK: - Quick Return Picker Sheet (Dashboard "Registrar devolución")

private struct QuickReturnPickerSheet: View {
    let rentas: [Renta]
    @ObservedObject var viewModel: AdminRentasViewModel
    let onSelect: (Renta) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query: String = ""

    private var filtered: [Renta] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return rentas }
        return rentas.filter { renta in
            viewModel.peliculaTitle(for: renta).lowercased().contains(trimmed)
                || viewModel.clienteName(for: renta).lowercased().contains(trimmed)
                || renta.displayFolio.lowercased().contains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()

                VStack(spacing: 14) {
                    CineClubInputField(
                        icon: "magnifyingglass",
                        placeholder: "Buscar renta activa por cliente o folio",
                        text: $query
                    )

                    if filtered.isEmpty {
                        Spacer()
                        VStack(spacing: 10) {
                            Image(systemName: "checkmark.seal")
                                .font(.system(size: 36))
                                .foregroundStyle(Theme.statusGreen)
                            Text("Sin entregas pendientes")
                                .font(Theme.Typography.headline)
                                .foregroundStyle(Theme.textPrimary)
                        }
                        Spacer()
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVStack(spacing: 10) {
                                ForEach(filtered) { renta in
                                    Button {
                                        onSelect(renta)
                                    } label: {
                                        HStack(spacing: 12) {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(viewModel.peliculaTitle(for: renta))
                                                    .font(.system(size: 15.5, weight: .bold))
                                                    .foregroundStyle(Theme.textPrimary)
                                                    .lineLimit(1)

                                                Text("\(viewModel.clienteName(for: renta)) · #\(renta.displayFolio)")
                                                    .font(.system(size: 13))
                                                    .foregroundStyle(Theme.textMuted)
                                            }

                                            Spacer()

                                            AdminRentaStatusPill(estado: renta.isEffectivelyOverdue ? .vencida : renta.estado)

                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(Theme.textMuted)
                                        }
                                        .padding(14)
                                        .background(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .fill(Theme.surface)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                                                )
                                        )
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("Seleccionar devolución")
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
}

#Preview {
    let vm = AdminDashboardViewModel()
    vm.rentas = Renta.previewSamples
    vm.peliculas = Pelicula.previewSamples
    vm.usuarios = [
        UserProfile(id: 1, nombreCompleto: "Mariana Pérez", correo: "mariana@cineclub.mx"),
        UserProfile(id: 2, nombreCompleto: "Carlos Ruiz", correo: "carlos@cineclub.mx")
    ]
    return AdminDashboardView(
        viewModel: vm,
        peliculasViewModel: AdminPeliculasViewModel(),
        rentasViewModel: AdminRentasViewModel(),
        userName: "Laura Mendoza",
        onOpenDrawer: {},
        onSelectSection: { _ in }
    )
    .preferredColorScheme(.dark)
}
