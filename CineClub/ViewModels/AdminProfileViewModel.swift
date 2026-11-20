//
//  AdminProfileViewModel.swift
//  CineClub
//

import Combine
import SwiftUI

@MainActor
final class AdminProfileViewModel: ObservableObject {
    @AppStorage("userId") private var storedUserId: Int = 0
    @AppStorage("userName") private var storedUserName: String = ""
    @AppStorage("userEmail") private var storedUserEmail: String = ""

    @Published var nombreCompleto: String = ""
    @Published var correo: String = ""
    @Published var nuevaPassword: String = ""
    @Published var cargoSubtitle: String = "Empleado · CineClub"
    @Published var puestoActual: String?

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

    // MARK: - GET /empleados/{id}

    func loadProfile() async {
        let empleadoId = storedUserId
        guard empleadoId > 0 else { return }

        if nombreCompleto.isEmpty { nombreCompleto = storedUserName }
        if correo.isEmpty { correo = storedUserEmail }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let empleado: Empleado = try await networkManager.request(
                endpoint: "/empleados/\(empleadoId)",
                method: .get
            )
            if !empleado.nombreCompleto.isEmpty {
                nombreCompleto = empleado.nombreCompleto
                storedUserName = empleado.nombreCompleto
            }
            if !empleado.correo.isEmpty {
                correo = empleado.correo
                storedUserEmail = empleado.correo
            }
            puestoActual = empleado.puesto
            cargoSubtitle = empleado.cargoSubtitle
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - PUT /empleados/{id}

    func saveChanges() async {
        errorMessage = nil
        successMessage = nil

        let empleadoId = storedUserId
        guard empleadoId > 0 else {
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

        let payload = UpdateEmpleadoRequest(
            nombreCompleto: trimmedName,
            correo: trimmedEmail,
            password: trimmedPassword.isEmpty ? nil : trimmedPassword,
            puesto: puestoActual
        )

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/empleados/\(empleadoId)",
                method: .put,
                body: payload
            )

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

    private func isValidEmail(_ email: String) -> Bool {
        let parts = email.split(separator: "@")
        return parts.count == 2 && !parts[0].isEmpty && parts[1].contains(".")
    }
}
