//
//  AuthViewModel.swift
//  CineClub
//

import Combine
import SwiftUI

@MainActor
final class AuthViewModel: ObservableObject {
    // MARK: - Persisted Session (@AppStorage)
    @AppStorage("userId") var userId: Int = 0
    @AppStorage("userName") var userName: String = ""
    @AppStorage("userEmail") var userEmail: String = ""
    @AppStorage("userRole") var userRole: String = ""

    // MARK: - UI State
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
    }

    // MARK: - Computed Helpers

    var isAuthenticated: Bool {
        userId > 0 && !userRole.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Login

    func login(correo: String, password: String) async {
        errorMessage = nil

        let trimmedEmail = correo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedEmail.isEmpty, !trimmedPassword.isEmpty else {
            errorMessage = "Ingresa tu correo electrónico y contraseña."
            return
        }

        guard isValidEmail(trimmedEmail) else {
            errorMessage = "Ingresa un correo electrónico válido."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let payload = LoginRequest(correo: trimmedEmail, password: password)
            let response: AuthResponse = try await networkManager.request(
                endpoint: "/auth/login",
                method: .post,
                body: payload
            )
            saveSession(from: response, fallbackEmail: trimmedEmail)
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Register

    func register(nombreCompleto: String, correo: String, password: String, confirmPassword: String) async {
        errorMessage = nil

        let trimmedName = nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = correo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        guard !trimmedName.isEmpty else {
            errorMessage = "Ingresa tu nombre completo."
            return
        }

        guard isValidEmail(trimmedEmail) else {
            errorMessage = "Ingresa un correo electrónico válido."
            return
        }

        guard password.count >= 6 else {
            errorMessage = "La contraseña debe tener al menos 6 caracteres."
            return
        }

        guard password == confirmPassword else {
            errorMessage = "Las contraseñas no coinciden."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let payload = RegisterRequest(
                nombreCompleto: trimmedName,
                correo: trimmedEmail,
                password: password
            )
            let response: AuthResponse = try await networkManager.request(
                endpoint: "/auth/registro",
                method: .post,
                body: payload
            )
            saveSession(from: response, fallbackName: trimmedName, fallbackEmail: trimmedEmail)
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Logout

    func logout() {
        userId = 0
        userName = ""
        userEmail = ""
        userRole = ""
        errorMessage = nil
    }

    func clearError() {
        errorMessage = nil
    }

    // MARK: - Private Helpers

    private func saveSession(
        from response: AuthResponse,
        fallbackName: String = "",
        fallbackEmail: String = ""
    ) {
        let resolvedName = response.nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedEmail = response.correo.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedRole = response.rol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        userId = response.id
        userName = resolvedName.isEmpty ? fallbackName : resolvedName
        userEmail = resolvedEmail.isEmpty ? fallbackEmail : resolvedEmail
        userRole = normalizedRole.isEmpty ? UserRole.usuario.rawValue : normalizedRole
    }

    private func isValidEmail(_ email: String) -> Bool {
        let parts = email.split(separator: "@")
        return parts.count == 2 && !parts[0].isEmpty && parts[1].contains(".")
    }
}
