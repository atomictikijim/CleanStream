import AVFoundation
import Combine
import CoreGraphics
import Foundation
import HaishinKit
import SRTHaishinKit
import UIKit

@MainActor
final class StreamController: ObservableObject {
    enum Phase: Equatable {
        case idle
        case preparing(String)
        case connecting(String)
        case live
        case reconnecting(Int)
        case stopping
    }

    @Published var endpoint = ""
    @Published var profile: StreamProfile = .match1080p
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var streamSummary = ""
    @Published private(set) var networkStats = ""
    @Published private(set) var errorMessage: String?
    @Published private(set) var zoomControlURL = ""

    var canEdit: Bool { phase == .idle }

    private let mixer = MediaMixer()
    private var sessionTask: Task<Void, Never>?
    private var activeCamera: CameraReference?
    private var zoomServer: ZoomControlServer?
    private var zoomFactor: Double = 1.0
    private var maxZoomFactor: Double = 1.0
    private let zoomControlPort: UInt16 = 9001
    private let connectionCheckInterval = Duration.milliseconds(500)

    private var zoomToken: String {
        let key = "cleanStreamZoomToken"
        if let saved = UserDefaults.standard.string(forKey: key), saved.count >= 8 {
            return saved
        }
        let token = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(12))
        UserDefaults.standard.set(token, forKey: key)
        return token
    }

    private enum StreamError: LocalizedError {
        case invalidEndpoint
        case cameraPermissionDenied
        case cameraUnavailable
        case connectionFailed

        var errorDescription: String? {
            switch self {
            case .invalidEndpoint:
                return "Enter the computer's address, like \(SRTEndpoint.exampleURLString)."
            case .cameraPermissionDenied:
                return "Camera access is off. Allow CleanStream to use the camera in Settings."
            case .cameraUnavailable:
                return "No rear camera is available."
            case .connectionFailed:
                return "OBS did not accept the connection. Check the OBS address, the listener, and the firewall for UDP 9000."
            }
        }
    }

    func start() {
        guard phase == .idle else { return }

        errorMessage = nil
        streamSummary = ""
        networkStats = ""

        guard let url = SRTEndpoint.callerURL(from: endpoint) else {
            errorMessage = StreamError.invalidEndpoint.localizedDescription
            return
        }

        let selectedProfile = profile
        UIApplication.shared.isIdleTimerDisabled = true
        phase = .preparing("Checking camera access…")

        sessionTask = Task { [weak self] in
            guard let self else { return }
            await self.runSession(url: url, profile: selectedProfile)
        }
    }

    func stop() async {
        guard phase != .idle, phase != .stopping, let task = sessionTask else { return }

        phase = .stopping
        sessionTask = nil
        task.cancel()
        await task.value
    }

    /// Owns the whole session: setup, live monitoring, reconnects, and cleanup.
    /// Only one task can run at a time because a new session cannot start until idle.
    private func runSession(url: URL, profile: StreamProfile) async {
        var connection: SRTConnection?
        var stream: SRTStream?
        var failure: Error?

        do {
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            try Task.checkCancellation()
            guard granted else { throw StreamError.cameraPermissionDenied }
            guard let camera = AVCaptureDevice.default(
                .builtInWideAngleCamera,
                for: .video,
                position: .back
            ) else {
                throw StreamError.cameraUnavailable
            }

            phase = .preparing("Configuring encoder…")
            try await mixer.attachVideo(camera)
            try await mixer.setFrameRate(profile.frameRate)
            await mixer.setVideoOrientation(.landscapeRight)
            configureZoom()
            await mixer.startRunning()
            try Task.checkCancellation()
            await startZoomControl()

            phase = .connecting(url.host ?? "OBS")
            do {
                let initial = try await connectFresh(url: url, profile: profile)
                connection = initial.connection
                stream = initial.stream
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                throw StreamError.connectionFailed
            }

            phase = .live
            streamSummary = summary(for: profile)
            networkStats = ""

            while !Task.isCancelled {
                guard let activeConnection = connection, let activeStream = stream else {
                    throw StreamError.connectionFailed
                }
                try await monitorConnection(connection: activeConnection, stream: activeStream)
                try Task.checkCancellation()

                phase = .reconnecting(1)
                networkStats = ""
                await closeCurrent(stream: activeStream, connection: activeConnection)
                stream = nil
                connection = nil

                var attempt = 1
                while !Task.isCancelled {
                    phase = .reconnecting(attempt)
                    if attempt > 1 {
                        try await Task.sleep(for: reconnectDelay(afterAttempt: attempt - 1))
                    }

                    do {
                        let reconnected = try await connectFresh(url: url, profile: profile)
                        connection = reconnected.connection
                        stream = reconnected.stream
                        errorMessage = nil
                        networkStats = ""
                        phase = .live
                        break
                    } catch is CancellationError {
                        throw CancellationError()
                    } catch {
                        attempt += 1
                    }
                }
                try Task.checkCancellation()
            }
        } catch is CancellationError {
            // The user stopped the stream, or the app went to the background.
        } catch {
            if !Task.isCancelled {
                failure = error
            }
        }

        phase = .stopping

        await closeCurrent(stream: stream, connection: connection)
        await mixer.stopRunning()
        try? await mixer.attachVideo(nil)

        if let zoomServer {
            await zoomServer.stop()
        }
        zoomServer = nil
        activeCamera = nil
        zoomControlURL = ""
        zoomFactor = 1.0
        maxZoomFactor = 1.0
        streamSummary = ""
        networkStats = ""
        errorMessage = failure?.localizedDescription
        sessionTask = nil
        phase = .idle
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// Connects a new SRT connection and stream, then attaches the stream to the
    /// running mixer. The mixer and camera stay active during reconnect attempts.
    private func connectFresh(
        url: URL,
        profile: StreamProfile
    ) async throws -> (connection: SRTConnection, stream: SRTStream) {
        let connection = SRTConnection()
        let stream = SRTStream(connection: connection)

        do {
            var video = await stream.videoSettings
            video.videoSize = CGSize(width: profile.width, height: profile.height)
            video.bitRate = profile.bitRate
            video.expectedFrameRate = profile.frameRate
            video.profileLevel = profile.profileLevel
            video.allowFrameReordering = false
            video.maxKeyFrameIntervalDuration = profile.keyFrameIntervalSeconds
            video.isLowLatencyRateControlEnabled = true
            try await stream.setVideoSettings(video)

            // Video only: no microphone is attached and no audio is expected.
            await stream.setExpectedMedias([.video])

            try await connection.connect(url)
            try Task.checkCancellation()
            guard await connection.connected else { throw StreamError.connectionFailed }

            await mixer.addOutput(stream)
            await stream.publish()
            try Task.checkCancellation()

            let readyState = await stream.readyState
            guard readyState == .publishing else { throw StreamError.connectionFailed }
            return (connection, stream)
        } catch {
            await mixer.removeOutput(stream)
            await stream.close()
            await connection.close()
            throw error
        }
    }

    /// Watches the active connection until it drops or the task is cancelled.
    private func monitorConnection(connection: SRTConnection, stream: SRTStream) async throws {
        while !Task.isCancelled {
            try await Task.sleep(for: connectionCheckInterval)

            let isConnected = await connection.connected
            let readyState = await stream.readyState
            guard isConnected, readyState == .publishing else { return }

            if let performance = await connection.performanceData {
                networkStats = String(
                    format: "TX %.2f Mbps · RTT %.0f ms",
                    performance.mbpsSendRate,
                    performance.msRTT
                )
            }
        }
        throw CancellationError()
    }

    private func closeCurrent(stream: SRTStream?, connection: SRTConnection?) async {
        if let stream {
            await mixer.removeOutput(stream)
            await stream.close()
        }
        await connection?.close()
    }

    private func reconnectDelay(afterAttempt attempt: Int) -> Duration {
        switch attempt {
        case 1:
            return .seconds(1)
        case 2:
            return .seconds(2)
        case 3:
            return .seconds(3)
        default:
            return .seconds(5)
        }
    }

    private func configureZoom() {
        guard let camera = AVCaptureDevice.default(
            .builtInWideAngleCamera,
            for: .video,
            position: .back
        ) else { return }

        activeCamera = CameraReference(camera)
        maxZoomFactor = max(1.0, min(Double(camera.maxAvailableVideoZoomFactor), 5.0))
        zoomFactor = 1.0
        do {
            try camera.lockForConfiguration()
            camera.videoZoomFactor = 1.0
            camera.unlockForConfiguration()
        } catch {
            // The stream still works at the camera's current zoom.
        }
    }

    private func startZoomControl() async {
        let server = ZoomControlServer(
            port: zoomControlPort,
            token: zoomToken,
            stateProvider: { [weak self] in
                guard let self else { return ZoomState(zoom: 1, minZoom: 1, maxZoom: 1) }
                return await self.currentZoomState()
            },
            zoomSetter: { [weak self] factor in
                guard let self else { return ZoomState(zoom: 1, minZoom: 1, maxZoom: 1) }
                return await self.applyZoom(factor)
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

    private func currentZoomState() -> ZoomState {
        var state = ZoomState(zoom: zoomFactor, minZoom: 1, maxZoom: maxZoomFactor)
        let battery = batteryStatus()
        state.batteryLevel = battery.level
        state.batteryState = battery.state
        return state
    }

    private func batteryStatus() -> (level: Int?, state: String?) {
        let device = UIDevice.current
        if !device.isBatteryMonitoringEnabled {
            device.isBatteryMonitoringEnabled = true
        }
        let rawLevel = device.batteryLevel
        let level = rawLevel >= 0 ? Int((rawLevel * 100).rounded()) : nil
        switch device.batteryState {
        case .charging:
            return (level, "charging")
        case .full:
            return (level, "full")
        case .unplugged:
            return (level, "unplugged")
        default:
            return (level, nil)
        }
    }

    private func applyZoom(_ requested: Double) -> ZoomState {
        guard let camera = activeCamera?.device, requested.isFinite else {
            return currentZoomState()
        }

        let clamped = min(max(requested, 1.0), maxZoomFactor)
        do {
            try camera.lockForConfiguration()
            camera.videoZoomFactor = CGFloat(clamped)
            camera.unlockForConfiguration()
            zoomFactor = clamped
        } catch {
            // Keep the last zoom value that worked.
        }
        return currentZoomState()
    }

    private func summary(for profile: StreamProfile) -> String {
        "\(profile.width)×\(profile.height) · \(Int(profile.frameRate)) fps · \(profile.bitRate / 1000) kbps · H.264"
    }
}

/// Keeps the camera available to the zoom API while HaishinKit uses it.
/// AVCaptureDevice supports configuration from any thread.
private final class CameraReference: @unchecked Sendable {
    let device: AVCaptureDevice

    init(_ device: AVCaptureDevice) {
        self.device = device
    }
}
