import Foundation
import Network

/// Serves a small control page and camera API on the local network.
/// OBS loads the page in a Custom Browser Dock. The token in the path
/// blocks other devices on the network from changing the stream by accident.
actor ZoomControlServer {
    private let port: UInt16
    private let token: String
    private let stateProvider: @Sendable () async -> DockState
    private let zoomSetter: @Sendable (Double) async -> DockState
    private let focusSetter: @Sendable (String, Double?) async -> DockState
    private let lensSetter: @Sendable (String) async -> DockState
    private let profileSetter: @Sendable (String) async -> DockState
    private let pauseSetter: @Sendable (Bool) async -> DockState
    private var listener: NWListener?

    init(
        port: UInt16,
        token: String,
        stateProvider: @escaping @Sendable () async -> DockState,
        zoomSetter: @escaping @Sendable (Double) async -> DockState,
        focusSetter: @escaping @Sendable (String, Double?) async -> DockState,
        lensSetter: @escaping @Sendable (String) async -> DockState,
        profileSetter: @escaping @Sendable (String) async -> DockState,
        pauseSetter: @escaping @Sendable (Bool) async -> DockState
    ) {
        self.port = port
        self.token = token
        self.stateProvider = stateProvider
        self.zoomSetter = zoomSetter
        self.focusSetter = focusSetter
        self.lensSetter = lensSetter
        self.profileSetter = profileSetter
        self.pauseSetter = pauseSetter
    }

    func start() throws {
        guard listener == nil else { return }
        guard let nwPort = NWEndpoint.Port(rawValue: port) else { return }

        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        let listener = try NWListener(using: parameters, on: nwPort)
        listener.newConnectionHandler = { [weak self] connection in
            Task { await self?.accept(connection) }
        }
        listener.start(queue: DispatchQueue(label: "com.example.cleanstream.zoom-listener"))
        self.listener = listener
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func accept(_ connection: NWConnection) {
        connection.start(queue: DispatchQueue(label: "com.example.cleanstream.zoom-connection"))
        receive(on: connection, buffer: Data())
    }

    private nonisolated func receive(on connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] data, _, isComplete, error in
            var next = buffer
            if let data {
                next.append(data)
            }

            if let request = HTTPRequest(data: next) {
                Task { await self?.handle(request, on: connection) }
                return
            }

            if isComplete || error != nil || next.count > 65_536 {
                connection.cancel()
                return
            }

            self?.receive(on: connection, buffer: next)
        }
    }

    private func handle(_ request: HTTPRequest, on connection: NWConnection) async {
        let prefix = "/\(token)/"
        guard request.path.hasPrefix(prefix) else {
            respond(
                status: "404 Not Found",
                contentType: "text/plain; charset=utf-8",
                body: Data("Not found".utf8),
                on: connection
            )
            return
        }

        let route = String(request.path.dropFirst(prefix.count))
        switch (request.method, route) {
        case ("GET", ""):
            respond(
                status: "200 OK",
                contentType: "text/html; charset=utf-8",
                body: Data(ControlPage.html.utf8),
                on: connection
            )

        case ("GET", "state"):
            let state = await stateProvider()
            respondJSON(state, on: connection)

        case ("POST", "zoom"):
            guard let raw = queryValue("factor", in: request.query),
                  let factor = Double(raw),
                  factor.isFinite
            else {
                respondText(status: "400 Bad Request", body: "Bad zoom value", on: connection)
                return
            }
            let state = await zoomSetter(factor)
            respondJSON(state, on: connection)

        case ("POST", "focus"):
            let mode = queryValue("mode", in: request.query) ?? "auto"
            if mode == "locked",
               let raw = queryValue("position", in: request.query),
               let position = Double(raw),
               position.isFinite
            {
                let state = await focusSetter("locked", position)
                respondJSON(state, on: connection)
            } else {
                let state = await focusSetter("auto", nil)
                respondJSON(state, on: connection)
            }

        case ("POST", "lens"):
            guard let name = queryValue("name", in: request.query), !name.isEmpty else {
                respondText(status: "400 Bad Request", body: "Bad lens value", on: connection)
                return
            }
            let state = await lensSetter(name)
            respondJSON(state, on: connection)

        case ("POST", "profile"):
            guard let id = queryValue("id", in: request.query), !id.isEmpty else {
                respondText(status: "400 Bad Request", body: "Bad profile value", on: connection)
                return
            }
            let state = await profileSetter(id)
            respondJSON(state, on: connection)

        case ("POST", "pause"):
            guard let raw = queryValue("paused", in: request.query),
                  raw == "true" || raw == "false"
            else {
                respondText(status: "400 Bad Request", body: "Bad pause value", on: connection)
                return
            }
            let state = await pauseSetter(raw == "true")
            respondJSON(state, on: connection)

        default:
            respondText(status: "404 Not Found", body: "Not found", on: connection)
        }
    }

    private func queryValue(_ name: String, in query: String) -> String? {
        var components = URLComponents()
        components.query = query
        return components.queryItems?.first(where: { $0.name == name })?.value
    }

    private func respondText(status: String, body: String, on connection: NWConnection) {
        respond(
            status: status,
            contentType: "text/plain; charset=utf-8",
            body: Data(body.utf8),
            on: connection
        )
    }

    private func respondJSON(_ state: DockState, on connection: NWConnection) {
        respond(
            status: "200 OK",
            contentType: "application/json",
            body: jsonData(for: state),
            on: connection
        )
    }

    private func jsonData(for state: DockState) -> Data {
        (try? JSONEncoder().encode(state)) ?? Data("{}".utf8)
    }

    private func respond(
        status: String,
        contentType: String,
        body: Data,
        on connection: NWConnection
    ) {
        let header = "HTTP/1.1 \(status)\r\nContent-Type: \(contentType)\r\nContent-Length: \(body.count)\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        var response = Data(header.utf8)
        response.append(body)
        connection.send(content: response, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}

private struct HTTPRequest: Sendable {
    let method: String
    let path: String
    let query: String

    init?(data: Data) {
        guard let headerEnd = data.range(of: Data("\r\n\r\n".utf8)),
              let text = String(data: data[..<headerEnd.lowerBound], encoding: .utf8),
              let requestLine = text.split(separator: "\r\n", maxSplits: 1).first
        else { return nil }

        let parts = requestLine.split(separator: " ")
        guard parts.count >= 2 else { return nil }

        method = String(parts[0]).uppercased()
        let target = String(parts[1])
        if let mark = target.firstIndex(of: "?") {
            path = String(target[..<mark])
            query = String(target[target.index(after: mark)...])
        } else {
            path = target
            query = ""
        }
    }
}
