//
//  AdminPeliculasViewModel.swift
//  CineClub
//

import Combine
import Foundation

@MainActor
final class AdminPeliculasViewModel: ObservableObject {
    @Published var peliculas: [Pelicula] = []
    @Published var generos: [String] = ["Todos"]
    @Published var searchText: String = ""
    @Published var selectedGenero: String = "Todos"
    @Published var onlyAvailable: Bool = false
    @Published var selectedOrden: CatalogoSortOption = .defecto

    @Published var isLoading: Bool = false
    @Published var isSubmitting: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
    }

    var catalogCountLabel: String {
        let count = peliculas.count
        return count == 1 ? "1 TÍTULO EN CATÁLOGO" : "\(count) TÍTULOS EN CATÁLOGO"
    }

    var hasActiveFilters: Bool {
        selectedGenero != "Todos" || onlyAvailable || selectedOrden != .defecto
    }

    var activeFiltersCount: Int {
        var count = 0
        if selectedGenero != "Todos" { count += 1 }
        if onlyAvailable { count += 1 }
        if selectedOrden != .defecto { count += 1 }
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
            var unique: [String] = ["Todos"]
            for item in apiGenres {
                let trimmed = item.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty && !unique.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
                    unique.append(trimmed)
                }
            }
            generos = unique
        } catch {
            print("⚠️ [AdminPeliculasViewModel] No se pudieron cargar géneros: \(error.localizedDescription)")
        }
    }

    // MARK: - GET /peliculas

    func fetchPeliculas() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let trimmedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        var queryItems: [URLQueryItem] = []

        if !trimmedSearch.isEmpty {
            queryItems.append(URLQueryItem(name: "titulo", value: trimmedSearch))
        }
        if selectedGenero != "Todos" {
            queryItems.append(URLQueryItem(name: "genero", value: selectedGenero))
        }
        if onlyAvailable {
            queryItems.append(URLQueryItem(name: "disponibles", value: "true"))
        }
        if selectedOrden != .defecto {
            queryItems.append(URLQueryItem(name: "orden", value: selectedOrden.rawValue))
        }

        do {
            let items: [Pelicula] = try await networkManager.request(
                endpoint: "/peliculas",
                method: .get,
                queryItems: queryItems.isEmpty ? nil : queryItems
            )
            peliculas = items
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func resetFilters() async {
        searchText = ""
        selectedGenero = "Todos"
        onlyAvailable = false
        selectedOrden = .defecto
        await fetchPeliculas()
    }

    // MARK: - POST /peliculas

    func createPelicula(_ payload: PeliculaUpsertRequest) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/peliculas",
                method: .post,
                body: payload
            )
            successMessage = "Película \"\(payload.titulo)\" creada correctamente."
            await loadInitialData()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - PUT /peliculas/{id}

    func updatePelicula(id: Int, payload: PeliculaUpsertRequest) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/peliculas/\(id)",
                method: .put,
                body: payload
            )
            successMessage = "Película \"\(payload.titulo)\" actualizada."
            await fetchPeliculas()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - PATCH /peliculas/{id}/stock

    func updateStock(id: Int, cantidad: Int) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        let safeStock = max(0, cantidad)

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/peliculas/\(id)/stock",
                method: .patch,
                body: UpdateStockRequest(cantidad: safeStock)
            )
            successMessage = "Stock actualizado a \(safeStock) \(safeStock == 1 ? "copia" : "copias")."
            await fetchPeliculas()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - DELETE /peliculas/{id}

    func deletePelicula(id: Int) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/peliculas/\(id)",
                method: .delete
            )
            peliculas.removeAll { $0.id == id }
            successMessage = "Película eliminada del catálogo."
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func clearMessages() {
        errorMessage = nil
        successMessage = nil
    }
}
