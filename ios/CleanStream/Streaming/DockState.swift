import Foundation

struct DockProfileOption: Codable, Sendable, Equatable {
    let id: String
    let title: String
}

struct DockState: Codable, Sendable {
    var zoom: Double
    var minZoom: Double
    var maxZoom: Double
    var batteryLevel: Int? = nil
    var batteryState: String? = nil
    var thermal: String = "nominal"
    var phase: String = "idle"
    var statusText: String = "Ready"
    var paused: Bool = false
    var profileID: String = ""
    var profileTitle: String = ""
    var profiles: [DockProfileOption] = []
    var summary: String = ""
    var stats: String = ""
    var qualityNote: String = ""
    var focusMode: String = "auto"
    var focusPosition: Double? = nil
    var lens: String = "wide"
    var lenses: [String] = ["wide"]

    init(zoom: Double, minZoom: Double, maxZoom: Double) {
        self.zoom = zoom
        self.minZoom = minZoom
        self.maxZoom = maxZoom
    }
}

func fallbackDockState() -> DockState {
    DockState(zoom: 1, minZoom: 1, maxZoom: 1)
}
