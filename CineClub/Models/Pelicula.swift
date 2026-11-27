//
//  Pelicula.swift
//  CineClub
//

import Foundation

// MARK: - Admin Mutation Requests

struct PeliculaUpsertRequest: Encodable, Sendable {
    let titulo: String
    let genero: String
    let director: String
    let fechaEstreno: String
    let costoRenta: Double
    let stockDisponible: Int
    let imagenArchivo: String?
    let sinopsis: String?

    private enum CodingKeys: String, CodingKey {
        case titulo
        case genero
        case director
        case fechaEstreno
        case costoRenta
        case stockDisponible
        case imagenArchivo
        case sinopsis
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(titulo, forKey: .titulo)
        try container.encode(genero, forKey: .genero)
        try container.encode(director, forKey: .director)
        try container.encode(fechaEstreno, forKey: .fechaEstreno)
        try container.encode(costoRenta, forKey: .costoRenta)
        try container.encode(stockDisponible, forKey: .stockDisponible)
        if let imagenArchivo, !imagenArchivo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            try container.encode(imagenArchivo, forKey: .imagenArchivo)
        }
        if let sinopsis, !sinopsis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            try container.encode(sinopsis, forKey: .sinopsis)
        }
    }
}

struct UpdateStockRequest: Encodable, Sendable {
    let cantidad: Int
}

// MARK: - Pelicula Model

struct Pelicula: Identifiable, Decodable, Hashable, Sendable {
    let id: Int
    let titulo: String
    let sinopsis: String
    let director: String
    let fechaEstreno: String?
    let anio: Int
    let genero: String
    let precioSemanal: Double
    let stockDisponible: Int
    let stockTotal: Int?
    let posterURL: String?
    let calificacionPromedio: Double
    let totalResenias: Int?
    let duracionMinutos: Int?
    let clasificacion: String?
    private let disponibleFlag: Bool?

    var estaDisponible: Bool {
        if stockDisponible > 0 {
            return true
        }
        return disponibleFlag ?? false
    }

    var formattedRating: String {
        String(format: "%.1f", calificacionPromedio)
    }

    var hasSynopsis: Bool {
        !sinopsis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var nombreAsset: String {
        PosterImageView.cleanAssetName(from: posterURL)
    }

    var resolvedPosterURL: URL? {
        guard let posterURL else { return nil }
        let trimmed = posterURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              (scheme == "http" || scheme == "https"),
              url.host != nil else {
            return nil
        }
        return url
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case idPelicula
        case idPeliculaSnake = "id_pelicula"

        case titulo
        case title
        case nombre

        case sinopsis
        case descripcion
        case description
        case resumen

        case director

        case fechaEstreno
        case fechaEstrenoSnake = "fecha_estreno"
        case anio
        case anioEstreno
        case anioEstrenoSnake = "anio_estreno"
        case anioLanzamiento = "anio_lanzamiento"
        case year

        case genero
        case genre
        case categoria

        case costoRenta
        case costoRentaSnake = "costo_renta"
        case precioSemanal
        case precioSemanalSnake = "precio_semanal"
        case precioRenta
        case precioRentaSnake = "precio_renta"
        case precio

        case stockDisponible
        case stockDisponibleSnake = "stock_disponible"
        case copiasDisponibles
        case copiasDisponiblesSnake = "copias_disponibles"
        case disponibles
        case stock
        case existencias

        case stockTotal
        case stockTotalSnake = "stock_total"
        case copiasTotales
        case copiasTotalesSnake = "copias_totales"

        case imagenArchivo
        case imagenArchivoSnake = "imagen_archivo"
        case posterUrl
        case posterURL = "poster_url"
        case imagenUrl
        case imagenURL = "imagen_url"
        case urlPoster
        case urlPosterSnake = "url_poster"
        case portada
        case portadaUrl
        case portadaURL = "portada_url"
        case imagen
        case poster

        case ratingPromedio
        case ratingPromedioSnake = "rating_promedio"
        case calificacionPromedio
        case calificacionPromedioSnake = "calificacion_promedio"
        case rating
        case calificacion
        case promedio
        case puntuacion

        case totalResenias
        case totalReseniasSnake = "total_resenias"
        case numResenias
        case numReseniasSnake = "num_resenias"

        case duracion
        case duracionMinutos
        case duracionMinutosSnake = "duracion_minutos"

        case clasificacion

        case disponible
        case estaDisponible
        case estaDisponibleSnake = "esta_disponible"
    }

    init(
        id: Int,
        titulo: String,
        sinopsis: String = "",
        director: String = "",
        fechaEstreno: String? = nil,
        anio: Int = 2024,
        genero: String = "",
        precioSemanal: Double = 0,
        stockDisponible: Int = 0,
        stockTotal: Int? = nil,
        posterURL: String? = nil,
        calificacionPromedio: Double = 0,
        totalResenias: Int? = nil,
        duracionMinutos: Int? = nil,
        clasificacion: String? = nil,
        disponibleFlag: Bool? = nil
    ) {
        self.id = id
        self.titulo = titulo
        self.sinopsis = sinopsis
        self.director = director
        self.fechaEstreno = fechaEstreno
        self.anio = anio
        self.genero = genero
        self.precioSemanal = precioSemanal
        self.stockDisponible = stockDisponible
        self.stockTotal = stockTotal
        self.posterURL = posterURL
        self.calificacionPromedio = calificacionPromedio
        self.totalResenias = totalResenias
        self.duracionMinutos = duracionMinutos
        self.clasificacion = clasificacion
        self.disponibleFlag = disponibleFlag
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        guard let decodedId = Self.decodeInt(from: container, keys: [.idPelicula, .idPeliculaSnake, .id]) else {
            throw DecodingError.keyNotFound(
                CodingKeys.idPelicula,
                DecodingError.Context(
                    codingPath: decoder.codingPath,
                    debugDescription: "No se encontró el identificador de la película."
                )
            )
        }

        self.id = decodedId
        self.titulo = Self.decodeString(from: container, keys: [.titulo, .title, .nombre]) ?? "Sin título"
        self.sinopsis = Self.decodeString(from: container, keys: [.sinopsis, .descripcion, .description, .resumen]) ?? ""
        self.director = Self.decodeString(from: container, keys: [.director]) ?? "Desconocido"

        let decodedFechaEstreno = Self.decodeString(from: container, keys: [.fechaEstreno, .fechaEstrenoSnake])
        self.fechaEstreno = decodedFechaEstreno

        let directYear = Self.decodeInt(from: container, keys: [.anio, .anioEstreno, .anioEstrenoSnake, .anioLanzamiento, .year])
        self.anio = directYear ?? Self.extractYear(from: decodedFechaEstreno) ?? 0

        self.genero = Self.decodeString(from: container, keys: [.genero, .genre, .categoria]) ?? "General"
        self.precioSemanal = Self.decodeDouble(
            from: container,
            keys: [.costoRenta, .costoRentaSnake, .precioSemanal, .precioSemanalSnake, .precioRenta, .precioRentaSnake, .precio]
        ) ?? 0
        self.stockDisponible = Self.decodeInt(
            from: container,
            keys: [.stockDisponible, .stockDisponibleSnake, .copiasDisponibles, .copiasDisponiblesSnake, .disponibles, .stock, .existencias]
        ) ?? 0
        self.stockTotal = Self.decodeInt(from: container, keys: [.stockTotal, .stockTotalSnake, .copiasTotales, .copiasTotalesSnake])
        self.posterURL = Self.decodeString(
            from: container,
            keys: [.imagenArchivo, .imagenArchivoSnake, .posterUrl, .posterURL, .imagenUrl, .imagenURL, .urlPoster, .urlPosterSnake, .portada, .portadaUrl, .portadaURL, .imagen, .poster]
        )
        self.calificacionPromedio = Self.decodeDouble(
            from: container,
            keys: [.ratingPromedio, .ratingPromedioSnake, .calificacionPromedio, .calificacionPromedioSnake, .rating, .calificacion, .promedio, .puntuacion]
        ) ?? 0
        self.totalResenias = Self.decodeInt(from: container, keys: [.totalResenias, .totalReseniasSnake, .numResenias, .numReseniasSnake])
        self.duracionMinutos = Self.decodeInt(from: container, keys: [.duracion, .duracionMinutos, .duracionMinutosSnake])
        self.clasificacion = Self.decodeString(from: container, keys: [.clasificacion])
        self.disponibleFlag = Self.decodeBool(from: container, keys: [.disponible, .estaDisponible, .estaDisponibleSnake])
    }

    // MARK: - Year Extraction from fechaEstreno ("yyyy-MM-dd")

    private static func extractYear(from fechaEstreno: String?) -> Int? {
        guard let fechaEstreno else { return nil }
        let trimmed = fechaEstreno.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if let date = Renta.parseDate(trimmed) {
            return Calendar.current.component(.year, from: date)
        }

        // Direct fallback for "YYYY-MM-DD" prefix
        let prefix4 = String(trimmed.prefix(4))
        if prefix4.count == 4, let year = Int(prefix4) {
            return year
        }
        return nil
    }

    // MARK: - Flexible Decoding Helpers

    private static func decodeInt(
        from container: KeyedDecodingContainer<CodingKeys>,
        keys: [CodingKeys]
    ) -> Int? {
        for key in keys {
            if let value = try? container.decode(Int.self, forKey: key) {
                return value
            }
            if let doubleValue = try? container.decode(Double.self, forKey: key) {
                return Int(doubleValue)
            }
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
            if let value = try? container.decode(Double.self, forKey: key) {
                return value
            }
            if let intValue = try? container.decode(Int.self, forKey: key) {
                return Double(intValue)
            }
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
            if let value = try? container.decode(String.self, forKey: key) {
                return value
            }
        }
        return nil
    }

    private static func decodeBool(
        from container: KeyedDecodingContainer<CodingKeys>,
        keys: [CodingKeys]
    ) -> Bool? {
        for key in keys {
            if let value = try? container.decode(Bool.self, forKey: key) {
                return value
            }
            if let intValue = try? container.decode(Int.self, forKey: key) {
                return intValue != 0
            }
        }
        return nil
    }
}

// MARK: - Sample Preview Data

extension Pelicula {
    static let previewSamples: [Pelicula] = [
        Pelicula(
            id: 30008,
            titulo: "Blade Runner 2049",
            sinopsis: "",
            director: "Denis Villeneuve",
            fechaEstreno: "2017-10-06",
            anio: 2017,
            genero: "Ciencia Ficción",
            precioSemanal: 50.0,
            stockDisponible: 3,
            posterURL: "blade_runner_2049.jpg",
            calificacionPromedio: 4.0,
            totalResenias: 2
        ),
        Pelicula(
            id: 2,
            titulo: "Medianoche",
            sinopsis: "En una ciudad sin electricidad, una locutora de radio recibe una llamada que predice los eventos de la noche.",
            director: "Diego Navarro",
            fechaEstreno: "2023-05-14",
            anio: 2023,
            genero: "Suspenso",
            precioSemanal: 55.0,
            stockDisponible: 2,
            stockTotal: 3,
            posterURL: nil,
            calificacionPromedio: 4.6,
            totalResenias: 8
        ),
        Pelicula(
            id: 3,
            titulo: "Horizonte Rojo",
            sinopsis: "",
            director: "Carlos Vega",
            fechaEstreno: "2022-08-21",
            anio: 2022,
            genero: "Acción",
            precioSemanal: 70.0,
            stockDisponible: 0,
            stockTotal: 4,
            posterURL: nil,
            calificacionPromedio: 4.4,
            totalResenias: 19
        )
    ]
}
