//
//  NetworkManager.swift
//  CineClub
//

import Foundation

// MARK: - HTTP Method

enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
}

// MARK: - API Error

enum APIError: LocalizedError, Sendable {
    case invalidURL
    case encodingError(String)
    case networkError(String)
    case invalidResponse
    case httpError(statusCode: Int, message: String?)
    case decodingError(String)
    case emptyData

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "La URL de la solicitud no es válida."
        case .encodingError(let details):
            return "No se pudieron preparar los datos para enviar: \(details)"
        case .networkError(let details):
            return "Error de conexión. Verifica tu internet e intenta de nuevo. (\(details))"
        case .invalidResponse:
            return "La respuesta del servidor no es válida."
        case .httpError(let statusCode, let message):
            if let message, !message.isEmpty {
                return message
            }
            switch statusCode {
            case 400:
                return "Solicitud inválida. Revisa los datos ingresados."
            case 401:
                return "Credenciales incorrectas o sesión no autorizada."
            case 403:
                return "No tienes permisos para realizar esta acción."
            case 404:
                return "No se encontró el recurso solicitado."
            case 409:
                return "Ya existe un registro con estos datos."
            case 500...599:
                return "Error interno del servidor (\(statusCode)). Intenta más tarde."
            default:
                return "Error del servidor (HTTP \(statusCode))."
            }
        case .decodingError:
            return "No se pudo interpretar la respuesta del servidor."
        case .emptyData:
            return "El servidor devolvió una respuesta vacía."
        }
    }
}

// MARK: - Network Manager

final class NetworkManager {
    static let shared = NetworkManager()

    let baseURL: String
    private let session: URLSession
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(
        baseURL: String = "https://cineclub-api-ios.onrender.com/cineclub_api/resources",
        session: URLSession? = nil
    ) {
        self.baseURL = baseURL.hasSuffix("/") ? String(baseURL.dropLast()) : baseURL

        if let session {
            self.session = session
        } else {
            let configuration = URLSessionConfiguration.default
            configuration.timeoutIntervalForRequest = 60
            configuration.timeoutIntervalForResource = 90
            self.session = URLSession(configuration: configuration)
        }

        let jsonEncoder = JSONEncoder()
        self.encoder = jsonEncoder

        let jsonDecoder = JSONDecoder()
        self.decoder = jsonDecoder
    }

    // MARK: - Generic Request (Decodable Response)

    func request<T: Decodable>(
        endpoint: String,
        method: HTTPMethod = .get,
        queryItems: [URLQueryItem]? = nil,
        body: (any Encodable)? = nil
    ) async throws -> T {
        let urlRequest = try buildRequest(
            endpoint: endpoint,
            method: method,
            queryItems: queryItems,
            body: body
        )

        let (data, httpResponse) = try await perform(urlRequest)
        try validateStatusCode(httpResponse: httpResponse, data: data)

        guard !data.isEmpty else {
            throw APIError.emptyData
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            let rawJSON = String(data: data, encoding: .utf8) ?? "<No se pudo convertir Data a UTF-8 (\(data.count) bytes)>"
            print("""
            ❌ [NetworkManager] Error de JSONDecoder
            • Endpoint: \(method.rawValue) \(urlRequest.url?.absoluteString ?? endpoint)
            • Status HTTP: \(httpResponse.statusCode)
            • Tipo esperado: \(String(describing: T.self))
            • Error: \(error)
            • JSON crudo:
            \(rawJSON)
            """)
            throw APIError.decodingError(error.localizedDescription)
        }
    }

    // MARK: - Request Without Decoded Body (e.g., 204 No Content / DELETE)

    func requestWithoutResponse(
        endpoint: String,
        method: HTTPMethod,
        queryItems: [URLQueryItem]? = nil,
        body: (any Encodable)? = nil
    ) async throws {
        let urlRequest = try buildRequest(
            endpoint: endpoint,
            method: method,
            queryItems: queryItems,
            body: body
        )

        let (data, httpResponse) = try await perform(urlRequest)
        try validateStatusCode(httpResponse: httpResponse, data: data)
    }

    // MARK: - Private Helpers

    private func buildRequest(
        endpoint: String,
        method: HTTPMethod,
        queryItems: [URLQueryItem]?,
        body: (any Encodable)?
    ) throws -> URLRequest {
        let normalizedEndpoint = endpoint.hasPrefix("/") ? endpoint : "/\(endpoint)"
        let fullURLString = "\(baseURL)\(normalizedEndpoint)"

        guard var components = URLComponents(string: fullURLString) else {
            throw APIError.invalidURL
        }

        if let queryItems, !queryItems.isEmpty {
            components.queryItems = (components.queryItems ?? []) + queryItems
        }

        guard let url = components.url else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            do {
                request.httpBody = try encodeBody(body)
            } catch {
                throw APIError.encodingError(error.localizedDescription)
            }
        }

        return request
    }

    private func encodeBody<B: Encodable>(_ body: B) throws -> Data {
        try encoder.encode(body)
    }

    private func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.networkError(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        return (data, httpResponse)
    }

    private func validateStatusCode(httpResponse: HTTPURLResponse, data: Data) throws {
        guard (200...299).contains(httpResponse.statusCode) else {
            let serverMessage = extractErrorMessage(from: data)
            let rawResponse = String(data: data, encoding: .utf8) ?? ""
            print("""
            ⚠️ [NetworkManager] Error HTTP \(httpResponse.statusCode)
            • URL: \(httpResponse.url?.absoluteString ?? "desconocida")
            • Respuesta cruda: \(rawResponse)
            """)
            throw APIError.httpError(statusCode: httpResponse.statusCode, message: serverMessage)
        }
    }

    private func extractErrorMessage(from data: Data) -> String? {
        guard !data.isEmpty else { return nil }

        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let candidateKeys = ["mensaje", "message", "error", "detalle", "detail"]
            for key in candidateKeys {
                if let value = json[key] as? String, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    return value
                }
            }
        }

        if let plainText = String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !plainText.isEmpty,
           !plainText.hasPrefix("<") { // Avoid displaying raw HTML error pages
            return plainText
        }

        return nil
    }
}
