//
//  AdminReseniasViewModel.swift
//  CineClub
//

import Combine
import Foundation

@MainActor
final class AdminReseniasViewModel: ObservableObject {
    @Published var resenias: [Resenia] = []
    @Published var peliculas: [Pelicula] = []
    @Published var usuarios: [UserProfile] = []
    @Published var searchText: String = ""

    @Published var isLoading: Bool = false
    @Published var isDeleting: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
    }

    var countLabel: String {
        let count = resenias.count
        return count == 1 ? "1 RESEÑA PUBLICADA" : "\(count) RESEÑAS PUBLICADAS"
    }

    var filteredResenias: [Resenia] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return resenias }
        return resenias.filter { resenia in
            movieTitle(for: resenia).lowercased().contains(query)
                || authorName(for: resenia).lowercased().contains(query)
                || resenia.comentario.lowercased().contains(query)
        }
    }

    func movieTitle(for resenia: Resenia) -> String {
        if let title = resenia.tituloPelicula?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty {
            return title
        }
        if let movie = peliculas.first(where: { $0.id == resenia.idPelicula }) {
            return movie.titulo
        }
        return "Película #\(resenia.idPelicula)"
    }

    func authorName(for resenia: Resenia) -> String {
        if resenia.nombreUsuario != "Miembro CineClub", !resenia.nombreUsuario.isEmpty {
            return resenia.nombreUsuario
        }
        if let user = usuarios.first(where: { $0.id == resenia.idUsuario }), !user.nombreCompleto.isEmpty {
            return user.nombreCompleto
        }
        return resenia.nombreUsuario
    }

    func posterSource(for resenia: Resenia) -> String? {
        if let source = resenia.posterURL?.trimmingCharacters(in: .whitespacesAndNewlines), !source.isEmpty {
            return source
        }
        return peliculas.first(where: { $0.id == resenia.idPelicula })?.posterURL
    }

    func posterURL(for resenia: Resenia) -> URL? {
        if let url = resenia.resolvedPosterURL {
            return url
        }
        return peliculas.first(where: { $0.id == resenia.idPelicula })?.resolvedPosterURL
    }

    // MARK: - GET /resenias

    func fetchResenias() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let reviewsTask: [Resenia] = networkManager.request(endpoint: "/resenias", method: .get)
            async let moviesTask: [Pelicula]? = try? networkManager.request(endpoint: "/peliculas", method: .get)
            async let usersTask: [UserProfile]? = try? networkManager.request(endpoint: "/usuarios", method: .get)

            let (loadedReviews, loadedMovies, loadedUsers) = try await (reviewsTask, moviesTask, usersTask)
            resenias = loadedReviews
            if let loadedMovies { peliculas = loadedMovies }
            if let loadedUsers { usuarios = loadedUsers }
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - DELETE /resenias/{id}?idEmpleado={id}

    func deleteResenia(id: Int, idEmpleado: Int) async -> Bool {
        guard idEmpleado > 0 else {
            errorMessage = "Sesión de empleado inválida."
            return false
        }

        errorMessage = nil
        successMessage = nil
        isDeleting = true
        defer { isDeleting = false }

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/resenias/\(id)",
                method: .delete,
                queryItems: [URLQueryItem(name: "idEmpleado", value: "\(idEmpleado)")]
            )
            resenias.removeAll { $0.id == id }
            successMessage = "Reseña eliminada por moderación."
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
