//
//  MisRentasViewModel.swift
//  CineClub
//

import Combine
import Foundation

@MainActor
final class MisRentasViewModel: ObservableObject {
    @Published var rentas: [Renta] = []
    @Published var peliculas: [Pelicula] = []
    @Published var selectedEstado: RentaEstado = .activa
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
    }

    var filteredRentas: [Renta] {
        rentas.filter { $0.estado == selectedEstado }
    }

    func posterAssetName(for renta: Renta) -> String {
        PosterImageView.resolveAssetName(
            directFileName: renta.posterURL,
            peliculaId: renta.idPelicula,
            tituloPelicula: renta.tituloPelicula,
            catalog: peliculas
        )
    }

    // MARK: - GET /usuarios/{id}/rentas (+ cached GET /peliculas for poster lookup)

    func fetchRentas(userId: Int, estado: RentaEstado? = nil) async {
        guard userId > 0 else { return }

        let targetEstado = estado ?? selectedEstado
        selectedEstado = targetEstado
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let queryItems = [URLQueryItem(name: "estado", value: targetEstado.queryValue)]
            async let rentasTask: [Renta] = networkManager.request(
                endpoint: "/usuarios/\(userId)/rentas",
                method: .get,
                queryItems: queryItems
            )

            if peliculas.isEmpty {
                async let peliculasTask: [Pelicula]? = try? networkManager.request(
                    endpoint: "/peliculas",
                    method: .get
                )
                let (fetchedRentas, fetchedPeliculas) = try await (rentasTask, peliculasTask)
                rentas = fetchedRentas
                if let fetchedPeliculas {
                    peliculas = fetchedPeliculas
                }
            } else {
                rentas = try await rentasTask
            }
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
