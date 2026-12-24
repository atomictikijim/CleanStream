import Foundation

extension StreamController {
    func startZoomControl() async {
        let server = ZoomControlServer(
            port: zoomControlPort,
            token: zoomToken,
            stateProvider: { [weak self] in
                await self?.dockState() ?? fallbackDockState()
            },
            zoomSetter: { [weak self] factor in
                await self?.applyZoom(factor) ?? fallbackDockState()
            },
            focusSetter: { [weak self] mode, position in
                await self?.applyFocus(mode: mode, position: position) ?? fallbackDockState()
            },
            lensSetter: { [weak self] lens in
                await self?.selectLens(lens) ?? fallbackDockState()
            },
            profileSetter: { [weak self] id in
                await self?.selectProfileFromDock(id) ?? fallbackDockState()
            },
            pauseSetter: { [weak self] paused in
                await self?.setPaused(paused) ?? fallbackDockState()
            }
        )

        do {
            try await server.start()
            zoomServer = server
            if let ip = LocalIPv4Address.preferred() {
                zoomControlURL = "http://\(ip):\(zoomControlPort)/\(zoomToken)/"
            } else {
                zoomControlURL = ""
            }
        } catch {
            zoomServer = nil
            zoomControlURL = ""
        }
    }

    func dockState() -> DockState {
        var state = DockState(zoom: zoomFactor, minZoom: 1, maxZoom: maxZoomFactor)
        let battery = batteryStatus()
        state.batteryLevel = battery.level
        state.batteryState = battery.state
        state.thermal = thermalName()
        state.phase = phaseName
        if pauseRequested {
            state.statusText = phase == .paused ? "Paused" : "Pausing…"
        } else {
            state.statusText = dockStatusText
        }
        state.paused = pauseRequested || phase == .paused
        state.profileID = profile.id
        state.profileTitle = profile.title
        state.profiles = StreamProfile.allCases.map {
            DockProfileOption(id: $0.id, title: $0.title)
        }
        state.summary = streamSummary.isEmpty ? summary() : streamSummary
        state.stats = networkStats
        state.qualityNote = qualityNote
        state.focusMode = focusModeName
        state.focusPosition = focusLockedPosition
        state.lens = activeLensName
        state.lenses = availableLensNames
        return state
    }

    var phaseName: String {
        switch phase {
        case .idle:
            return "idle"
        case .preparing:
            return "preparing"
        case .connecting:
            return "connecting"
        case .live:
            return "live"
        case .reconnecting:
            return "reconnecting"
        case .paused:
            return "paused"
        case .stopping:
            return "stopping"
        }
    }

    var dockStatusText: String {
        switch phase {
        case .idle:
            return "Ready"
        case .preparing(let text):
            return text
        case .connecting(let host):
            return "Waiting for OBS at \(host)…"
        case .live:
            return "Live to OBS"
        case .reconnecting(let attempt):
            return attempt == 1 ? "Reconnecting…" : "Reconnecting… (\(attempt))"
        case .paused:
            return "Paused"
        case .stopping:
            return "Stopping…"
        }
    }

    func selectProfileFromDock(_ id: String) -> DockState {
        guard let newProfile = StreamProfile.allCases.first(where: { $0.id == id }) else {
            return dockState()
        }
        if newProfile != profile {
            profile = newProfile
            resetNetworkAdjustments()
            updateQualityNote()
            streamSummary = summary()
            switch phase {
            case .preparing, .connecting, .live, .reconnecting:
                restartRequested = true
            default:
                break
            }
        }
        return dockState()
    }

    func setPaused(_ paused: Bool) -> DockState {
        if paused {
            switch phase {
            case .preparing, .connecting, .live, .reconnecting:
                pauseRequested = true
            default:
                break
            }
        } else {
            pauseRequested = false
        }
        return dockState()
    }

    func summary() -> String {
        "\(profile.width)×\(profile.height) · \(Int(profile.frameRate)) fps · \(profile.bitRate / 1000) kbps · H.264"
    }
}
