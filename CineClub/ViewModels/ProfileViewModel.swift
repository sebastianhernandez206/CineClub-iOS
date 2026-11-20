//
//  ProfileViewModel.swift
//  CineClub
//

import Combine
import SwiftUI

@MainActor
final class ProfileViewModel: ObservableObject {
    @AppStorage("userId") private var storedUserId: Int = 0
    @AppStorage("userName") private var storedUserName: String = ""
    @AppStorage("userEmail") private var storedUserEmail: String = ""

    @Published var nombreCompleto: String = ""
    @Published var correo: String = ""
    @Published var nuevaPassword: String = ""
    @Published var memberSinceText: String = "Miembro CineClub"

    @Published var isLoading: Bool = false
    @Published var isSaving: Bool = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
        self.nombreCompleto = storedUserName
        self.correo = storedUserEmail
    }

    // MARK: - GET /usuarios/{id}

    func loadProfile() async {
        let userId = storedUserId
        guard userId > 0 else { return }

        // Pre-fill immediately with persisted session values while fetching fresh data
        if nombreCompleto.isEmpty { nombreCompleto = storedUserName }
        if correo.isEmpty { correo = storedUserEmail }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let profile: UserProfile = try await networkManager.request(
                endpoint: "/usuarios/\(userId)",
                method: .get
            )
            if !profile.nombreCompleto.isEmpty {
                nombreCompleto = profile.nombreCompleto
                storedUserName = profile.nombreCompleto
            }
            if !profile.correo.isEmpty {
                correo = profile.correo
                storedUserEmail = profile.correo
            }
            memberSinceText = profile.memberSinceText
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - PUT /usuarios/{id}

    func saveChanges() async {
        errorMessage = nil
        successMessage = nil

        let userId = storedUserId
        guard userId > 0 else {
            errorMessage = "No se encontró una sesión activa."
            return
        }

        let trimmedName = nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = correo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedPassword = nuevaPassword.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedName.isEmpty else {
            errorMessage = "El nombre completo no puede estar vacío."
            return
        }

        guard isValidEmail(trimmedEmail) else {
            errorMessage = "Ingresa un correo electrónico válido."
            return
        }

        if !trimmedPassword.isEmpty && trimmedPassword.count < 6 {
            errorMessage = "La nueva contraseña debe tener al menos 6 caracteres."
            return
        }

        isSaving = true
        defer { isSaving = false }

        let payload = UpdateUserProfileRequest(
            nombreCompleto: trimmedName,
            correo: trimmedEmail,
            password: trimmedPassword.isEmpty ? nil : trimmedPassword
        )

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/usuarios/\(userId)",
                method: .put,
                body: payload
            )

            // Sync persisted user info across drawer and headers
            nombreCompleto = trimmedName
            correo = trimmedEmail
            storedUserName = trimmedName
            storedUserEmail = trimmedEmail
            nuevaPassword = ""
            successMessage = "Tus cambios se guardaron correctamente."
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func clearMessages() {
        errorMessage = nil
        successMessage = nil
    }

    private func isValidEmail(_ email: String) -> Bool {
        let parts = email.split(separator: "@")
        return parts.count == 2 && !parts[0].isEmpty && parts[1].contains(".")
    }
}
