//
//  Renta.swift
//  CineClub
//

import Foundation

// MARK: - Admin Rental Mutation Requests

struct CreateRentaRequest: Encodable, Sendable {
    let idPelicula: Int
    let idUsuario: Int
    let idEmpleado: Int
}

struct UpdateRentaProrrogaRequest: Encodable, Sendable {
    let fechaVencimiento: String
    let fechaLimite: String

    init(nuevaFechaLimite: Date) {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let formatted = formatter.string(from: nuevaFechaLimite)
        self.fechaVencimiento = formatted
        self.fechaLimite = formatted
    }
}

// MARK: - Renta Estado

enum RentaEstado: String, CaseIterable, Identifiable, Sendable {
    case activa = "ACTIVA"
    case vencida = "VENCIDA"
    case devuelta = "DEVUELTA"

    var id: String { rawValue }

    var segmentTitle: String {
        switch self {
        case .activa: return "Activas"
        case .vencida: return "Vencidas"
        case .devuelta: return "Devueltas"
        }
    }

    var badgeTitle: String {
        switch self {
        case .activa: return "Activa"
        case .vencida: return "Vencida"
        case .devuelta: return "Devuelta"
        }
    }

    static func parse(_ raw: String?) -> RentaEstado {
        let normalized = (raw ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()

        switch normalized {
        case "VENCIDA", "VENCIDO", "ATRASADA", "ATRASADO", "MOROSA":
            return .vencida
        case "DEVUELTA", "DEVUELTO", "ENTREGADA", "ENTREGADO", "FINALIZADA", "COMPLETADA", "CERRADA":
            return .devuelta
        default:
            return .activa
        }
    }
}

// MARK: - Renta Model

struct Renta: Identifiable, Decodable, Hashable, Sendable {
    let id: Int
    let folio: String?
    let idPelicula: Int
    let idUsuario: Int
    let nombreUsuario: String?
    let tituloPelicula: String
    let posterURL: String?
    let estadoRaw: String
    let fechaInicioRaw: String?
    let fechaVencimientoRaw: String?
    let fechaDevolucionRaw: String?
    let precioTotal: Double?
    let multa: Double?
    let diasRestantesAPI: Int?
    let diasRetrasoAPI: Int?

    var estado: RentaEstado {
        RentaEstado.parse(estadoRaw)
    }

    var resolvedPosterURL: URL? {
        guard let posterURL,
              !posterURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return URL(string: posterURL.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    var displayFolio: String {
        if let folio, !folio.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return folio
        }
        return String(format: "CC-%04d", id)
    }

    var formattedDateRange: String {
        let start = Self.formatDateString(fechaInicioRaw) ?? "—"
        let endSource = (estado == .devuelta ? (fechaDevolucionRaw ?? fechaVencimientoRaw) : fechaVencimientoRaw)
        let end = Self.formatDateString(endSource) ?? "—"
        return "\(start) – \(end)"
    }

    var isEffectivelyOverdue: Bool {
        if estado == .vencida { return true }
        if estado == .activa, let days = computedDaysRemaining, days < 0 { return true }
        return false
    }

    var isDueToday: Bool {
        estado == .activa && computedDaysRemaining == 0
    }

    var isUrgent: Bool {
        isEffectivelyOverdue || isDueToday
    }

    var overdueDaysCount: Int {
        if let overdue = computedOverdueDays, overdue > 0 {
            return overdue
        }
        return 0
    }

    var urgentStatusLabel: String {
        if isEffectivelyOverdue {
            let days = overdueDaysCount
            if days > 0 {
                return days == 1 ? "1 día tarde" : "\(days) días tarde"
            }
            return "Vencida"
        }
        if isDueToday {
            return "Vence hoy"
        }
        return estado.badgeTitle
    }

    var estimatedLateFee: Double {
        if let multa {
            return max(0, multa)
        }
        if isEffectivelyOverdue {
            return Double(overdueDaysCount) * 20.0
        }
        return 0.0
    }

    var statusDetailText: String {
        switch estado {
        case .activa:
            if let days = computedDaysRemaining {
                if days > 1 {
                    return "Vence en \(days) días"
                } else if days == 1 {
                    return "Vence mañana"
                } else if days == 0 {
                    return "Vence hoy"
                } else {
                    let overdue = abs(days)
                    return overdue == 1 ? "1 día de retraso" : "\(overdue) días de retraso"
                }
            }
            return "Renta en curso"

        case .vencida:
            if let overdue = computedOverdueDays, overdue > 0 {
                let base = overdue == 1 ? "1 día de retraso" : "\(overdue) días de retraso"
                if let multa, multa > 0 {
                    return "\(base) · Multa \(Theme.formatMXN(multa))"
                }
                return base
            }
            if let multa, multa > 0 {
                return "Multa acumulada: \(Theme.formatMXN(multa))"
            }
            return "Entrega vencida"

        case .devuelta:
            if let returned = Self.formatDateString(fechaDevolucionRaw) {
                return "Devuelta el \(returned)"
            }
            return "Película devuelta"
        }
    }

    var computedDaysRemaining: Int? {
        if let diasRestantesAPI {
            return diasRestantesAPI
        }
        guard let dueDate = Self.parseDate(fechaVencimientoRaw) else { return nil }
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: Date())
        let startOfDue = calendar.startOfDay(for: dueDate)
        return calendar.dateComponents([.day], from: startOfToday, to: startOfDue).day
    }

    private var computedOverdueDays: Int? {
        if let diasRetrasoAPI {
            return abs(diasRetrasoAPI)
        }
        guard let remaining = computedDaysRemaining, remaining < 0 else { return nil }
        return abs(remaining)
    }

    // MARK: - Coding Keys

    private enum CodingKeys: String, CodingKey {
        case id
        case idRenta
        case idRentaSnake = "id_renta"

        case folio
        case codigo
        case codigoRenta
        case codigoRentaSnake = "codigo_renta"

        case idPelicula
        case idPeliculaSnake = "id_pelicula"

        case idUsuario
        case idUsuarioSnake = "id_usuario"

        case nombreUsuario
        case nombreUsuarioSnake = "nombre_usuario"
        case nombreCliente
        case nombreClienteSnake = "nombre_cliente"
        case cliente

        case tituloPelicula
        case tituloPeliculaSnake = "titulo_pelicula"
        case titulo
        case peliculaTitulo

        case posterUrl
        case posterURL = "poster_url"
        case imagenUrl
        case imagenURL = "imagen_url"
        case urlPoster
        case urlPosterSnake = "url_poster"
        case portada

        case estado
        case estatus
        case status

        case fechaInicio
        case fechaInicioSnake = "fecha_inicio"
        case fechaRenta
        case fechaRentaSnake = "fecha_renta"
        case fechaPrestamo
        case fechaPrestamoSnake = "fecha_prestamo"

        case fechaVencimiento
        case fechaVencimientoSnake = "fecha_vencimiento"
        case fechaLimite
        case fechaLimiteSnake = "fecha_limite"
        case fechaEntregaEstimada
        case fechaEntregaEstimadaSnake = "fecha_entrega_estimada"
        case fechaFin
        case fechaFinSnake = "fecha_fin"

        case fechaDevolucion
        case fechaDevolucionSnake = "fecha_devolucion"
        case fechaDevolucionReal
        case fechaDevolucionRealSnake = "fecha_devolucion_real"
        case fechaEntrega
        case fechaEntregaSnake = "fecha_entrega"

        case precioTotal
        case precioTotalSnake = "precio_total"
        case total
        case monto
        case precioRenta
        case precioRentaSnake = "precio_renta"
        case precioSemanal
        case precioSemanalSnake = "precio_semanal"

        case multa
        case recargo
        case cargoRetraso
        case cargoRetrasoSnake = "cargo_retraso"

        case diasRestantes
        case diasRestantesSnake = "dias_restantes"
        case diasRetraso
        case diasRetrasoSnake = "dias_retraso"

        case pelicula
        case usuario
    }

    private enum NestedMovieKeys: String, CodingKey {
        case id
        case idPelicula
        case idPeliculaSnake = "id_pelicula"
        case titulo
        case title
        case posterUrl
        case posterURL = "poster_url"
        case imagenUrl
        case imagenURL = "imagen_url"
        case urlPoster
        case urlPosterSnake = "url_poster"
        case portada
    }

    private enum NestedUserKeys: String, CodingKey {
        case id
        case idUsuario
        case idUsuarioSnake = "id_usuario"
        case nombreCompleto
        case nombreCompletoSnake = "nombre_completo"
        case nombre
    }

    init(
        id: Int,
        folio: String? = nil,
        idPelicula: Int = 0,
        idUsuario: Int = 0,
        nombreUsuario: String? = nil,
        tituloPelicula: String,
        posterURL: String? = nil,
        estadoRaw: String,
        fechaInicioRaw: String? = nil,
        fechaVencimientoRaw: String? = nil,
        fechaDevolucionRaw: String? = nil,
        precioTotal: Double? = nil,
        multa: Double? = nil,
        diasRestantesAPI: Int? = nil,
        diasRetrasoAPI: Int? = nil
    ) {
        self.id = id
        self.folio = folio
        self.idPelicula = idPelicula
        self.idUsuario = idUsuario
        self.nombreUsuario = nombreUsuario
        self.tituloPelicula = tituloPelicula
        self.posterURL = posterURL
        self.estadoRaw = estadoRaw
        self.fechaInicioRaw = fechaInicioRaw
        self.fechaVencimientoRaw = fechaVencimientoRaw
        self.fechaDevolucionRaw = fechaDevolucionRaw
        self.precioTotal = precioTotal
        self.multa = multa
        self.diasRestantesAPI = diasRestantesAPI
        self.diasRetrasoAPI = diasRetrasoAPI
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let nestedMovie = try? container.nestedContainer(keyedBy: NestedMovieKeys.self, forKey: .pelicula)
        let nestedUser = try? container.nestedContainer(keyedBy: NestedUserKeys.self, forKey: .usuario)

        guard let decodedId = Self.decodeInt(from: container, keys: [.id, .idRenta, .idRentaSnake]) else {
            throw DecodingError.keyNotFound(
                CodingKeys.id,
                DecodingError.Context(
                    codingPath: decoder.codingPath,
                    debugDescription: "No se encontró el identificador de la renta."
                )
            )
        }

        self.id = decodedId
        self.folio = Self.decodeString(from: container, keys: [.folio, .codigo, .codigoRenta, .codigoRentaSnake])

        self.idPelicula = Self.decodeInt(from: container, keys: [.idPelicula, .idPeliculaSnake])
            ?? Self.decodeNestedMovieInt(from: nestedMovie, keys: [.id, .idPelicula, .idPeliculaSnake])
            ?? 0

        self.idUsuario = Self.decodeInt(from: container, keys: [.idUsuario, .idUsuarioSnake])
            ?? Self.decodeNestedUserInt(from: nestedUser, keys: [.id, .idUsuario, .idUsuarioSnake])
            ?? 0

        let nestedUserName = Self.decodeNestedUserString(
            from: nestedUser,
            keys: [.nombreCompleto, .nombreCompletoSnake, .nombre]
        )
        self.nombreUsuario = Self.decodeString(
            from: container,
            keys: [.nombreUsuario, .nombreUsuarioSnake, .nombreCliente, .nombreClienteSnake, .cliente]
        ) ?? nestedUserName

        let nestedTitle = Self.decodeNestedString(from: nestedMovie, keys: [.titulo, .title])

        self.tituloPelicula = Self.decodeString(from: container, keys: [.tituloPelicula, .tituloPeliculaSnake, .peliculaTitulo, .titulo])
            ?? nestedTitle
            ?? "Película #\(self.idPelicula)"

        let nestedPoster = Self.decodeNestedString(
            from: nestedMovie,
            keys: [.posterUrl, .posterURL, .imagenUrl, .imagenURL, .urlPoster, .urlPosterSnake, .portada]
        )

        self.posterURL = Self.decodeString(
            from: container,
            keys: [.posterUrl, .posterURL, .imagenUrl, .imagenURL, .urlPoster, .urlPosterSnake, .portada]
        ) ?? nestedPoster

        self.estadoRaw = Self.decodeString(from: container, keys: [.estado, .estatus, .status]) ?? "ACTIVA"

        self.fechaInicioRaw = Self.decodeString(
            from: container,
            keys: [.fechaInicio, .fechaInicioSnake, .fechaRenta, .fechaRentaSnake, .fechaPrestamo, .fechaPrestamoSnake]
        )
        self.fechaVencimientoRaw = Self.decodeString(
            from: container,
            keys: [.fechaVencimiento, .fechaVencimientoSnake, .fechaLimite, .fechaLimiteSnake, .fechaEntregaEstimada, .fechaEntregaEstimadaSnake, .fechaFin, .fechaFinSnake]
        )
        self.fechaDevolucionRaw = Self.decodeString(
            from: container,
            keys: [.fechaDevolucionReal, .fechaDevolucionRealSnake, .fechaDevolucion, .fechaDevolucionSnake, .fechaEntrega, .fechaEntregaSnake]
        )

        self.precioTotal = Self.decodeDouble(
            from: container,
            keys: [.precioTotal, .precioTotalSnake, .total, .monto, .precioRenta, .precioRentaSnake, .precioSemanal, .precioSemanalSnake]
        )
        self.multa = Self.decodeDouble(
            from: container,
            keys: [.multa, .recargo, .cargoRetraso, .cargoRetrasoSnake]
        )
        self.diasRestantesAPI = Self.decodeInt(from: container, keys: [.diasRestantes, .diasRestantesSnake])
        self.diasRetrasoAPI = Self.decodeInt(from: container, keys: [.diasRetraso, .diasRetrasoSnake])
    }

    // MARK: - Date Formatting Helpers

    private static let displayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter
    }()

    static func parseDate(_ raw: String?) -> Date? {
        guard let raw, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: trimmed) { return date }

        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: trimmed) { return date }

        for format in ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd", "dd/MM/yyyy"] {
            let parser = DateFormatter()
            parser.locale = Locale(identifier: "en_US_POSIX")
            parser.dateFormat = format
            if let date = parser.date(from: trimmed) {
                return date
            }
        }
        return nil
    }

    static func formatDateString(_ raw: String?) -> String? {
        guard let raw, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        if let date = parseDate(raw) {
            return displayFormatter.string(from: date)
        }
        return String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(10))
    }

    // MARK: - Flexible Decoding Helpers

    private static func decodeInt(
        from container: KeyedDecodingContainer<CodingKeys>,
        keys: [CodingKeys]
    ) -> Int? {
        for key in keys {
            if let value = try? container.decode(Int.self, forKey: key) { return value }
            if let doubleValue = try? container.decode(Double.self, forKey: key) { return Int(doubleValue) }
            if let stringValue = try? container.decode(String.self, forKey: key),
               let parsed = Int(stringValue.trimmingCharacters(in: .whitespacesAndNewlines)) {
                return parsed
            }
        }
        return nil
    }

    private static func decodeDouble(
        from container: KeyedDecodingContainer<CodingKeys>,
        keys: [CodingKeys]
    ) -> Double? {
        for key in keys {
            if let value = try? container.decode(Double.self, forKey: key) { return value }
            if let intValue = try? container.decode(Int.self, forKey: key) { return Double(intValue) }
            if let stringValue = try? container.decode(String.self, forKey: key),
               let parsed = Double(stringValue.trimmingCharacters(in: .whitespacesAndNewlines)) {
                return parsed
            }
        }
        return nil
    }

    private static func decodeString(
        from container: KeyedDecodingContainer<CodingKeys>,
        keys: [CodingKeys]
    ) -> String? {
        for key in keys {
            if let value = try? container.decode(String.self, forKey: key) { return value }
        }
        return nil
    }

    private static func decodeNestedString(
        from container: KeyedDecodingContainer<NestedMovieKeys>?,
        keys: [NestedMovieKeys]
    ) -> String? {
        guard let container else { return nil }
        for key in keys {
            if let value = try? container.decode(String.self, forKey: key) { return value }
        }
        return nil
    }

    private static func decodeNestedMovieInt(
        from container: KeyedDecodingContainer<NestedMovieKeys>?,
        keys: [NestedMovieKeys]
    ) -> Int? {
        guard let container else { return nil }
        for key in keys {
            if let value = try? container.decode(Int.self, forKey: key) { return value }
        }
        return nil
    }

    private static func decodeNestedUserInt(
        from container: KeyedDecodingContainer<NestedUserKeys>?,
        keys: [NestedUserKeys]
    ) -> Int? {
        guard let container else { return nil }
        for key in keys {
            if let value = try? container.decode(Int.self, forKey: key) { return value }
        }
        return nil
    }

    private static func decodeNestedUserString(
        from container: KeyedDecodingContainer<NestedUserKeys>?,
        keys: [NestedUserKeys]
    ) -> String? {
        guard let container else { return nil }
        for key in keys {
            if let value = try? container.decode(String.self, forKey: key) { return value }
        }
        return nil
    }
}

// MARK: - Preview Samples

extension Renta {
    static let previewSamples: [Renta] = [
        Renta(
            id: 2381,
            folio: "CC-2381",
            idPelicula: 2,
            idUsuario: 12,
            nombreUsuario: "Mariana Pérez",
            tituloPelicula: "Medianoche",
            estadoRaw: "VENCIDA",
            fechaInicioRaw: "2025-06-02",
            fechaVencimientoRaw: "2025-06-09",
            precioTotal: 55.0,
            multa: 140.0,
            diasRetrasoAPI: 7
        ),
        Renta(
            id: 2382,
            folio: "CC-2382",
            idPelicula: 4,
            idUsuario: 12,
            nombreUsuario: "Mariana Pérez",
            tituloPelicula: "Ecos del Pasado",
            estadoRaw: "ACTIVA",
            fechaInicioRaw: "2025-06-09",
            fechaVencimientoRaw: "2025-06-16",
            precioTotal: 65.0,
            multa: 0.0,
            diasRestantesAPI: 0
        ),
        Renta(
            id: 103,
            folio: "CC-0103",
            idPelicula: 3,
            idUsuario: 15,
            nombreUsuario: "Carlos Ruiz",
            tituloPelicula: "Horizonte Rojo",
            estadoRaw: "DEVUELTA",
            fechaInicioRaw: "2025-05-01",
            fechaVencimientoRaw: "2025-05-08",
            fechaDevolucionRaw: "2025-05-07",
            precioTotal: 70.0
        )
    ]
}
