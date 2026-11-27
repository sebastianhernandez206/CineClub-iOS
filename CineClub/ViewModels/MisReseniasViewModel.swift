//
//  MisReseniasViewModel.swift
//  CineClub
//

import Combine
import Foundation

@MainActor
final class MisReseniasViewModel: ObservableObject {
    @Published var resenias: [Resenia] = []
    @Published var peliculas: [Pelicula] = []
    @Published var isLoading: Bool = false
    @Published var isMutating: Bool = false
    @Published var errorMessage: String?
    @Published var feedbackMessage: String?

    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
    }

    var publicationsCountLabel: String {
        let count = resenias.count
        return count == 1 ? "1 PUBLICACIÓN" : "\(count) PUBLICACIONES"
    }

    func movieTitle(for resenia: Resenia) -> String {
        if let title = resenia.tituloPelicula?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty {
            return title
        }
        if let matched = peliculas.first(where: { $0.id == resenia.idPelicula }) {
            return matched.titulo
        }
        return "Película #\(resenia.idPelicula)"
    }

    func posterAssetName(for resenia: Resenia) -> String {
        PosterImageView.resolveAssetName(
            directFileName: resenia.posterURL,
            peliculaId: resenia.idPelicula,
            tituloPelicula: resenia.tituloPelicula,
            catalog: peliculas
        )
    }

    // MARK: - GET /usuarios/{id}/resenias (+ cached GET /peliculas for poster lookup)

    func fetchResenias(userId: Int) async {
        guard userId > 0 else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let reviewsTask: [Resenia] = networkManager.request(
                endpoint: "/usuarios/\(userId)/resenias",
                method: .get
            )

            if peliculas.isEmpty {
                async let peliculasTask: [Pelicula]? = try? networkManager.request(
                    endpoint: "/peliculas",
                    method: .get
                )
                let (fetchedReviews, fetchedPeliculas) = try await (reviewsTask, peliculasTask)
                resenias = fetchedReviews
                if let fetchedPeliculas {
                    peliculas = fetchedPeliculas
                }
            } else {
                resenias = try await reviewsTask
            }
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - PUT /resenias/{id}

    func updateResenia(id: Int, userId: Int, comentario: String, rating: Int) async -> Bool {
        errorMessage = nil
        feedbackMessage = nil

        let trimmed = comentario.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "El comentario no puede estar vacío."
            return false
        }

        isMutating = true
        defer { isMutating = false }

        let payload = UpdateReseniaRequest(
            comentario: trimmed,
            rating: max(1, min(5, rating))
        )

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/resenias/\(id)",
                method: .put,
                body: payload
            )
            feedbackMessage = "Reseña actualizada correctamente."
            await fetchResenias(userId: userId)
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - DELETE /resenias/{id}?idUsuario={id}

    func deleteResenia(id: Int, userId: Int) async {
        guard userId > 0 else { return }

        errorMessage = nil
        feedbackMessage = nil
        isMutating = true
        defer { isMutating = false }

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/resenias/\(id)",
                method: .delete,
                queryItems: [URLQueryItem(name: "idUsuario", value: "\(userId)")]
            )
            resenias.removeAll { $0.id == id }
            feedbackMessage = "Reseña eliminada."
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func clearMessages() {
        errorMessage = nil
        feedbackMessage = nil
    }
}
