//
//  AdminEmpleadosViewModel.swift
//  CineClub
//

import Combine
import Foundation

@MainActor
final class AdminEmpleadosViewModel: ObservableObject {
    @Published var empleados: [Empleado] = []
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
        let count = empleados.filter(\.activo).count
        return count == 1 ? "1 REGISTRO ACTIVO" : "\(count) REGISTROS ACTIVOS"
    }

    var filteredEmpleados: [Empleado] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return empleados }
        return empleados.filter { emp in
            emp.nombreCompleto.lowercased().contains(query)
                || emp.correo.lowercased().contains(query)
                || (emp.puesto?.lowercased().contains(query) ?? false)
        }
    }

    // MARK: - GET /empleados

    func fetchEmpleados() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let items: [Empleado] = try await networkManager.request(
                endpoint: "/empleados",
                method: .get
            )
            empleados = items
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - POST /empleados

    func createEmpleado(nombreCompleto: String, correo: String, password: String, puesto: String?) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        let payload = CreateEmpleadoRequest(
            nombreCompleto: nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines),
            correo: correo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            password: password,
            puesto: puesto?.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/empleados",
                method: .post,
                body: payload
            )
            successMessage = "Empleado \"\(payload.nombreCompleto)\" registrado."
            await fetchEmpleados()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - PUT /empleados/{id}

    func updateEmpleado(id: Int, nombreCompleto: String, correo: String, password: String?, puesto: String?) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        let trimmedPassword = password?.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload = UpdateEmpleadoRequest(
            nombreCompleto: nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines),
            correo: correo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            password: (trimmedPassword?.isEmpty ?? true) ? nil : trimmedPassword,
            puesto: puesto?.trimmingCharacters(in: .whitespacesAndNewlines)
        )

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/empleados/\(id)",
                method: .put,
                body: payload
            )
            successMessage = "Datos de \"\(payload.nombreCompleto)\" actualizados."
            await fetchEmpleados()
            return true
        } catch let apiError as APIError {
            errorMessage = apiError.localizedDescription
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - DELETE /empleados/{id}

    func deleteEmpleado(id: Int) async -> Bool {
        errorMessage = nil
        successMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await networkManager.requestWithoutResponse(
                endpoint: "/empleados/\(id)",
                method: .delete
            )
            empleados.removeAll { $0.id == id }
            successMessage = "Empleado dado de baja."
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
