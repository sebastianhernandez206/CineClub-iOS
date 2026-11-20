//
//  CatalogoViewModel.swift
//  CineClub
//

import Combine
import Foundation

// MARK: - Sort Options

enum CatalogoSortOption: String, CaseIterable, Identifiable, Sendable {
    case defecto = ""
    case mejorCalificadas = "rating"
    case masRecientes = "anio"
    case tituloAZ = "titulo"
    case precioMenor = "precio"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .defecto: return "Destacadas"
        case .mejorCalificadas: return "Mejor calificadas"
        case .masRecientes: return "Más recientes"
        case .tituloAZ: return "Título (A–Z)"
        case .precioMenor: return "Precio semanal"
        }
    }
}

// MARK: - CatalogoViewModel

@MainActor
final class CatalogoViewModel: ObservableObject {
    // MARK: - Catalog State
    @Published var peliculas: [Pelicula] = []
    @Published var generos: [String] = ["Todos"]
    @Published var selectedGenero: String = "Todos"
    @Published var searchText: String = ""
    @Published var directorFilter: String = ""
    @Published var onlyAvailable: Bool = false
    @Published var selectedOrden: CatalogoSortOption = .defecto

    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    // MARK: - Detail & Reviews State
    @Published var selectedPeliculaDetail: Pelicula?
    @Published var resenias: [Resenia] = []
    @Published var isLoadingDetail: Bool = false
    @Published var isSubmittingReview: Bool = false
    @Published var detailErrorMessage: String?
    @Published var reviewSuccessMessage: String?

    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
    }

    var hasActiveFilters: Bool {
        onlyAvailable
            || selectedOrden != .defecto
            || !directorFilter.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var activeFiltersCount: Int {
        var count = 0
        if onlyAvailable { count += 1 }
        if selectedOrden != .defecto { count += 1 }
        if !directorFilter.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { count += 1 }
        return count
    }

    // MARK: - Initial Load

    func loadInitialData() async {
        async let genresTask: Void = fetchGeneros()
        async let moviesTask: Void = fetchPeliculas()
        _ = await (genresTask, moviesTask)
    }

    // MARK: - GET /peliculas/generos

    func fetchGeneros() async {
        do {
            let apiGenres: [String] = try await networkManager.request(
                endpoint: "/peliculas/generos",
                method: .get
            )
            let cleaned = apiGenres
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty && $0.caseInsensitiveCompare("Todos") != .orderedSame }

            var uniqueGenres: [String] = ["Todos"]
            for genre in cleaned where !uniqueGenres.contains(where: { $0.caseInsensitiveCompare(genre) == .orderedSame }) {
                uniqueGenres.append(genre)
            }
            generos = uniqueGenres
        } catch {
            // Keep default ["Todos"] if genres endpoint fails transiently
            print("⚠️ [CatalogoViewModel] No se pudieron cargar los géneros: \(error.localizedDescription)")
        }
    }

    // MARK: - GET /peliculas

    func fetchPeliculas(
        titulo: String? = nil,
        genero: String? = nil,
        director: String? = nil,
        disponibles: Bool? = nil,
        orden: String? = nil
    ) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let resolvedSearch = (titulo ?? searchText).trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedGenero = genero ?? (selectedGenero == "Todos" ? nil : selectedGenero)
        let resolvedDirector = (director ?? directorFilter).trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedDisponibles = disponibles ?? (onlyAvailable ? true : nil)
        let resolvedOrden = orden ?? (selectedOrden == .defecto ? nil : selectedOrden.rawValue)

        // If user typed a genre name directly in the search bar while on "Todos", match it smartly
        let matchedGenreFromSearch: String? = {
            guard resolvedGenero == nil, !resolvedSearch.isEmpty else { return nil }
            return generos.first(where: {
                $0 != "Todos" && $0.caseInsensitiveCompare(resolvedSearch) == .orderedSame
            })
        }()

        let effectiveTitulo = matchedGenreFromSearch == nil ? resolvedSearch : ""
        let effectiveGenero = resolvedGenero ?? matchedGenreFromSearch

        do {
            let items = buildQueryItems(
                titulo: effectiveTitulo.isEmpty ? nil : effectiveTitulo,
                genero: effectiveGenero,
                director: resolvedDirector.isEmpty ? nil : resolvedDirector,
                disponibles: resolvedDisponibles,
                orden: resolvedOrden
            )

            var results: [Pelicula] = try await networkManager.request(
                endpoint: "/peliculas",
                method: .get,
                queryItems: items.isEmpty ? nil : items
            )

            // Fallback: if searching by text in the unified bar returned empty and no explicit director filter was set,
            // retry treating the search text as a director query so "Título, director o género" works seamlessly.
            if results.isEmpty, !effectiveTitulo.isEmpty, resolvedDirector.isEmpty {
                let directorItems = buildQueryItems(
                    titulo: nil,
                    genero: effectiveGenero,
                    director: effectiveTitulo,
                    disponibles: resolvedDisponibles,
                    orden: resolvedOrden
                )
                if let directorResults: [Pelicula] = try? await networkManager.request(
                    endpoint: "/peliculas",
                    method: .get,
                    queryItems: directorItems
                ), !directorResults.isEmpty {
                    results = directorResults
                }
            }

            peliculas = results
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func selectGenero(_ genero: String) async {
        selectedGenero = genero
        await fetchPeliculas()
    }

    func resetAllFilters() async {
        searchText = ""
        selectedGenero = "Todos"
        directorFilter = ""
        onlyAvailable = false
        selectedOrden = .defecto
        await fetchPeliculas()
    }

    // MARK: - GET /peliculas/{id} & GET /peliculas/{id}/resenias

    func loadPeliculaDetail(pelicula: Pelicula) async {
        selectedPeliculaDetail = pelicula
        detailErrorMessage = nil
        reviewSuccessMessage = nil
        isLoadingDetail = true
        defer { isLoadingDetail = false }

        async let detailResult: Pelicula? = fetchPeliculaById(pelicula.id)
        async let reviewsResult: [Resenia]? = fetchResenias(peliculaId: pelicula.id)

        if let updatedMovie = await detailResult {
            selectedPeliculaDetail = updatedMovie
        }

        if let fetchedReviews = await reviewsResult {
            resenias = fetchedReviews
        }
    }

    private func fetchPeliculaById(_ id: Int) async -> Pelicula? {
        do {
            return try await networkManager.request(
                endpoint: "/peliculas/\(id)",
                method: .get
            )
        } catch {
            print("⚠️ [CatalogoViewModel] Error al cargar detalle de película \(id): \(error.localizedDescription)")
            return nil
        }
    }

    private func fetchResenias(peliculaId: Int) async -> [Resenia]? {
        do {
            return try await networkManager.request(
                endpoint: "/peliculas/\(peliculaId)/resenias",
                method: .get
            )
        } catch let apiError as APIError {
            detailErrorMessage = apiError.localizedDescription
            return nil
        } catch {
            detailErrorMessage = error.localizedDescription
            return nil
        }
    }

    // MARK: - POST /resenias

    func submitResenia(idPelicula: Int, idUsuario: Int, comentario: String, rating: Int) async -> Bool {
        detailErrorMessage = nil
        reviewSuccessMessage = nil

        let trimmedComment = comentario.trimmingCharacters(in: .whitespacesAndNewlines)
        guard idUsuario > 0 else {
            detailErrorMessage = "Inicia sesión nuevamente para publicar una reseña."
            return false
        }

        guard !trimmedComment.isEmpty else {
            detailErrorMessage = "Escribe un comentario antes de publicar tu reseña."
            return false
        }

        isSubmittingReview = true
        defer { isSubmittingReview = false }

        let payload = CreateReseniaRequest(
            idPelicula: idPelicula,
            idUsuario: idUsuario,
            comentario: trimmedComment,
            rating: max(1, min(5, rating))
        )

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/resenias",
                method: .post,
                body: payload
            )

            reviewSuccessMessage = "¡Tu reseña se publicó correctamente!"

            // Refresh reviews and movie rating after posting
            if let updatedReviews = await fetchResenias(peliculaId: idPelicula) {
                resenias = updatedReviews
            }
            if let updatedMovie = await fetchPeliculaById(idPelicula) {
                selectedPeliculaDetail = updatedMovie
                if let index = peliculas.firstIndex(where: { $0.id == updatedMovie.id }) {
                    peliculas[index] = updatedMovie
                }
            }
            return true
        } catch let apiError as APIError {
            detailErrorMessage = apiError.localizedDescription
            return false
        } catch {
            detailErrorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - Query Builder

    private func buildQueryItems(
        titulo: String?,
        genero: String?,
        director: String?,
        disponibles: Bool?,
        orden: String?
    ) -> [URLQueryItem] {
        var items: [URLQueryItem] = []

        if let titulo, !titulo.isEmpty {
            items.append(URLQueryItem(name: "titulo", value: titulo))
        }
        if let genero, !genero.isEmpty {
            items.append(URLQueryItem(name: "genero", value: genero))
        }
        if let director, !director.isEmpty {
            items.append(URLQueryItem(name: "director", value: director))
        }
        if let disponibles {
            items.append(URLQueryItem(name: "disponibles", value: disponibles ? "true" : "false"))
        }
        if let orden, !orden.isEmpty {
            items.append(URLQueryItem(name: "orden", value: orden))
        }

        return items
    }
}
