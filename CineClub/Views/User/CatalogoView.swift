//
//  CatalogoView.swift
//  CineClub
//

import SwiftUI

struct CatalogoView: View {
    @ObservedObject var viewModel: CatalogoViewModel
    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    @State private var showFilterSheet: Bool = false
    @State private var searchTask: Task<Void, Never>?

    private let gridColumns: [GridItem] = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        headerBar
                        searchAndFilterBar
                        genreChipsStrip
                        sectionHeader
                        catalogContent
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
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Pelicula.self) { pelicula in
                PeliculaDetailView(initialPelicula: pelicula, viewModel: viewModel)
            }
            .sheet(isPresented: $showFilterSheet) {
                CatalogoFilterSheet(viewModel: viewModel)
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
                    .preferredColorScheme(.dark)
            }
            .task {
                if viewModel.peliculas.isEmpty {
                    await viewModel.loadInitialData()
                }
            }
            .onChange(of: viewModel.searchText) { _, _ in
                searchTask?.cancel()
                searchTask = Task {
                    try? await Task.sleep(for: .milliseconds(380))
                    guard !Task.isCancelled else { return }
                    await viewModel.fetchPeliculas()
                }
            }
        }
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        HStack(spacing: 12) {
            Button {
                onOpenDrawer()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "line.3.horizontal")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)

                    CineClubLogoView(size: .compact)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Abrir menú lateral")

            Spacer()

            Button {
                onTapProfile()
            } label: {
                AvatarBadgeView(fullName: userName, size: 44)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Search Bar + Filter Button

    private var searchAndFilterBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.textMuted)

                TextField(
                    "",
                    text: $viewModel.searchText,
                    prompt: Text("Título, director o género").foregroundStyle(Theme.textMuted)
                )
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.textPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit {
                    searchTask?.cancel()
                    Task {
                        await viewModel.fetchPeliculas()
                    }
                }

                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(Theme.textMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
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
            .accessibilityLabel("Filtros del catálogo")
        }
    }

    // MARK: - Genre Pills

    private var genreChipsStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(viewModel.generos, id: \.self) { genero in
                    let isSelected = viewModel.selectedGenero == genero

                    Button {
                        Task {
                            await viewModel.selectGenero(genero)
                        }
                    } label: {
                        Text(genero)
                            .font(.system(size: 14, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? .white : Theme.textSecondary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(isSelected ? Theme.accentRed.opacity(0.16) : Color(hex: "#171717"))
                                    .overlay(
                                        Capsule()
                                            .stroke(
                                                isSelected ? Theme.accentRed.opacity(0.8) : Theme.surfaceBorder,
                                                lineWidth: isSelected ? 1.2 : 1
                                            )
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
        .padding(.horizontal, -18)
        .contentMargins(.horizontal, 18, for: .scrollContent)
    }

    // MARK: - Section Header

    private var sectionHeader: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text("SELECCIÓN CINECLUB")
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted)

                Text(sectionTitle)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
            }

            Spacer()

            Button("Ver todo") {
                searchTask?.cancel()
                Task {
                    await viewModel.resetAllFilters()
                }
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Theme.accentRed)
            .buttonStyle(.plain)
        }
        .padding(.top, 4)
    }

    private var sectionTitle: String {
        if !viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Resultados"
        }
        if viewModel.selectedGenero != "Todos" {
            return viewModel.selectedGenero
        }
        return "Películas destacadas"
    }

    // MARK: - Grid / Loading / Error / Empty States

    @ViewBuilder
    private var catalogContent: some View {
        if viewModel.isLoading && viewModel.peliculas.isEmpty {
            LazyVGrid(columns: gridColumns, spacing: 20) {
                ForEach(0..<4, id: \.self) { _ in
                    skeletonCard
                }
            }
        } else if let errorMessage = viewModel.errorMessage, viewModel.peliculas.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 36))
                    .foregroundStyle(Theme.statusRed)

                Text("No se pudo cargar el catálogo")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text(errorMessage)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)

                Button("Reintentar") {
                    Task {
                        await viewModel.loadInitialData()
                    }
                }
                .buttonStyle(CineClubPrimaryButtonStyle())
                .frame(maxWidth: 200)
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
        } else if viewModel.peliculas.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "film.stack")
                    .font(.system(size: 38))
                    .foregroundStyle(Theme.textMuted)

                Text("Sin coincidencias")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text("No encontramos películas con los filtros actuales.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)

                Button("Limpiar filtros") {
                    Task {
                        await viewModel.resetAllFilters()
                    }
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.accentRed)
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 52)
        } else {
            LazyVGrid(columns: gridColumns, spacing: 20) {
                ForEach(viewModel.peliculas) { pelicula in
                    NavigationLink(value: pelicula) {
                        PeliculaCardView(pelicula: pelicula)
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
                        .padding(.top, 8)
                }
            }
        }
    }

    private var skeletonCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.surface)
                .aspectRatio(2.0 / 3.0, contentMode: .fit)
                .overlay(
                    ProgressView()
                        .tint(Theme.textMuted)
                )

            RoundedRectangle(cornerRadius: 4)
                .fill(Theme.surface)
                .frame(height: 16)
                .frame(maxWidth: 130)

            RoundedRectangle(cornerRadius: 4)
                .fill(Theme.surface)
                .frame(height: 12)
                .frame(maxWidth: 90)
        }
    }
}

// MARK: - Movie Poster Card

private struct PeliculaCardView: View {
    let pelicula: Pelicula

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Poster Container (2:3 aspect ratio)
            ZStack(alignment: .topTrailing) {
                Color(hex: "#1A1A1A")
                    .aspectRatio(2.0 / 3.0, contentMode: .fit)
                    .overlay {
                        AsyncImage(url: pelicula.resolvedPosterURL) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                            case .empty:
                                posterPlaceholder(showSpinner: pelicula.resolvedPosterURL != nil)
                            case .failure:
                                posterPlaceholder(showSpinner: false)
                            @unknown default:
                                posterPlaceholder(showSpinner: false)
                            }
                        }
                    }
                    .clipped()

                AvailabilityPillView(isAvailable: pelicula.estaDisponible)
                    .padding(10)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Theme.surfaceBorder, lineWidth: 1)
            )

            // Title & Metadata Row
            VStack(alignment: .leading, spacing: 4) {
                Text(pelicula.titulo)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    Text(metadataLine)
                        .font(.system(size: 12.5, weight: .regular))
                        .foregroundStyle(Theme.textMuted)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    HStack(spacing: 3) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(Color(hex: "#F5C518"))

                        Text(pelicula.formattedRating)
                            .font(.system(size: 12.5, weight: .semibold).monospaced())
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
            }
        }
    }

    private var metadataLine: String {
        if pelicula.anio > 0 {
            return "\(pelicula.anio) · \(pelicula.genero)"
        }
        return pelicula.genero
    }

    private func posterPlaceholder(showSpinner: Bool) -> some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#222222"), Color(hex: "#151515")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if showSpinner {
                ProgressView()
                    .tint(Theme.textMuted)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "film")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(Theme.textMuted.opacity(0.7))
                    Text(pelicula.titulo)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textMuted)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 12)
                }
            }
        }
    }
}

// MARK: - Filter Sheet

private struct CatalogoFilterSheet: View {
    @ObservedObject var viewModel: CatalogoViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var draftOnlyAvailable: Bool = false
    @State private var draftOrden: CatalogoSortOption = .defecto
    @State private var draftDirector: String = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        // Availability Toggle
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Solo disponibles")
                                    .font(Theme.Typography.headline)
                                    .foregroundStyle(Theme.textPrimary)
                                Text("Mostrar únicamente películas con stock en mostrador")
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

                        // Sort Order Chips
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

                        // Optional Director Filter
                        VStack(alignment: .leading, spacing: 10) {
                            Text("DIRECTOR")
                                .font(Theme.Typography.sectionKicker)
                                .tracking(1.4)
                                .foregroundStyle(Theme.textMuted)

                            CineClubInputField(
                                icon: "megaphone",
                                placeholder: "Filtrar por nombre del director",
                                text: $draftDirector,
                                autocapitalization: .words
                            )
                        }

                        // Actions
                        HStack(spacing: 12) {
                            Button("Limpiar") {
                                draftOnlyAvailable = false
                                draftOrden = .defecto
                                draftDirector = ""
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

                            Button("Aplicar filtros") {
                                viewModel.onlyAvailable = draftOnlyAvailable
                                viewModel.selectedOrden = draftOrden
                                viewModel.directorFilter = draftDirector
                                dismiss()
                                Task {
                                    await viewModel.fetchPeliculas()
                                }
                            }
                            .buttonStyle(CineClubPrimaryButtonStyle())
                        }
                        .padding(.top, 4)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Filtrar catálogo")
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
                draftOnlyAvailable = viewModel.onlyAvailable
                draftOrden = viewModel.selectedOrden
                draftDirector = viewModel.directorFilter
            }
        }
    }
}

#Preview {
    let vm = CatalogoViewModel()
    vm.peliculas = Pelicula.previewSamples
    vm.generos = ["Todos", "Acción", "Drama", "Terror", "Suspenso"]
    return CatalogoView(
        viewModel: vm,
        userName: "Laura Mendoza",
        onOpenDrawer: {},
        onTapProfile: {}
    )
    .preferredColorScheme(.dark)
}
