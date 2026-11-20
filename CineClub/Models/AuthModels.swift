//
//  AuthModels.swift
//  CineClub
//

import Foundation

// MARK: - User Role

enum UserRole: String, Codable, Sendable {
    case usuario = "USUARIO"
    case empleado = "EMPLEADO"
}

// MARK: - Requests

struct LoginRequest: Encodable, Sendable {
    let correo: String
    let password: String
}

struct RegisterRequest: Encodable, Sendable {
    let nombreCompleto: String
    let correo: String
    let password: String
}

// MARK: - Response

struct AuthResponse: Decodable, Sendable {
    let id: Int
    let nombreCompleto: String
    let correo: String
    let rol: String

    private enum CodingKeys: String, CodingKey {
        case id
        case idUsuario
        case idUsuarioSnake = "id_usuario"
        case idEmpleado
        case idEmpleadoSnake = "id_empleado"

        case nombreCompleto
        case nombreCompletoSnake = "nombre_completo"
        case nombre
        case name

        case correo
        case email

        case rol
        case role
        case tipo

        // Optional wrapper keys in case backend nests payload
        case usuario
        case empleado
        case data
    }

    init(id: Int, nombreCompleto: String, correo: String, rol: String) {
        self.id = id
        self.nombreCompleto = nombreCompleto
        self.correo = correo
        self.rol = rol
    }

    init(from decoder: Decoder) throws {
        let rootContainer = try decoder.container(keyedBy: CodingKeys.self)

        // Support both flat payloads and payloads nested under "usuario", "empleado", or "data"
        let container: KeyedDecodingContainer<CodingKeys>
        let inferredRoleFromWrapper: String?

        if rootContainer.contains(.usuario),
           let nested = try? rootContainer.nestedContainer(keyedBy: CodingKeys.self, forKey: .usuario) {
            container = nested
            inferredRoleFromWrapper = UserRole.usuario.rawValue
        } else if rootContainer.contains(.empleado),
                  let nested = try? rootContainer.nestedContainer(keyedBy: CodingKeys.self, forKey: .empleado) {
            container = nested
            inferredRoleFromWrapper = UserRole.empleado.rawValue
        } else if rootContainer.contains(.data),
                  let nested = try? rootContainer.nestedContainer(keyedBy: CodingKeys.self, forKey: .data) {
            container = nested
            inferredRoleFromWrapper = nil
        } else {
            container = rootContainer
            inferredRoleFromWrapper = nil
        }

        // Decode ID flexibly across camelCase & snake_case (and Int or numeric String)
        let decodedEmployeeId = Self.decodeInt(from: container, keys: [.idEmpleado, .idEmpleadoSnake])
        let decodedUserId = Self.decodeInt(from: container, keys: [.id, .idUsuario, .idUsuarioSnake])

        if let id = decodedUserId ?? decodedEmployeeId {
            self.id = id
        } else {
            throw DecodingError.keyNotFound(
                CodingKeys.id,
                DecodingError.Context(
                    codingPath: decoder.codingPath,
                    debugDescription: "No se encontró un identificador válido (id, id_usuario, idUsuario, id_empleado, idEmpleado)."
                )
            )
        }

        // Decode full name flexibly
        self.nombreCompleto = Self.decodeString(
            from: container,
            keys: [.nombreCompleto, .nombreCompletoSnake, .nombre, .name]
        ) ?? ""

        // Decode email flexibly
        self.correo = Self.decodeString(
            from: container,
            keys: [.correo, .email]
        ) ?? ""

        // Decode role flexibly (also check root container if nested payload placed `rol` at top level)
        let decodedRole = Self.decodeString(from: container, keys: [.rol, .role, .tipo])
            ?? Self.decodeString(from: rootContainer, keys: [.rol, .role, .tipo])
            ?? inferredRoleFromWrapper
            ?? (decodedEmployeeId != nil ? UserRole.empleado.rawValue : UserRole.usuario.rawValue)

        self.rol = decodedRole.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    private static func decodeInt(
        from container: KeyedDecodingContainer<CodingKeys>,
        keys: [CodingKeys]
    ) -> Int? {
        for key in keys {
            if let value = try? container.decode(Int.self, forKey: key) {
                return value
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
}
