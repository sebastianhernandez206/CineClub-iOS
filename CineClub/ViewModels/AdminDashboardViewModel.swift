//
//  AdminDashboardViewModel.swift
//  CineClub
//

import Combine
import Foundation

@MainActor
final class AdminDashboardViewModel: ObservableObject {
    @Published var rentas: [Renta] = []
    @Published var peliculas: [Pelicula] = []
    @Published var usuarios: [UserProfile] = []

    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
    }

    // MARK: - Parallel Data Load

    func loadDashboard() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        async let rentasResult = fetchRentas()
        async let peliculasResult = fetchPeliculas()
        async let usuariosResult = fetchUsuarios()

        let (rResult, pResult, uResult) = await (rentasResult, peliculasResult, usuariosResult)

        var errors: [String] = []

        switch rResult {
        case .success(let items):
            rentas = items
        case .failure(let error):
            errors.append(error.localizedDescription)
        }

        switch pResult {
        case .success(let items):
            peliculas = items
        case .failure(let error):
            errors.append(error.localizedDescription)
        }

        switch uResult {
        case .success(let items):
            usuarios = items
        case .failure(let error):
            errors.append(error.localizedDescription)
        }

        if errors.count == 3 {
            errorMessage = errors.first
        }
    }

    // MARK: - KPI Metrics

    var rentasVencidasCount: Int {
        rentas.filter { $0.isEffectivelyOverdue }.count
    }

    var rentasActivasCount: Int {
        rentas.filter { $0.estado == .activa && !$0.isEffectivelyOverdue }.count
    }

    var peliculasDisponiblesCount: Int {
        peliculas.filter { $0.estaDisponible }.count
    }

    var porcentajeCatalogoDisponible: Int {
        guard !peliculas.isEmpty else { return 0 }
        let ratio = Double(peliculasDisponiblesCount) / Double(peliculas.count)
        return Int((ratio * 100.0).rounded())
    }

    var usuariosCount: Int {
        usuarios.count
    }

    var rentasUrgentes: [Renta] {
        rentas
            .filter { $0.isUrgent }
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
        if let matched = usuarios.first(where: { $0.id == renta.idUsuario }),
           !matched.nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return matched.nombreCompleto
        }
        return renta.idUsuario > 0 ? "Usuario #\(renta.idUsuario)" : "Cliente"
    }

    func peliculaTitle(for renta: Renta) -> String {
        if !renta.tituloPelicula.hasPrefix("Película #") {
            return renta.tituloPelicula
        }
        if let matched = peliculas.first(where: { $0.id == renta.idPelicula }) {
            return matched.titulo
        }
        return renta.tituloPelicula
    }

    // MARK: - Date & Greeting Helpers

    var formattedCurrentDateUppercase: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "EEEE, d 'de' MMMM 'de' yyyy"
        return formatter.string(from: Date()).uppercased()
    }

    func greeting(for fullName: String) -> String {
        let firstName = fullName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0.isWhitespace })
            .first
            .map(String.init) ?? "Equipo"

        let hour = Calendar.current.component(.hour, from: Date())
        let prefix: String
        switch hour {
        case 5..<12:
            prefix = "Buenos días"
        case 12..<19:
            prefix = "Buenas tardes"
        default:
            prefix = "Buenas noches"
        }

        return "\(prefix), \(firstName)"
    }

    static func formatCount(_ number: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: NSNumber(value: number)) ?? "\(number)"
    }

    // MARK: - Private Network Calls

    private func fetchRentas() async -> Result<[Renta], Error> {
        do {
            let items: [Renta] = try await networkManager.request(endpoint: "/rentas", method: .get)
            return .success(items)
        } catch {
            return .failure(error)
        }
    }

    private func fetchPeliculas() async -> Result<[Pelicula], Error> {
        do {
            let items: [Pelicula] = try await networkManager.request(endpoint: "/peliculas", method: .get)
            return .success(items)
        } catch {
            return .failure(error)
        }
    }

    private func fetchUsuarios() async -> Result<[UserProfile], Error> {
        do {
            let items: [UserProfile] = try await networkManager.request(endpoint: "/usuarios", method: .get)
            return .success(items)
        } catch {
            return .failure(error)
        }
    }
}
