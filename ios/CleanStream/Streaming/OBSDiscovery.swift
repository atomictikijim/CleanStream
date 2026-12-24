import Combine
import Foundation
import Network

struct DiscoveredOBS: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let ip: String
    let port: Int

    var endpointURL: String {
        "srt://\(ip):\(port)"
    }
}

/// Finds computers that run the CleanStream finder script on the local network.
/// The finder advertises the Bonjour service `_cleanstream._udp` with its IPv4 address.
@MainActor
final class OBSDiscovery: ObservableObject {
    @Published private(set) var computers: [DiscoveredOBS] = []
    @Published private(set) var isSearching = false
    @Published private(set) var message = ""

    private var browser: NWBrowser?
    private var searchToken = 0

    func start() {
        stop()
        computers = []
        message = "Searching for a computer that runs the CleanStream finder…"
        isSearching = true
        searchToken += 1
        let token = searchToken

        let parameters = NWParameters.udp
        let newBrowser = NWBrowser(
            for: .bonjourWithTXTRecord(type: "_cleanstream._udp", domain: nil),
            using: parameters
        )

        newBrowser.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in
                guard let self, self.searchToken == token else { return }
                switch state {
                case .failed(let error):
                    self.isSearching = false
                    self.message = "OBS computer search failed: \(error.localizedDescription)"
                case .cancelled:
                    self.isSearching = false
                default:
                    break
                }
            }
        }

        newBrowser.browseResultsChangedHandler = { [weak self] results, _ in
            var found: [DiscoveredOBS] = []
            for result in results {
                guard case let .service(name, _, _, _) = result.endpoint else { continue }
                guard case let .bonjour(txtRecord) = result.metadata else { continue }
                guard let ip = txtRecord["ip"], !ip.isEmpty else { continue }
                let port = Int(txtRecord["port"] ?? "") ?? 9000
                found.append(
                    DiscoveredOBS(
                        id: "\(name)|\(ip)|\(port)",
                        name: name,
                        ip: ip,
                        port: port
                    )
                )
            }
            found.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            Task { @MainActor in
                guard let self, self.searchToken == token else { return }
                self.computers = found
                if !found.isEmpty {
                    self.message = ""
                    self.isSearching = false
                }
            }
        }

        browser = newBrowser
        newBrowser.start(queue: DispatchQueue(label: "com.example.cleanstream.obs-browser"))

        Task { [weak self] in
            try? await Task.sleep(for: .seconds(8))
            guard let self, self.searchToken == token, self.isSearching else { return }
            self.isSearching = false
            if self.computers.isEmpty {
                self.message = "No computer found. Start the CleanStream finder on the OBS computer, then try again."
            }
        }
    }

    func stop() {
        searchToken += 1
        browser?.cancel()
        browser = nil
        isSearching = false
    }

    func stopAndClearMessage() {
        stop()
        message = ""
    }
}
