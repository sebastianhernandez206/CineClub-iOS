//
//  UserProfile.swift
//  CineClub
//

import Foundation

// MARK: - User Profile Model

struct UserProfile: Identifiable, Decodable, Hashable, Sendable {
    let id: Int
    let nombreCompleto: String
    let correo: String
    let rol: String?
    let fechaRegistro: String?

    var memberSinceText: String {
        guard let fechaRegistro,
              let date = Renta.parseDate(fechaRegistro) else {
            return "Miembro CineClub"
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "MMMM 'de' yyyy"
        let formatted = formatter.string(from: date).lowercased()
        return "Miembro desde \(formatted)"
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case idUsuario
        case idUsuarioSnake = "id_usuario"

        case nombreCompleto
        case nombreCompletoSnake = "nombre_completo"
        case nombre

        case correo
        case email

        case rol
        case role

        case fechaRegistro
        case fechaRegistroSnake = "fecha_registro"
        case fechaCreacion
        case fechaCreacionSnake = "fecha_creacion"
        case createdAt
        case createdAtSnake = "created_at"
    }

    init(
        id: Int,
        nombreCompleto: String,
        correo: String,
        rol: String? = nil,
        fechaRegistro: String? = nil
    ) {
        self.id = id
        self.nombreCompleto = nombreCompleto
        self.correo = correo
        self.rol = rol
        self.fechaRegistro = fechaRegistro
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        self.id = Self.decodeInt(from: container, keys: [.id, .idUsuario, .idUsuarioSnake]) ?? 0
        self.nombreCompleto = Self.decodeString(from: container, keys: [.nombreCompleto, .nombreCompletoSnake, .nombre]) ?? ""
        self.correo = Self.decodeString(from: container, keys: [.correo, .email]) ?? ""
        self.rol = Self.decodeString(from: container, keys: [.rol, .role])
        self.fechaRegistro = Self.decodeString(
            from: container,
            keys: [.fechaRegistro, .fechaRegistroSnake, .fechaCreacion, .fechaCreacionSnake, .createdAt, .createdAtSnake]
        )
    }

    private static func decodeInt(
        from container: KeyedDecodingContainer<CodingKeys>,
        keys: [CodingKeys]
    ) -> Int? {
        for key in keys {
            if let value = try? container.decode(Int.self, forKey: key) { return value }
            if let str = try? container.decode(String.self, forKey: key), let parsed = Int(str) { return parsed }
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
}

// MARK: - Update Request

struct UpdateUserProfileRequest: Encodable, Sendable {
    let nombreCompleto: String
    let correo: String
    let password: String?

    private enum CodingKeys: String, CodingKey {
        case nombreCompleto
        case correo
        case password
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(nombreCompleto, forKey: .nombreCompleto)
        try container.encode(correo, forKey: .correo)
        if let password, !password.isEmpty {
            try container.encode(password, forKey: .password)
        }
    }
}
