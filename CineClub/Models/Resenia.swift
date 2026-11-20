//
//  Resenia.swift
//  CineClub
//

import Foundation

// MARK: - Create & Update Requests

struct CreateReseniaRequest: Encodable, Sendable {
    let idPelicula: Int
    let idUsuario: Int
    let comentario: String
    let rating: Int
}

struct UpdateReseniaRequest: Encodable, Sendable {
    let comentario: String
    let rating: Int
}

// MARK: - Resenia Model

struct Resenia: Identifiable, Decodable, Hashable, Sendable {
    let id: Int
    let idPelicula: Int
    let idUsuario: Int
    let nombreUsuario: String
    let tituloPelicula: String?
    let posterURL: String?
    let comentario: String
    let rating: Int
    let fecha: String?

    var resolvedPosterURL: URL? {
        guard let posterURL,
              !posterURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return URL(string: posterURL.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    var formattedFecha: String {
        guard let fecha, !fecha.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "Reciente"
        }

        let trimmed = fecha.trimmingCharacters(in: .whitespacesAndNewlines)

        // ISO8601 (with or without fractional seconds)
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = isoFormatter.date(from: trimmed) {
            return Self.displayFormatter.string(from: date)
        }

        isoFormatter.formatOptions = [.withInternetDateTime]
        if let date = isoFormatter.date(from: trimmed) {
            return Self.displayFormatter.string(from: date)
        }

        // Common SQL/Java LocalDateTime & LocalDate formats
        for format in ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd"] {
            let parser = DateFormatter()
            parser.locale = Locale(identifier: "en_US_POSIX")
            parser.dateFormat = format
            if let date = parser.date(from: trimmed) {
                return Self.displayFormatter.string(from: date)
            }
        }

        // Fallback: keep first 10 chars if YYYY-MM-DD prefix exists
        return String(trimmed.prefix(10))
    }

    private static let displayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter
    }()

    private enum CodingKeys: String, CodingKey {
        case id
        case idResenia
        case idReseniaSnake = "id_resenia"
        case idResena
        case idResenaSnake = "id_resena"

        case idPelicula
        case idPeliculaSnake = "id_pelicula"

        case idUsuario
        case idUsuarioSnake = "id_usuario"

        case nombreUsuario
        case nombreUsuarioSnake = "nombre_usuario"
        case usuarioNombre
        case autor

        case tituloPelicula
        case tituloPeliculaSnake = "titulo_pelicula"
        case peliculaTitulo

        case posterUrl
        case posterURL = "poster_url"
        case imagenUrl
        case imagenURL = "imagen_url"
        case urlPoster
        case urlPosterSnake = "url_poster"
        case portada

        case comentario
        case comment
        case texto
        case contenido
        case resenia

        case rating
        case calificacion
        case puntuacion
        case estrellas

        case fecha
        case fechaCreacion
        case fechaCreacionSnake = "fecha_creacion"
        case fechaResenia
        case fechaReseniaSnake = "fecha_resenia"
        case createdAt
        case createdAtSnake = "created_at"

        case usuario
        case pelicula
    }

    private enum NestedUserKeys: String, CodingKey {
        case id
        case idUsuario
        case idUsuarioSnake = "id_usuario"
        case nombreCompleto
        case nombreCompletoSnake = "nombre_completo"
        case nombre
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

    init(
        id: Int,
        idPelicula: Int,
        idUsuario: Int,
        nombreUsuario: String,
        tituloPelicula: String? = nil,
        posterURL: String? = nil,
        comentario: String,
        rating: Int,
        fecha: String? = nil
    ) {
        self.id = id
        self.idPelicula = idPelicula
        self.idUsuario = idUsuario
        self.nombreUsuario = nombreUsuario
        self.tituloPelicula = tituloPelicula
        self.posterURL = posterURL
        self.comentario = comentario
        self.rating = rating
        self.fecha = fecha
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let nestedUser = try? container.nestedContainer(keyedBy: NestedUserKeys.self, forKey: .usuario)
        let nestedMovie = try? container.nestedContainer(keyedBy: NestedMovieKeys.self, forKey: .pelicula)

        let decodedUsuarioId = Self.decodeInt(from: container, keys: [.idUsuario, .idUsuarioSnake])
            ?? (try? nestedUser?.decode(Int.self, forKey: .id))
            ?? (try? nestedUser?.decode(Int.self, forKey: .idUsuario))
            ?? (try? nestedUser?.decode(Int.self, forKey: .idUsuarioSnake))
            ?? 0

        let decodedPeliculaId = Self.decodeInt(from: container, keys: [.idPelicula, .idPeliculaSnake])
            ?? (try? nestedMovie?.decode(Int.self, forKey: .id))
            ?? (try? nestedMovie?.decode(Int.self, forKey: .idPelicula))
            ?? (try? nestedMovie?.decode(Int.self, forKey: .idPeliculaSnake))
            ?? 0

        let decodedComentario = Self.decodeString(from: container, keys: [.comentario, .comment, .texto, .contenido, .resenia]) ?? ""

        self.id = Self.decodeInt(from: container, keys: [.id, .idResenia, .idReseniaSnake, .idResena, .idResenaSnake])
            ?? abs("\(decodedPeliculaId)-\(decodedUsuarioId)-\(decodedComentario)".hashValue)
        self.idPelicula = decodedPeliculaId
        self.idUsuario = decodedUsuarioId

        let nestedUserName = (try? nestedUser?.decode(String.self, forKey: .nombreCompleto))
            ?? (try? nestedUser?.decode(String.self, forKey: .nombreCompletoSnake))
            ?? (try? nestedUser?.decode(String.self, forKey: .nombre))

        self.nombreUsuario = Self.decodeString(from: container, keys: [.nombreUsuario, .nombreUsuarioSnake, .usuarioNombre, .autor])
            ?? nestedUserName
            ?? "Miembro CineClub"

        let nestedMovieTitle = Self.decodeNestedMovieString(from: nestedMovie, keys: [.titulo, .title])
        self.tituloPelicula = Self.decodeString(from: container, keys: [.tituloPelicula, .tituloPeliculaSnake, .peliculaTitulo]) ?? nestedMovieTitle

        let nestedPoster = Self.decodeNestedMovieString(
            from: nestedMovie,
            keys: [.posterUrl, .posterURL, .imagenUrl, .imagenURL, .urlPoster, .urlPosterSnake, .portada]
        )

        self.posterURL = Self.decodeString(
            from: container,
            keys: [.posterUrl, .posterURL, .imagenUrl, .imagenURL, .urlPoster, .urlPosterSnake, .portada]
        ) ?? nestedPoster

        self.comentario = decodedComentario
        self.rating = max(1, min(5, Self.decodeInt(from: container, keys: [.rating, .calificacion, .puntuacion, .estrellas]) ?? 5))
        self.fecha = Self.decodeString(
            from: container,
            keys: [.fecha, .fechaCreacion, .fechaCreacionSnake, .fechaResenia, .fechaReseniaSnake, .createdAt, .createdAtSnake]
        )
    }

    private static func decodeInt(
        from container: KeyedDecodingContainer<CodingKeys>,
        keys: [CodingKeys]
    ) -> Int? {
        for key in keys {
            if let value = try? container.decode(Int.self, forKey: key) {
                return value
            }
            if let doubleValue = try? container.decode(Double.self, forKey: key) {
                return Int(doubleValue.rounded())
            }
            if let stringValue = try? container.decode(String.self, forKey: key),
               let parsed = Int(stringValue.trimmingCharacters(in: .whitespacesAndNewlines)) {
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

    private static func decodeNestedMovieString(
        from container: KeyedDecodingContainer<NestedMovieKeys>?,
        keys: [NestedMovieKeys]
    ) -> String? {
        guard let container else { return nil }
        for key in keys {
            if let value = try? container.decode(String.self, forKey: key) {
                return value
            }
        }
        return nil
    }
}

// MARK: - Sample Preview Data

extension Resenia {
    static let previewSamples: [Resenia] = [
        Resenia(
            id: 1,
            idPelicula: 1,
            idUsuario: 10,
            nombreUsuario: "Laura Mendoza",
            tituloPelicula: "El Último Silencio",
            comentario: "Una historia intensa, con una fotografía impecable y actuaciones memorables.",
            rating: 5,
            fecha: "2025-06-12"
        ),
        Resenia(
            id: 2,
            idPelicula: 2,
            idUsuario: 10,
            nombreUsuario: "Laura Mendoza",
            tituloPelicula: "Medianoche",
            comentario: "Una película atmosférica y memorable. La volvería a ver.",
            rating: 4,
            fecha: "2025-06-12"
        )
    ]
}
