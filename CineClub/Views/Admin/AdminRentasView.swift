//
//  AdminRentasView.swift
//  CineClub
//

import SwiftUI

struct AdminRentasView: View {
    @ObservedObject var viewModel: AdminRentasViewModel

    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void
    var onRentasChanged: (() -> Void)? = nil

    @State private var showNuevaRentaSheet: Bool = false
    @State private var rentaForDevolucion: Renta?
    @State private var rentaForOptions: Renta?
    @State private var rentaToRevert: Renta?
    @State private var rentaToDelete: Renta?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    headerBar
                    searchAndEstadoBar
                    nuevaRentaButton

                    if let success = viewModel.successMessage {
                        feedbackBanner(message: success, color: Theme.statusGreen, icon: "checkmark.circle.fill")
                    }

                    if let error = viewModel.errorMessage, !viewModel.rentas.isEmpty {
                        feedbackBanner(message: error, color: Theme.statusRed, icon: "exclamationmark.circle.fill")
                    }

                    rentasListContent
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .refreshable {
                await viewModel.fetchRentas()
            }
        }
        // Nueva Renta Wizard
        .sheet(isPresented: $showNuevaRentaSheet) {
            NuevaRentaSheet(viewModel: viewModel) {
                onRentasChanged?()
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        // Registrar Devolución Sheet
        .sheet(item: $rentaForDevolucion) { renta in
            DevolucionSheet(initialRenta: renta, viewModel: viewModel) {
                onRentasChanged?()
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        // Prórroga & Delete Options Sheet
        .sheet(item: $rentaForOptions) { renta in
            AdminRentaOptionsSheet(
                renta: renta,
                clienteName: viewModel.clienteName(for: renta),
                peliculaTitle: viewModel.peliculaTitle(for: renta),
                isSubmitting: viewModel.isSubmitting,
                onApplyExtension: { newDueDate in
                    let ok = await viewModel.aplicarProrroga(id: renta.id, nuevaFechaLimite: newDueDate)
                    if ok {
                        rentaForOptions = nil
                        onRentasChanged?()
                    }
                },
                onRequestDelete: {
                    rentaForOptions = nil
                    rentaToDelete = renta
                }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .preferredColorScheme(.dark)
        }
        // Revert Return Confirmation
        .alert(
            "Revertir devolución",
            isPresented: Binding(
                get: { rentaToRevert != nil },
                set: { if !$0 { rentaToRevert = nil } }
            ),
            presenting: rentaToRevert
        ) { renta in
            Button("Cancelar", role: .cancel) {
                rentaToRevert = nil
            }
            Button("Revertir", role: .destructive) {
                let targetId = renta.id
                rentaToRevert = nil
                Task {
                    let ok = await viewModel.cancelarDevolucion(id: targetId)
                    if ok { onRentasChanged?() }
                }
            }
        } message: { renta in
            Text("¿Deseas revertir la devolución de \"\(viewModel.peliculaTitle(for: renta))\" (#\(renta.displayFolio)) y reactivar esta renta?")
        }
        // Delete Rental Confirmation
        .alert(
            "Eliminar renta",
            isPresented: Binding(
                get: { rentaToDelete != nil },
                set: { if !$0 { rentaToDelete = nil } }
            ),
            presenting: rentaToDelete
        ) { renta in
            Button("Cancelar", role: .cancel) {
                rentaToDelete = nil
            }
            Button("Eliminar", role: .destructive) {
                let targetId = renta.id
                rentaToDelete = nil
                Task {
                    let ok = await viewModel.deleteRenta(id: targetId)
                    if ok { onRentasChanged?() }
                }
            }
        } message: { renta in
            Text("¿Seguro que deseas eliminar permanentemente el registro de renta #\(renta.displayFolio)?")
        }
        .task {
            await viewModel.fetchRentas()
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.successMessage)
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        HStack(alignment: .top, spacing: 14) {
            Button(action: onOpenDrawer) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 32, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
            .accessibilityLabel("Abrir menú lateral")

            VStack(alignment: .leading, spacing: 3) {
                Text(viewModel.headerSummaryLabel)
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.5)
                    .foregroundStyle(Theme.textMuted)

                Text("Gestión de Rentas")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Button(action: onTapProfile) {
                AvatarBadgeView(fullName: userName, size: 44)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Search & Estado Menu Row

    private var searchAndEstadoBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.textMuted)

                TextField(
                    "",
                    text: $viewModel.searchText,
                    prompt: Text("Buscar por cliente o folio").foregroundStyle(Theme.textMuted)
                )
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.textPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)

                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.textMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(hex: "#181818"))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Theme.surfaceBorder, lineWidth: 1)
                    )
            )

            // Estado Filter Menu
            Menu {
                ForEach(AdminRentaEstadoFilter.allCases) { option in
                    Button {
                        Task {
                            await viewModel.fetchRentas(estado: option)
                        }
                    } label: {
                        if viewModel.selectedFilter == option {
                            Label(option.label, systemImage: "checkmark")
                        } else {
                            Text(option.label)
                        }
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 15, weight: .medium))
                    Text(viewModel.selectedFilter == .todas ? "Estado" : viewModel.selectedFilter.label)
                        .font(.system(size: 14.5, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(viewModel.selectedFilter == .todas ? Theme.textPrimary : Theme.accentRed)
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(viewModel.selectedFilter == .todas ? Color(hex: "#181818") : Theme.accentRed.opacity(0.14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(
                                    viewModel.selectedFilter == .todas ? Theme.surfaceBorder : Theme.accentRed.opacity(0.75),
                                    lineWidth: 1
                                )
                        )
                )
            }
        }
    }

    // MARK: - "+ Nueva Renta" Capsule CTA

    private var nuevaRentaButton: some View {
        Button {
            viewModel.clearMessages()
            showNuevaRentaSheet = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .bold))
                Text("Nueva Renta")
                    .font(.system(size: 16, weight: .bold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 22)
            .frame(height: 48)
            .background(
                Capsule()
                    .fill(Theme.accentRed)
            )
            .shadow(color: Theme.accentRed.opacity(0.38), radius: 12, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Rental Cards List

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

                Text("Error al cargar rentas")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text(errorMessage)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)

                Button("Reintentar") {
                    Task { await viewModel.fetchRentas() }
                }
                .buttonStyle(CineClubPrimaryButtonStyle())
                .frame(maxWidth: 200)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
        } else if items.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(Theme.textMuted)

                Text("Sin rentas para mostrar")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text("Crea un préstamo nuevo o cambia el filtro de estado.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 52)
        } else {
            LazyVStack(spacing: 14) {
                ForEach(items) { renta in
                    AdminRentaCardView(
                        renta: renta,
                        peliculaTitle: viewModel.peliculaTitle(for: renta),
                        clienteName: viewModel.clienteName(for: renta),
                        posterURL: viewModel.resolvedPosterURL(for: renta),
                        onTapInfo: {
                            viewModel.clearMessages()
                            rentaForOptions = renta
                        },
                        onPrimaryAction: {
                            viewModel.clearMessages()
                            if renta.estado == .devuelta {
                                rentaToRevert = renta
                            } else {
                                rentaForDevolucion = renta
                            }
                        }
                    )
                    .contextMenu {
                        if renta.estado != .devuelta {
                            Button {
                                rentaForDevolucion = renta
                            } label: {
                                Label("Registrar devolución", systemImage: "arrow.counterclockwise")
                            }

                            Button {
                                rentaForOptions = renta
                            } label: {
                                Label("Aplicar prórroga", systemImage: "calendar.badge.plus")
                            }
                        } else {
                            Button {
                                rentaToRevert = renta
                            } label: {
                                Label("Revertir devolución", systemImage: "arrow.uturn.backward")
                            }
                        }

                        Button(role: .destructive) {
                            rentaToDelete = renta
                        } label: {
                            Label("Eliminar renta", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private var skeletonCard: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 12)
                .fill(Theme.surfaceElevated)
                .frame(width: 58, height: 86)

            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(width: 120, height: 16)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(width: 90, height: 12)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(width: 130, height: 12)
            }

            Spacer()

            RoundedRectangle(cornerRadius: 16)
                .fill(Theme.surfaceElevated)
                .frame(width: 108, height: 96)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }

    private func feedbackBanner(message: String, color: Color, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(color)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                .fill(color.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Admin Rental Card

private struct AdminRentaCardView: View {
    let renta: Renta
    let peliculaTitle: String
    let clienteName: String
    let posterURL: URL?
    let onTapInfo: () -> Void
    let onPrimaryAction: () -> Void

    private var isOverdue: Bool { renta.isEffectivelyOverdue }
    private var isReturned: Bool { renta.estado == .devuelta }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Tappable Left Info Area -> Prórroga / Eliminar options
            Button(action: onTapInfo) {
                HStack(alignment: .top, spacing: 12) {
                    AsyncImage(url: posterURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        default:
                            ZStack {
                                Color(hex: "#252528")
                                Image(systemName: "film")
                                    .font(.system(size: 18))
                                    .foregroundStyle(Theme.textMuted)
                            }
                        }
                    }
                    .frame(width: 58, height: 86)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Theme.surfaceBorder, lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        Text(peliculaTitle)
                            .font(.system(size: 16.5, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(2)

                        AdminRentaStatusPill(estado: isOverdue ? .vencida : renta.estado)

                        Text("\(clienteName) · #\(renta.displayFolio)")
                            .font(.system(size: 12.5))
                            .foregroundStyle(Theme.textMuted)
                            .lineLimit(2)

                        Text(renta.formattedDateRange)
                            .font(Theme.Typography.monoCaption)
                            .foregroundStyle(Theme.textMuted)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Large Rounded-Square Action Button ("Devolución" or "Revertir")
            Button(action: onPrimaryAction) {
                Text(isReturned ? "Revertir" : "Devolución")
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundStyle(isReturned ? Color(hex: "#F5C518") : .white)
                    .frame(width: 108)
                    .frame(minHeight: 110)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(isReturned ? Color(hex: "#262114") : Color(hex: "#242426"))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(
                                        isReturned ? Color(hex: "#F5C518").opacity(0.28) : Theme.surfaceBorder,
                                        lineWidth: 1
                                    )
                            )
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(isOverdue ? Color(hex: "#201516") : Color(hex: "#19191B"))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(
                            isOverdue ? Theme.statusRed.opacity(0.24) : Theme.surfaceBorder,
                            lineWidth: 1
                        )
                )
        )
    }
}

// MARK: - Rental Options Sheet (Prórroga PUT /rentas/{id} & Eliminar DELETE /rentas/{id})

private struct AdminRentaOptionsSheet: View {
    let renta: Renta
    let clienteName: String
    let peliculaTitle: String
    let isSubmitting: Bool
    let onApplyExtension: (Date) async -> Void
    let onRequestDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedDueDate: Date

    init(
        renta: Renta,
        clienteName: String,
        peliculaTitle: String,
        isSubmitting: Bool,
        onApplyExtension: @escaping (Date) async -> Void,
        onRequestDelete: @escaping () -> Void
    ) {
        self.renta = renta
        self.clienteName = clienteName
        self.peliculaTitle = peliculaTitle
        self.isSubmitting = isSubmitting
        self.onApplyExtension = onApplyExtension
        self.onRequestDelete = onRequestDelete

        let base = Renta.parseDate(renta.fechaVencimientoRaw) ?? Date()
        let defaultExtended = Calendar.current.date(byAdding: .day, value: 3, to: max(base, Date())) ?? Date()
        _selectedDueDate = State(initialValue: defaultExtended)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("FOLIO #\(renta.displayFolio)")
                                .font(Theme.Typography.monoCaption)
                                .foregroundStyle(Theme.textMuted)

                            Text(peliculaTitle)
                                .font(Theme.Typography.title)
                                .foregroundStyle(Theme.textPrimary)

                            Text("Cliente: \(clienteName)")
                                .font(Theme.Typography.body)
                                .foregroundStyle(Theme.textSecondary)
                        }

                        if renta.estado != .devuelta {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("APLICAR PRÓRROGA")
                                    .font(Theme.Typography.sectionKicker)
                                    .tracking(1.4)
                                    .foregroundStyle(Theme.textMuted)

                                HStack(spacing: 10) {
                                    quickDaysChip(days: 3)
                                    quickDaysChip(days: 7)
                                    quickDaysChip(days: 14)
                                }

                                DatePicker(
                                    "Nueva fecha límite",
                                    selection: $selectedDueDate,
                                    in: Date()...,
                                    displayedComponents: .date
                                )
                                .datePickerStyle(.compact)
                                .tint(Theme.accentRed)
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Theme.surface)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(Theme.surfaceBorder, lineWidth: 1)
                                        )
                                )

                                Button {
                                    Task {
                                        await onApplyExtension(selectedDueDate)
                                    }
                                } label: {
                                    if isSubmitting {
                                        HStack(spacing: 8) {
                                            ProgressView().tint(.white)
                                            Text("Aplicando prórroga...")
                                        }
                                    } else {
                                        HStack(spacing: 8) {
                                            Image(systemName: "calendar.badge.plus")
                                            Text("Guardar nueva fecha límite")
                                        }
                                    }
                                }
                                .buttonStyle(CineClubPrimaryButtonStyle(isDisabled: isSubmitting))
                                .disabled(isSubmitting)
                            }
                        }

                        Divider().overlay(Theme.surfaceBorder)

                        Button {
                            onRequestDelete()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "trash")
                                Text("Eliminar renta")
                            }
                            .font(.system(size: 15.5, weight: .semibold))
                            .foregroundStyle(Theme.statusRed)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color(hex: "#1C1112"))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(Theme.statusRed.opacity(0.32), lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Opciones de renta")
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

    private func quickDaysChip(days: Int) -> some View {
        Button("+\(days) días") {
            let base = Renta.parseDate(renta.fechaVencimientoRaw) ?? Date()
            selectedDueDate = Calendar.current.date(byAdding: .day, value: days, to: max(base, Date())) ?? Date()
        }
        .font(.system(size: 13.5, weight: .semibold).monospaced())
        .foregroundStyle(Theme.textPrimary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
        .buttonStyle(.plain)
    }
}

// MARK: - Reusable Admin Placeholder Layout (for upcoming Usuarios & Empleados views)

struct AdminSectionPlaceholderView: View {
    let kicker: String
    let title: String
    let icon: String
    let subtitle: String
    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 24) {
                HStack(spacing: 14) {
                    Button(action: onOpenDrawer) {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 19, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(width: 32, height: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(kicker)
                            .font(Theme.Typography.sectionKicker)
                            .tracking(1.6)
                            .foregroundStyle(Theme.textMuted)

                        Text(title)
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundStyle(Theme.textPrimary)
                    }

                    Spacer()

                    Button(action: onTapProfile) {
                        AvatarBadgeView(fullName: userName, size: 44)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 8)

                Spacer()

                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color(hex: "#2C1214"))
                            .frame(width: 66, height: 66)

                        Image(systemName: icon)
                            .font(.system(size: 28, weight: .medium))
                            .foregroundStyle(Theme.accentRed)
                    }

                    Text(title)
                        .font(Theme.Typography.title)
                        .foregroundStyle(Theme.textPrimary)

                    Text(subtitle)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }

                Spacer()
            }
            .padding(.horizontal, 18)
        }
    }
}

#Preview {
    let vm = AdminRentasViewModel()
    vm.rentas = Renta.previewSamples
    return AdminRentasView(
        viewModel: vm,
        userName: "Laura Mendoza",
        onOpenDrawer: {},
        onTapProfile: {}
    )
    .preferredColorScheme(.dark)
}
