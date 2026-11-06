import Foundation

enum APIServerPreset: String, CaseIterable, Equatable, Sendable {
    case local
    case cloud

    var title: String {
        switch self {
        case .local:
            String(localized: "本机")
        case .cloud:
            String(localized: "云端")
        }
    }

    var url: URL {
        switch self {
        case .local:
            URL(string: "http://192.168.100.212:8000")!
        case .cloud:
            URL(string: "http://39.100.116.38:8000")!
        }
    }

    var endpointLabel: String {
        guard let host = url.host else { return url.absoluteString }
        if let port = url.port {
            return "\(host):\(port)"
        }
        return host
    }

    static func matching(_ url: URL) -> APIServerPreset? {
        allCases.first { preset in
            preset.url.host == url.host && preset.url.port == url.port
        }
    }
}

enum APIServerPreference {
    static let storageKey = "kelin.apiServerPreset"

    static func current(fallback: URL, defaults: UserDefaults = .standard) -> APIServerPreset {
        if let raw = defaults.string(forKey: storageKey),
           let preset = APIServerPreset(rawValue: raw) {
            return preset
        }
        return APIServerPreset.matching(fallback) ?? .local
    }

    static func baseURL(fallback: URL, defaults: UserDefaults = .standard) -> URL {
        guard defaults.object(forKey: storageKey) != nil else {
            return fallback
        }
        return current(fallback: fallback, defaults: defaults).url
    }

    static func select(_ preset: APIServerPreset, defaults: UserDefaults = .standard) {
        defaults.set(preset.rawValue, forKey: storageKey)
    }
}
