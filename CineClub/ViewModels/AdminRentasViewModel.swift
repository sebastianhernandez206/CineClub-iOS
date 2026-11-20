//
//  AdminRentasViewModel.swift
//  CineClub
//

import Combine
import Foundation

// MARK: - Estado Filter

enum AdminRentaEstadoFilter: String, CaseIterable, Identifiable, Sendable {
    case todas = "todas"
    case activas = "activas"
    case vencidas = "vencidas"
    case devueltas = "devueltas"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .todas: return "Todas"
        case .activas: return "Activas"
        case .vencidas: return "Vencidas"
        case .devueltas: return "Devueltas"
        }
    }

    var queryValue: String? {
        self == .todas ? nil : rawValue
    }
}

// MARK: - AdminRentasViewModel

@MainActor
final class AdminRentasViewModel: ObservableObject {
    @Published var rentas: [Renta] = []
    @Published var searchText: String = ""
    @Published var selectedFilter: AdminRentaEstadoFilter = .todas

    // Cached lookups for client names / movie posters / wizard steps
    @Published var usuarios: [UserProfile] = []
    @Published var peliculasDisponibles: [Pelicula] = []
    @Published var todasPeliculas: [Pelicula] = []

    @Published var isLoading: Bool = false
    @Published var isSubmitting: Bool = false
    @Published var isLoadingWizardData: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
    }

    // MARK: - Computed Metrics & Filtering

    var activasCount: Int {
        rentas.filter { $0.estado == .activa && !$0.isEffectivelyOverdue }.count
    }

    var vencidasCount: Int {
        rentas.filter { $0.estado == .vencida || $0.isEffectivelyOverdue }.count
    }

    var headerSummaryLabel: String {
        "\(activasCount) ACTIVAS · \(vencidasCount) VENCIDAS"
    }

    var filteredRentas: [Renta] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return rentas.filter { renta in
            let matchesEstado: Bool
            switch selectedFilter {
            case .todas:
                matchesEstado = true
            case .activas:
                matchesEstado = renta.estado == .activa
            case .vencidas:
                matchesEstado = renta.estado == .vencida || renta.isEffectivelyOverdue
            case .devueltas:
                matchesEstado = renta.estado == .devuelta
            }

            guard matchesEstado else { return false }
            guard !query.isEmpty else { return true }

            let clientName = clienteName(for: renta).lowercased()
            let movieTitle = peliculaTitle(for: renta).lowercased()
            let folio = renta.displayFolio.lowercased()
            let numericId = "\(renta.id)"

            return clientName.contains(query)
                || movieTitle.contains(query)
                || folio.contains(query)
                || numericId.contains(query)
        }
    }

    var pendingReturnRentas: [Renta] {
        rentas
            .filter { $0.estado != .devuelta }
            .sorted { lhs, rhs in
                if lhs.isEffectivelyOverdue != rhs.isEffectivelyOverdue {
                    return lhs.isEffectivelyOverdue && !rhs.isEffectivelyOverdue
                }
                return lhs.overdueDaysCount > rhs.overdueDaysCount
            }
    }

    func clienteName(for renta: Renta) -> String {
        if let name = renta.nombreUsuario?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            return name
        }
        if let user = usuarios.first(where: { $0.id == renta.idUsuario }), !user.nombreCompleto.isEmpty {
            return user.nombreCompleto
        }
        return renta.idUsuario > 0 ? "Usuario #\(renta.idUsuario)" : "Cliente"
    }

    func peliculaTitle(for renta: Renta) -> String {
        if !renta.tituloPelicula.hasPrefix("Película #") {
            return renta.tituloPelicula
        }
        if let movie = todasPeliculas.first(where: { $0.id == renta.idPelicula }) {
            return movie.titulo
        }
        return renta.tituloPelicula
    }

    func posterSource(for renta: Renta) -> String? {
        if let source = renta.posterURL?.trimmingCharacters(in: .whitespacesAndNewlines), !source.isEmpty {
            return source
        }
        return todasPeliculas.first(where: { $0.id == renta.idPelicula })?.posterURL
    }

    func resolvedPosterURL(for renta: Renta) -> URL? {
        if let url = renta.resolvedPosterURL {
            return url
        }
        return todasPeliculas.first(where: { $0.id == renta.idPelicula })?.resolvedPosterURL
    }

    // MARK: - GET /rentas

    func fetchRentas(estado: AdminRentaEstadoFilter? = nil) async {
        if let estado {
            selectedFilter = estado
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        var queryItems: [URLQueryItem]? = nil
        if let value = selectedFilter.queryValue {
            queryItems = [URLQueryItem(name: "estado", value: value)]
        }

        do {
            async let rentasTask: [Renta] = networkManager.request(
                endpoint: "/rentas",
                method: .get,
                queryItems: queryItems
            )
            async let usersTask: [UserProfile]? = try? networkManager.request(endpoint: "/usuarios", method: .get)
            async let moviesTask: [Pelicula]? = try? networkManager.request(endpoint: "/peliculas", method: .get)

            let (fetchedRentas, fetchedUsers, fetchedMovies) = try await (rentasTask, usersTask, moviesTask)
            rentas = fetchedRentas
            if let fetchedUsers { usuarios = fetchedUsers }
            if let fetchedMovies { todasPeliculas = fetchedMovies }
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Wizard Data (GET /usuarios & GET /peliculas?disponibles=true)

    func loadWizardData() async {
        isLoadingWizardData = true
        defer { isLoadingWizardData = false }

        async let usersResult: [UserProfile]? = try? networkManager.request(
            endpoint: "/usuarios",
            method: .get
        )
        async let moviesResult: [Pelicula]? = try? networkManager.request(
            endpoint: "/peliculas",
            method: .get,
            queryItems: [URLQueryItem(name: "disponibles", value: "true")]
        )

        let (loadedUsers, loadedMovies) = await (usersResult, moviesResult)
        if let loadedUsers {
            usuarios = loadedUsers
        }
        if let loadedMovies {
            peliculasDisponibles = loadedMovies.filter { $0.estaDisponible }
        }
    }

    // MARK: - GET /rentas/{id}

    func fetchRentaDetail(id: Int) async -> Renta? {
        do {
            let detail: Renta = try await networkManager.request(
                endpoint: "/rentas/\(id)",
                method: .get
            )
            return detail
        } catch {
            print("⚠️ [AdminRentasViewModel] Error al cargar detalle de renta \(id): \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: - POST /rentas

    func createRenta(idPelicula: Int, idUsuario: Int, idEmpleado: Int) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        let payload = CreateRentaRequest(
            idPelicula: idPelicula,
            idUsuario: idUsuario,
            idEmpleado: idEmpleado
        )

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/rentas",
                method: .post,
                body: payload
            )
            successMessage = "Préstamo registrado correctamente."
            await fetchRentas()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - PATCH /rentas/{id}/devolucion

    func registrarDevolucion(id: Int) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/rentas/\(id)/devolucion",
                method: .patch
            )
            successMessage = "Devolución registrada correctamente."
            await fetchRentas()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - PATCH /rentas/{id}/cancelar-devolucion

    func cancelarDevolucion(id: Int) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/rentas/\(id)/cancelar-devolucion",
                method: .patch
            )
            successMessage = "Devolución revertida. La renta volvió a estar activa."
            await fetchRentas()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - PUT /rentas/{id} (Prórroga)

    func aplicarProrroga(id: Int, nuevaFechaLimite: Date) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        let payload = UpdateRentaProrrogaRequest(nuevaFechaLimite: nuevaFechaLimite)

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/rentas/\(id)",
                method: .put,
                body: payload
            )
            successMessage = "Prórroga aplicada correctamente."
            await fetchRentas()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - DELETE /rentas/{id}

    func deleteRenta(id: Int) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/rentas/\(id)",
                method: .delete
            )
            rentas.removeAll { $0.id == id }
            successMessage = "Renta eliminada del historial."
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
