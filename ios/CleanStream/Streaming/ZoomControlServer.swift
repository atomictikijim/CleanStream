import Foundation
import Network

struct ZoomState: Codable, Sendable {
    let zoom: Double
    let minZoom: Double
    let maxZoom: Double
    var batteryLevel: Int? = nil
    var batteryState: String? = nil
}

/// Serves a small control page and zoom API on the local network.
/// OBS loads the page in a Custom Browser Dock. The token in the path
/// blocks other devices on the network from changing the zoom by accident.
actor ZoomControlServer {
    private let port: UInt16
    private let token: String
    private let stateProvider: @Sendable () async -> ZoomState
    private let zoomSetter: @Sendable (Double) async -> ZoomState
    private var listener: NWListener?

    init(
        port: UInt16,
        token: String,
        stateProvider: @escaping @Sendable () async -> ZoomState,
        zoomSetter: @escaping @Sendable (Double) async -> ZoomState
    ) {
        self.port = port
        self.token = token
        self.stateProvider = stateProvider
        self.zoomSetter = zoomSetter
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
                body: Data(Self.controlPage.utf8),
                on: connection
            )

        case ("GET", "state"):
            let state = await stateProvider()
            respond(
                status: "200 OK",
                contentType: "application/json",
                body: jsonData(for: state),
                on: connection
            )

        case ("POST", "zoom"):
            var components = URLComponents()
            components.query = request.query
            guard let raw = components.queryItems?.first(where: { $0.name == "factor" })?.value,
                  let factor = Double(raw),
                  factor.isFinite
            else {
                respond(
                    status: "400 Bad Request",
                    contentType: "text/plain; charset=utf-8",
                    body: Data("Bad zoom value".utf8),
                    on: connection
                )
                return
            }

            let state = await zoomSetter(factor)
            respond(
                status: "200 OK",
                contentType: "application/json",
                body: jsonData(for: state),
                on: connection
            )

        default:
            respond(
                status: "404 Not Found",
                contentType: "text/plain; charset=utf-8",
                body: Data("Not found".utf8),
                on: connection
            )
        }
    }

    private func jsonData(for state: ZoomState) -> Data {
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

    private static let controlPage = #"""
    <!doctype html>
    <html lang="en">
    <head>
    <meta charset="utf-8">
    <title>CleanStream Zoom</title>
    <style>
      :root { color-scheme: dark; }
      body { margin: 0; padding: 10px 12px; background: #161616; color: #eee; font: 14px -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; }
      h1 { margin: 0 0 8px; font-size: 14px; font-weight: 600; }
      .row { display: flex; align-items: center; gap: 8px; margin-bottom: 8px; }
      button { flex: 1; min-height: 36px; border: 1px solid #444; border-radius: 8px; background: #262626; color: #eee; font: inherit; font-weight: 600; cursor: pointer; }
      button:hover { background: #363636; }
      button:disabled { opacity: 0.4; cursor: default; }
      input[type=range] { width: 100%; margin: 0; }
      #status { color: #aaa; font-variant-numeric: tabular-nums; }
      #battery { color: #aaa; font-variant-numeric: tabular-nums; margin-bottom: 4px; }
      #battery.low { color: #ff8a65; }
      #error { color: #ff8a65; min-height: 18px; margin-top: 4px; }
    </style>
    </head>
    <body>
    <h1>CleanStream camera zoom</h1>
    <div class="row">
      <button id="out" type="button" aria-label="Zoom out">−</button>
      <button id="reset" type="button">1×</button>
      <button id="in" type="button" aria-label="Zoom in">+</button>
    </div>
    <div class="row">
      <input id="slider" type="range" min="1" max="5" step="0.25" value="1" aria-label="Zoom">
    </div>
    <div class="row">
      <button class="preset" data-factor="1" type="button">1×</button>
      <button class="preset" data-factor="2" type="button">2×</button>
      <button class="preset" data-factor="3" type="button">3×</button>
    </div>
    <div id="status">Zoom 1×</div>
    <div id="battery">Battery —</div>
    <div id="error"></div>
    <script>
    const slider = document.getElementById('slider');
    const status = document.getElementById('status');
    const battery = document.getElementById('battery');
    const error = document.getElementById('error');
    const zoomIn = document.getElementById('in');
    const zoomOut = document.getElementById('out');
    let state = { zoom: 1, minZoom: 1, maxZoom: 1, batteryLevel: null, batteryState: null };

    function formatZoom(value) {
      return value.toFixed(2).replace(/\.?0+$/, '');
    }

    function show(next) {
      state = next;
      slider.min = state.minZoom;
      slider.max = state.maxZoom;
      slider.value = state.zoom;
      status.textContent = 'Zoom ' + formatZoom(state.zoom) + '× · max ' + formatZoom(state.maxZoom) + '×';
      if (typeof state.batteryLevel === 'number') {
        let text = 'Battery ' + state.batteryLevel + '%';
        if (state.batteryState === 'charging') text += ' · charging';
        else if (state.batteryState === 'full') text += ' · full';
        battery.textContent = text;
        const pluggedIn = state.batteryState === 'charging' || state.batteryState === 'full';
        battery.classList.toggle('low', state.batteryLevel <= 20 && !pluggedIn);
      } else {
        battery.textContent = 'Battery —';
        battery.classList.remove('low');
      }
      zoomOut.disabled = state.zoom <= state.minZoom + 0.001;
      zoomIn.disabled = state.zoom >= state.maxZoom - 0.001;
      document.querySelectorAll('button[data-factor]').forEach((button) => {
        button.disabled = Number(button.dataset.factor) > state.maxZoom + 0.001;
      });
    }

    async function refresh() {
      try {
        const response = await fetch('state', { cache: 'no-store' });
        if (!response.ok) throw new Error('state ' + response.status);
        show(await response.json());
        error.textContent = '';
      } catch (e) {
        error.textContent = 'Phone not reachable. Keep CleanStream live.';
        battery.textContent = 'Battery —';
        battery.classList.remove('low');
      }
    }

    async function setZoom(factor) {
      const target = Math.min(Math.max(factor, state.minZoom), state.maxZoom);
      error.textContent = '';
      try {
        const response = await fetch('zoom?factor=' + encodeURIComponent(target.toFixed(3)), {
          method: 'POST',
          cache: 'no-store'
        });
        if (!response.ok) throw new Error('zoom ' + response.status);
        show(await response.json());
      } catch (e) {
        error.textContent = 'Zoom command failed. Check that CleanStream is live on the same network.';
      }
    }

    zoomOut.addEventListener('click', () => setZoom(state.zoom - 0.25));
    zoomIn.addEventListener('click', () => setZoom(state.zoom + 0.25));
    document.getElementById('reset').addEventListener('click', () => setZoom(1));
    document.querySelectorAll('button[data-factor]').forEach((button) => {
      button.addEventListener('click', () => setZoom(Number(button.dataset.factor)));
    });
    slider.addEventListener('change', () => setZoom(Number(slider.value)));
    setInterval(refresh, 1000);
    refresh();
    </script>
    </body>
    </html>
    """#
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
