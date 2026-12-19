import Foundation

enum SRTEndpoint {
    /// Example shown in the empty address field. The user must enter the
    /// computer's real IPv4 address.
    static let exampleURLString = "srt://192.168.1.50:9000"

    /// HaishinKit passes URL query values straight to libsrt, which uses milliseconds.
    private static let senderLatencyMilliseconds = 300
    private static let connectTimeoutMilliseconds = 2_000

    /// Accepts the short address a user types for OBS, then forces caller-mode
    /// options. OBS Media Source must use mode=listener for this URL.
    static func callerURL(from rawValue: String) -> URL? {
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
        components.queryItems = [
            URLQueryItem(name: "mode", value: "caller"),
            URLQueryItem(name: "latency", value: String(senderLatencyMilliseconds)),
            URLQueryItem(name: "conntimeo", value: String(connectTimeoutMilliseconds)),
        ]
        return components.url
    }
}
