//
//  Empleado.swift
//  CineClub
//

import Foundation

// MARK: - Empleado Model

struct Empleado: Identifiable, Decodable, Hashable, Sendable {
    let id: Int
    let nombreCompleto: String
    let correo: String
    let puesto: String?
    let sucursal: String?
    let activo: Bool

    var cargoSubtitle: String {
        let trimmedPuesto = puesto?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedSucursal = sucursal?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        let normalizedPuesto: String
        switch trimmedPuesto.uppercased() {
        case "", "EMPLEADO":
            normalizedPuesto = "Empleado"
        case "ADMIN", "ADMINISTRADOR":
            normalizedPuesto = "Administrador"
        case "ADMINISTRADORA":
            normalizedPuesto = "Administradora"
        default:
            normalizedPuesto = trimmedPuesto
        }

        if !trimmedSucursal.isEmpty {
            return "\(normalizedPuesto) · \(trimmedSucursal)"
        }
        return "\(normalizedPuesto) · CineClub"
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case idEmpleado
        case idEmpleadoSnake = "id_empleado"

        case nombreCompleto
        case nombreCompletoSnake = "nombre_completo"
        case nombre

        case correo
        case email

        case puesto
        case cargo
        case rol
        case role

        case sucursal
        case tienda

        case activo
        case estado
        case estatus
    }

    init(
        id: Int,
        nombreCompleto: String,
        correo: String,
        puesto: String? = "Empleado",
        sucursal: String? = nil,
        activo: Bool = true
    ) {
        self.id = id
        self.nombreCompleto = nombreCompleto
        self.correo = correo
        self.puesto = puesto
        self.sucursal = sucursal
        self.activo = activo
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        self.id = Self.decodeInt(from: container, keys: [.id, .idEmpleado, .idEmpleadoSnake]) ?? 0
        self.nombreCompleto = Self.decodeString(from: container, keys: [.nombreCompleto, .nombreCompletoSnake, .nombre]) ?? ""
        self.correo = Self.decodeString(from: container, keys: [.correo, .email]) ?? ""
        self.puesto = Self.decodeString(from: container, keys: [.puesto, .cargo, .rol, .role])
        self.sucursal = Self.decodeString(from: container, keys: [.sucursal, .tienda])
        self.activo = Self.decodeActive(from: container)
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

    private static func decodeActive(from container: KeyedDecodingContainer<CodingKeys>) -> Bool {
        if let flag = try? container.decode(Bool.self, forKey: .activo) {
            return flag
        }
        if let intFlag = try? container.decode(Int.self, forKey: .activo) {
            return intFlag != 0
        }
        if let status = Self.decodeString(from: container, keys: [.estado, .estatus])?.uppercased() {
            return status != "INACTIVO" && status != "INACTIVA" && status != "BAJA"
        }
        return true
    }
}

// MARK: - Requests

struct CreateEmpleadoRequest: Encodable, Sendable {
    let nombreCompleto: String
    let correo: String
    let password: String
    let puesto: String?

    private enum CodingKeys: String, CodingKey {
        case nombreCompleto
        case correo
        case password
        case puesto
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(nombreCompleto, forKey: .nombreCompleto)
        try container.encode(correo, forKey: .correo)
        try container.encode(password, forKey: .password)
        if let puesto, !puesto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            try container.encode(puesto, forKey: .puesto)
        }
    }
}

struct UpdateEmpleadoRequest: Encodable, Sendable {
    let nombreCompleto: String
    let correo: String
    let password: String?
    let puesto: String?

    private enum CodingKeys: String, CodingKey {
        case nombreCompleto
        case correo
        case password
        case puesto
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(nombreCompleto, forKey: .nombreCompleto)
        try container.encode(correo, forKey: .correo)
        if let password, !password.isEmpty {
            try container.encode(password, forKey: .password)
        }
        if let puesto, !puesto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            try container.encode(puesto, forKey: .puesto)
        }
    }
}

// MARK: - Preview Samples

extension Empleado {
    static let previewSamples: [Empleado] = [
        Empleado(id: 1, nombreCompleto: "Laura Mendoza", correo: "laura.mendoza@correo.com", puesto: "Administradora", sucursal: "Sucursal Roma"),
        Empleado(id: 2, nombreCompleto: "Diego Castillo", correo: "diego.castillo@correo.com", puesto: "Empleado"),
        Empleado(id: 3, nombreCompleto: "Regina Ortiz", correo: "regina.ortiz@correo.com", puesto: "Empleado"),
        Empleado(id: 4, nombreCompleto: "Mario Luna", correo: "mario.luna@correo.com", puesto: "Empleado")
    ]
}
