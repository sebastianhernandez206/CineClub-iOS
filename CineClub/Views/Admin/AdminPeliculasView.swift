//
//  AdminPeliculasView.swift
//  CineClub
//

import SwiftUI

struct AdminPeliculasView: View {
    @ObservedObject var viewModel: AdminPeliculasViewModel

    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void
    var onCatalogChanged: (() -> Void)? = nil

    @State private var showCreateSheet: Bool = false
    @State private var peliculaToEdit: Pelicula?
    @State private var peliculaForStock: Pelicula?
    @State private var peliculaToDelete: Pelicula?
    @State private var showFilterSheet: Bool = false
    @State private var searchTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    headerBar
                    controlsBar

                    if let success = viewModel.successMessage {
                        feedbackBanner(message: success, color: Theme.statusGreen, icon: "checkmark.circle.fill")
                    }

                    if let error = viewModel.errorMessage, !viewModel.peliculas.isEmpty {
                        feedbackBanner(message: error, color: Theme.statusRed, icon: "exclamationmark.circle.fill")
                    }

                    catalogListCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .refreshable {
                await viewModel.loadInitialData()
            }
        }
        // Create Movie Sheet
        .sheet(isPresented: $showCreateSheet) {
            PeliculaFormSheet(
                peliculaToEdit: nil,
                availableGenres: viewModel.generos,
                isSubmitting: viewModel.isSubmitting
            ) { request in
                let created = await viewModel.createPelicula(request)
                if created { onCatalogChanged?() }
                return created
            }
        }
        // Edit Movie Sheet
        .sheet(item: $peliculaToEdit) { movie in
            PeliculaFormSheet(
                peliculaToEdit: movie,
                availableGenres: viewModel.generos,
                isSubmitting: viewModel.isSubmitting
            ) { request in
                let updated = await viewModel.updatePelicula(id: movie.id, payload: request)
                if updated { onCatalogChanged?() }
                return updated
            }
        }
        // Adjust Stock Sheet
        .sheet(item: $peliculaForStock) { movie in
            AdjustStockSheet(
                pelicula: movie,
                isSubmitting: viewModel.isSubmitting
            ) { newStock in
                let updated = await viewModel.updateStock(id: movie.id, cantidad: newStock)
                if updated {
                    peliculaForStock = nil
                    onCatalogChanged?()
                }
            }
            .presentationDetents([.height(320)])
            .presentationDragIndicator(.visible)
            .preferredColorScheme(.dark)
        }
        // Filter Sheet
        .sheet(isPresented: $showFilterSheet) {
            AdminPeliculasFilterSheet(viewModel: viewModel)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
                .preferredColorScheme(.dark)
        }
        // Delete Confirmation Alert
        .alert(
            "Eliminar película",
            isPresented: Binding(
                get: { peliculaToDelete != nil },
                set: { if !$0 { peliculaToDelete = nil } }
            ),
            presenting: peliculaToDelete
        ) { movie in
            Button("Cancelar", role: .cancel) {
                peliculaToDelete = nil
            }
            Button("Eliminar", role: .destructive) {
                let movieId = movie.id
                peliculaToDelete = nil
                Task {
                    let deleted = await viewModel.deletePelicula(id: movieId)
                    if deleted { onCatalogChanged?() }
                }
            }
        } message: { movie in
            Text("¿Seguro que deseas eliminar \"\(movie.titulo)\" del catálogo? Esta acción no se puede deshacer.")
        }
        .task {
            if viewModel.peliculas.isEmpty {
                await viewModel.loadInitialData()
            }
        }
        .onChange(of: viewModel.searchText) { _, _ in
            searchTask?.cancel()
            searchTask = Task {
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                await viewModel.fetchPeliculas()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.successMessage)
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
                Text(viewModel.catalogCountLabel)
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted)

                Text("Películas")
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

    // MARK: - Search + Filter + Add Row

    private var controlsBar: some View {
        HStack(spacing: 10) {
            // Search Input
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.textMuted)

                TextField(
                    "",
                    text: $viewModel.searchText,
                    prompt: Text("Buscar en el catálogo").foregroundStyle(Theme.textMuted)
                )
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.textPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit {
                    searchTask?.cancel()
                    Task { await viewModel.fetchPeliculas() }
                }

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

            // Square Filter Button
            Button {
                showFilterSheet = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(viewModel.hasActiveFilters ? Theme.accentRed : Theme.textSecondary)
                        .frame(width: 52, height: 52)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(viewModel.hasActiveFilters ? Theme.accentRed.opacity(0.14) : Color(hex: "#181818"))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(
                                            viewModel.hasActiveFilters ? Theme.accentRed.opacity(0.75) : Theme.surfaceBorder,
                                            lineWidth: 1
                                        )
                                )
                        )

                    if viewModel.activeFiltersCount > 0 {
                        Circle()
                            .fill(Theme.accentRed)
                            .frame(width: 9, height: 9)
                            .offset(x: -8, y: 8)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Filtrar películas")

            // Square Red Add (+) Button
            Button {
                viewModel.clearMessages()
                showCreateSheet = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Theme.accentRed)
                    )
                    .shadow(color: Theme.accentRed.opacity(0.35), radius: 10, x: 0, y: 4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Nueva película")
        }
    }

    // MARK: - Movies Container Card

    @ViewBuilder
    private var catalogListCard: some View {
        if viewModel.isLoading && viewModel.peliculas.isEmpty {
            VStack(spacing: 0) {
                ForEach(0..<4, id: \.self) { index in
                    skeletonRow
                    if index < 3 {
                        Rectangle()
                            .fill(Theme.surfaceBorder)
                            .frame(height: 1)
                            .padding(.horizontal, 16)
                    }
                }
            }
            .background(cardBackground)
        } else if let errorMessage = viewModel.errorMessage, viewModel.peliculas.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 34))
                    .foregroundStyle(Theme.statusRed)

                Text("Error al cargar el catálogo")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text(errorMessage)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)

                Button("Reintentar") {
                    Task { await viewModel.loadInitialData() }
                }
                .buttonStyle(CineClubPrimaryButtonStyle())
                .frame(maxWidth: 200)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 44)
        } else if viewModel.peliculas.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "movieclapper")
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(Theme.textMuted)

                Text("No hay películas")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text("Agrega un nuevo título con el botón + o ajusta tus filtros de búsqueda.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)

                if viewModel.hasActiveFilters || !viewModel.searchText.isEmpty {
                    Button("Limpiar filtros") {
                        Task { await viewModel.resetFilters() }
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.accentRed)
                    .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 52)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(Array(viewModel.peliculas.enumerated()), id: \.element.id) { index, pelicula in
                    AdminPeliculaRowView(
                        pelicula: pelicula,
                        onEdit: {
                            viewModel.clearMessages()
                            peliculaToEdit = pelicula
                        },
                        onAdjustStock: {
                            viewModel.clearMessages()
                            peliculaForStock = pelicula
                        },
                        onDelete: {
                            viewModel.clearMessages()
                            peliculaToDelete = pelicula
                        }
                    )

                    if index < viewModel.peliculas.count - 1 {
                        Rectangle()
                            .fill(Theme.surfaceBorder)
                            .frame(height: 1)
                            .padding(.horizontal, 14)
                    }
                }
            }
            .background(cardBackground)
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(Color(hex: "#19191B"))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Theme.surfaceBorder, lineWidth: 1)
            )
    }

    private var skeletonRow: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(Theme.surfaceElevated)
                .frame(width: 48, height: 68)

            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(width: 110, height: 15)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(width: 80, height: 12)
            }

            Spacer()

            Capsule()
                .fill(Theme.surfaceElevated)
                .frame(width: 78, height: 26)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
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

// MARK: - Movie Row

private struct AdminPeliculaRowView: View {
    let pelicula: Pelicula
    let onEdit: () -> Void
    let onAdjustStock: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Small Poster
            AsyncImage(url: pelicula.resolvedPosterURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                case .empty:
                    posterFallback(showSpinner: pelicula.resolvedPosterURL != nil)
                case .failure:
                    posterFallback(showSpinner: false)
                @unknown default:
                    posterFallback(showSpinner: false)
                }
            }
            .frame(width: 48, height: 68)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Theme.surfaceBorder, lineWidth: 1)
            )

            // Title + Genre · Year
            VStack(alignment: .leading, spacing: 4) {
                Text(pelicula.titulo)
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Text(subtitleText)
                    .font(.system(size: 12.5, weight: .regular))
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Availability Pill
            AvailabilityPillView(isAvailable: pelicula.stockDisponible > 0)
                .fixedSize()

            // Edit Pencil Button
            Button(action: onEdit) {
                Image(systemName: "pencil")
                    .font(.system(size: 15.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 30, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Editar \(pelicula.titulo)")

            // Ellipsis Context Menu ("Ajustar stock" / "Eliminar película")
            Menu {
                Button {
                    onAdjustStock()
                } label: {
                    Label("Ajustar stock (\(pelicula.stockDisponible))", systemImage: "shippingbox")
                }

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Eliminar película", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 28, height: 34)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Más opciones para \(pelicula.titulo)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
    }

    private var subtitleText: String {
        if pelicula.anio > 0 {
            return "\(pelicula.genero) · \(pelicula.anio)"
        }
        return pelicula.genero
    }

    private func posterFallback(showSpinner: Bool) -> some View {
        ZStack {
            Color(hex: "#252528")
            if showSpinner {
                ProgressView()
                    .scaleEffect(0.75)
                    .tint(Theme.textMuted)
            } else {
                Image(systemName: "film")
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.textMuted)
            }
        }
    }
}

// MARK: - Quick Stock Adjustment Sheet (PATCH /peliculas/{id}/stock)

private struct AdjustStockSheet: View {
    let pelicula: Pelicula
    let isSubmitting: Bool
    let onSave: (Int) async -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var cantidad: Int

    init(
        pelicula: Pelicula,
        isSubmitting: Bool,
        onSave: @escaping (Int) async -> Void
    ) {
        self.pelicula = pelicula
        self.isSubmitting = isSubmitting
        self.onSave = onSave
        _cantidad = State(initialValue: max(0, pelicula.stockDisponible))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()

                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("AJUSTAR INVENTARIO")
                            .font(Theme.Typography.sectionKicker)
                            .tracking(1.5)
                            .foregroundStyle(Theme.textMuted)

                        Text(pelicula.titulo)
                            .font(Theme.Typography.title)
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                    }

                    // Full-width Stepper
                    HStack(spacing: 0) {
                        Button {
                            if cantidad > 0 { cantidad -= 1 }
                        } label: {
                            Image(systemName: "minus")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(cantidad > 0 ? Theme.textPrimary : Theme.textMuted.opacity(0.4))
                                .frame(width: 64, height: 58)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(cantidad <= 0)

                        Rectangle()
                            .fill(Theme.surfaceBorder)
                            .frame(width: 1, height: 30)

                        HStack(spacing: 6) {
                            Text("\(cantidad)")
                                .font(.system(size: 26, weight: .heavy).monospaced())
                                .foregroundStyle(cantidad > 0 ? Theme.statusGreen : Theme.statusRed)

                            Text(cantidad == 1 ? "copia" : "copias")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.textMuted)
                        }
                        .frame(maxWidth: .infinity)

                        Rectangle()
                            .fill(Theme.surfaceBorder)
                            .frame(width: 1, height: 30)

                        Button {
                            cantidad += 1
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(Theme.accentRed)
                                .frame(width: 64, height: 58)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Theme.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Theme.surfaceBorder, lineWidth: 1)
                            )
                    )

                    Button {
                        Task {
                            await onSave(cantidad)
                        }
                    } label: {
                        if isSubmitting {
                            HStack(spacing: 8) {
                                ProgressView().tint(.white)
                                Text("Actualizando stock...")
                            }
                        } else {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 15, weight: .bold))
                                Text("Guardar stock")
                            }
                        }
                    }
                    .buttonStyle(CineClubPrimaryButtonStyle(isDisabled: isSubmitting))
                    .disabled(isSubmitting)
                }
                .padding(20)
            }
            .navigationTitle("Ajustar stock")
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

// MARK: - Admin Filter Sheet

private struct AdminPeliculasFilterSheet: View {
    @ObservedObject var viewModel: AdminPeliculasViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var draftGenero: String = "Todos"
    @State private var draftOnlyAvailable: Bool = false
    @State private var draftOrden: CatalogoSortOption = .defecto

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Solo disponibles")
                                    .font(Theme.Typography.headline)
                                    .foregroundStyle(Theme.textPrimary)
                                Text("Ocultar películas con stock agotado")
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Spacer()
                            Toggle("", isOn: $draftOnlyAvailable)
                                .labelsHidden()
                                .tint(Theme.accentRed)
                        }
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                                .fill(Theme.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                                )
                        )

                        // Genre Pills
                        VStack(alignment: .leading, spacing: 10) {
                            Text("GÉNERO")
                                .font(Theme.Typography.sectionKicker)
                                .tracking(1.4)
                                .foregroundStyle(Theme.textMuted)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(viewModel.generos, id: \.self) { genre in
                                        let isSelected = draftGenero == genre
                                        Button {
                                            draftGenero = genre
                                        } label: {
                                            Text(genre)
                                                .font(.system(size: 13.5, weight: isSelected ? .semibold : .medium))
                                                .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                                                .padding(.horizontal, 16)
                                                .padding(.vertical, 9)
                                                .background(
                                                    Capsule()
                                                        .fill(isSelected ? Theme.accentRed.opacity(0.18) : Theme.surface)
                                                        .overlay(
                                                            Capsule()
                                                                .stroke(
                                                                    isSelected ? Theme.accentRed.opacity(0.8) : Theme.surfaceBorder,
                                                                    lineWidth: 1
                                                                )
                                                        )
                                                )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        // Sort Order
                        VStack(alignment: .leading, spacing: 10) {
                            Text("ORDENAR POR")
                                .font(Theme.Typography.sectionKicker)
                                .tracking(1.4)
                                .foregroundStyle(Theme.textMuted)

                            LazyVGrid(
                                columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                                spacing: 10
                            ) {
                                ForEach(CatalogoSortOption.allCases) { option in
                                    let isSelected = draftOrden == option
                                    Button {
                                        draftOrden = option
                                    } label: {
                                        Text(option.label)
                                            .font(.system(size: 13.5, weight: isSelected ? .semibold : .medium))
                                            .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(
                                                RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                                                    .fill(isSelected ? Theme.accentRed.opacity(0.18) : Theme.surface)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                                                            .stroke(
                                                                isSelected ? Theme.accentRed.opacity(0.8) : Theme.surfaceBorder,
                                                                lineWidth: 1
                                                            )
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        HStack(spacing: 12) {
                            Button("Limpiar") {
                                draftGenero = "Todos"
                                draftOnlyAvailable = false
                                draftOrden = .defecto
                            }
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                                    .fill(Theme.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                                            .stroke(Theme.surfaceBorder, lineWidth: 1)
                                    )
                            )

                            Button("Aplicar") {
                                viewModel.selectedGenero = draftGenero
                                viewModel.onlyAvailable = draftOnlyAvailable
                                viewModel.selectedOrden = draftOrden
                                dismiss()
                                Task { await viewModel.fetchPeliculas() }
                            }
                            .buttonStyle(CineClubPrimaryButtonStyle())
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Filtrar películas")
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
            .onAppear {
                draftGenero = viewModel.selectedGenero
                draftOnlyAvailable = viewModel.onlyAvailable
                draftOrden = viewModel.selectedOrden
            }
        }
    }
}

#Preview {
    let vm = AdminPeliculasViewModel()
    vm.peliculas = Pelicula.previewSamples
    return AdminPeliculasView(
        viewModel: vm,
        userName: "Laura Mendoza",
        onOpenDrawer: {},
        onTapProfile: {}
    )
    .preferredColorScheme(.dark)
}
