//
//  MisRentasViewModel.swift
//  CineClub
//

import Combine
import Foundation

@MainActor
final class MisRentasViewModel: ObservableObject {
    @Published var rentas: [Renta] = []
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

    // MARK: - GET /usuarios/{id}/rentas

    func fetchRentas(userId: Int, estado: RentaEstado? = nil) async {
        guard userId > 0 else { return }

        let targetEstado = estado ?? selectedEstado
        selectedEstado = targetEstado
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let queryItems = [URLQueryItem(name: "estado", value: targetEstado.queryValue)]
            let fetched: [Renta] = try await networkManager.request(
                endpoint: "/usuarios/\(userId)/rentas",
                method: .get,
                queryItems: queryItems
            )
            rentas = fetched
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
