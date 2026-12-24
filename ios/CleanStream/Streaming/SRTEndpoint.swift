import Foundation

enum SRTEndpoint {
    /// Example shown in the empty address field. The user must enter the
    /// computer's real IPv4 address, or find the computer with the finder script.
    static let exampleURLString = "srt://192.168.1.50:9000"
    static let passphraseMinLength = 10
    static let passphraseMaxLength = 79

    /// HaishinKit passes URL query values straight to libsrt, which uses milliseconds.
    private static let senderLatencyMilliseconds = 300
    private static let connectTimeoutMilliseconds = 2_000

    /// Returns a short message when an SRT passphrase is not valid.
    /// The app limits the text to plain characters so the OBS URL needs no escaping.
    static func passphraseProblem(_ rawValue: String) -> String? {
        let value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        guard value.count >= passphraseMinLength, value.count <= passphraseMaxLength else {
            return "Passphrase must be \(passphraseMinLength) to \(passphraseMaxLength) characters."
        }
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        guard value.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return "Passphrase can use only letters, numbers, hyphens, and underscores."
        }
        return nil
    }

    /// Accepts the short address a user types for OBS, then forces caller-mode
    /// options. OBS Media Source must use mode=listener for this URL.
    static func callerURL(from rawValue: String, passphrase: String = "") -> URL? {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var components = URLComponents(string: trimmed) else { return nil }

        let path = components.path
        guard components.scheme?.lowercased() == "srt",
              let host = components.host, !host.isEmpty,
              let port = components.port, (1...65_535).contains(port),
              path.isEmpty || path == "/"
        else { return nil }

        components.scheme = "srt"
        components.path = ""
        components.fragment = nil
        var items = [
            URLQueryItem(name: "mode", value: "caller"),
            URLQueryItem(name: "latency", value: String(senderLatencyMilliseconds)),
            URLQueryItem(name: "conntimeo", value: String(connectTimeoutMilliseconds)),
        ]
        let cleanPassphrase = passphrase.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanPassphrase.isEmpty {
            items.append(URLQueryItem(name: "passphrase", value: cleanPassphrase))
        }
        components.queryItems = items
        return components.url
    }
}
