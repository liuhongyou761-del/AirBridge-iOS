import Foundation

struct RemoteFile: Codable, Identifiable {
    var id: String { name }
    let name: String
    let size: Int64?
    let mtime: Double?
    let kind: String?
    let to: String?
    let from: String?
}

struct FilesResponse: Codable {
    let files: [RemoteFile]
}

struct PairDevice: Codable {
    let id: String
    let name: String
    let platform: String
}

struct PairResponse: Codable {
    let token: String
    let device: PairDevice
}

struct PairRequest: Codable {
    let code: String
    let name: String
}

struct ErrorBody: Codable {
    let error: String?
    let message: String?
}

enum APIError: LocalizedError {
    case message(String)

    var errorDescription: String? {
        switch self {
        case .message(let text): return text
        }
    }
}

private func check(_ response: URLResponse, _ data: Data?) throws {
    guard let http = response as? HTTPURLResponse else {
        throw APIError.message("缃戠粶娌℃湁鍝嶅簲")
    }
    guard (200..<300).contains(http.statusCode) else {
        var text = "璇锋眰澶辫触锛圚TTP \(http.statusCode)锛?
        if let data = data, let body = try? JSONDecoder().decode(ErrorBody.self, from: data) {
            if let message = body.message, !message.isEmpty { text = message }
            else if let error = body.error, !error.isEmpty { text = error }
        }
        throw APIError.message(text)
    }
}

enum Pairing {
    static func pair(base: URL, code: String, name: String) async throws -> PairResponse {
        var request = URLRequest(url: base.appendingPathComponent("api/pair"))
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("AirBridge-iOS iPhone", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONEncoder().encode(PairRequest(code: code, name: name))

        let (data, response) = try await URLSession.shared.data(for: request)
        try check(response, data)
        return try JSONDecoder().decode(PairResponse.self, from: data)
    }
}

final class APIClient {
    let base: URL
    let token: String

    init(base: URL, token: String) {
        self.base = base
        self.token = token
    }

    private func endpoint(_ path: String, query: [URLQueryItem] = []) -> URL? {
        var components = URLComponents(url: base.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        var items = query
        if !token.isEmpty {
            items.append(URLQueryItem(name: "token", value: token))
        }
        components?.queryItems = items.isEmpty ? nil : items
        return components?.url
    }

    func files() async throws -> [RemoteFile] {
        guard let url = endpoint("api/files") else { throw APIError.message("鍦板潃涓嶆纭?) }
        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        let (data, response) = try await URLSession.shared.data(for: request)
        try check(response, data)
        return try JSONDecoder().decode(FilesResponse.self, from: data).files
    }

    private static let safeName = CharacterSet(charactersIn:
        "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")

    func download(_ name: String) async throws -> URL {
        let encoded = name.addingPercentEncoding(withAllowedCharacters: Self.safeName) ?? name
        let fileURL = base
            .appendingPathComponent("files")
            .appendingPathComponent(encoded)
        var components = URLComponents(url: fileURL, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "download", value: "1"),
            URLQueryItem(name: "token", value: token),
        ]
        guard let url = components?.url else {
            throw APIError.message("鍦板潃涓嶆纭?)
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 120
        let (temp, response) = try await URLSession.shared.download(for: request)
        try check(response, nil)

        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + "-" + name)
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.moveItem(at: temp, to: destination)
        return destination
    }

    func unbind(deviceID: String) async {
        guard let url = endpoint("api/devices/" + deviceID) else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.timeoutInterval = 8
        _ = try? await URLSession.shared.data(for: request)
    }
}
