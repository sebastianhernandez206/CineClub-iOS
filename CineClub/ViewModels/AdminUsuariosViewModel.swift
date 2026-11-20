//
//  AdminUsuariosViewModel.swift
//  CineClub
//

import Combine
import Foundation

@MainActor
final class AdminUsuariosViewModel: ObservableObject {
    @Published var usuarios: [UserProfile] = []
    @Published var searchText: String = ""

    @Published var isLoading: Bool = false
    @Published var isSubmitting: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
    }

    var activeCountLabel: String {
        let count = usuarios.filter(\.activo).count
        return count == 1 ? "1 REGISTRO ACTIVO" : "\(count) REGISTROS ACTIVOS"
    }

    var filteredUsuarios: [UserProfile] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return usuarios }
        return usuarios.filter { user in
            user.nombreCompleto.lowercased().contains(query)
                || user.correo.lowercased().contains(query)
        }
    }

    // MARK: - GET /usuarios

    func fetchUsuarios(nombre: String? = nil) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let trimmed = (nombre ?? searchText).trimmingCharacters(in: .whitespacesAndNewlines)
        let queryItems: [URLQueryItem]? = trimmed.isEmpty ? nil : [URLQueryItem(name: "nombre", value: trimmed)]

        do {
            let items: [UserProfile] = try await networkManager.request(
                endpoint: "/usuarios",
                method: .get,
                queryItems: queryItems
            )
            usuarios = items
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - POST /usuarios

    func createUsuario(nombreCompleto: String, correo: String, password: String) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        let payload = CreateUserRequest(
            nombreCompleto: nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines),
            correo: correo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            password: password
        )

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/usuarios",
                method: .post,
                body: payload
            )
            successMessage = "Usuario \"\(payload.nombreCompleto)\" registrado."
            await fetchUsuarios()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - PUT /usuarios/{id}

    func updateUsuario(id: Int, nombreCompleto: String, correo: String, password: String?) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        let trimmedPassword = password?.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload = UpdateUserProfileRequest(
            nombreCompleto: nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines),
            correo: correo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            password: (trimmedPassword?.isEmpty ?? true) ? nil : trimmedPassword
        )

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/usuarios/\(id)",
                method: .put,
                body: payload
            )
            successMessage = "Datos de \"\(payload.nombreCompleto)\" actualizados."
            await fetchUsuarios()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - DELETE /usuarios/{id}

    func deleteUsuario(id: Int) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/usuarios/\(id)",
                method: .delete
            )
            usuarios.removeAll { $0.id == id }
            successMessage = "Usuario eliminado."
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
