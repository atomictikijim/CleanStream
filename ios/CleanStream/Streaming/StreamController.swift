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
        case stopping
    }

    @Published var endpoint = ""
    @Published var profile: StreamProfile = .match1080p
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var streamSummary = ""
    @Published private(set) var networkStats = ""
    @Published private(set) var errorMessage: String?

    var canEdit: Bool { phase == .idle }

    private let mixer = MediaMixer()
    private var sessionTask: Task<Void, Never>?

    private enum StreamError: LocalizedError {
        case invalidEndpoint
        case cameraPermissionDenied
        case cameraUnavailable
        case connectionFailed
        case disconnected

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
            case .disconnected:
                return "The OBS connection closed. Check OBS and the network, then start the stream again."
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

    /// Owns the whole session: setup, live monitoring, and cleanup. Only one
    /// task can run at a time because a new session cannot start until idle.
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

            let srtConnection = SRTConnection()
            let srtStream = SRTStream(connection: srtConnection)
            connection = srtConnection
            stream = srtStream

            phase = .preparing("Configuring encoder…")
            try await mixer.attachVideo(camera)
            try await mixer.setFrameRate(profile.frameRate)
            await mixer.setVideoOrientation(.landscapeRight)

            var video = await srtStream.videoSettings
            video.videoSize = CGSize(width: profile.width, height: profile.height)
            video.bitRate = profile.bitRate
            video.expectedFrameRate = profile.frameRate
            video.profileLevel = profile.profileLevel
            video.allowFrameReordering = false
            video.maxKeyFrameIntervalDuration = profile.keyFrameIntervalSeconds
            video.isLowLatencyRateControlEnabled = true
            try await srtStream.setVideoSettings(video)

            // Video only: no microphone is attached and no audio is expected.
            await srtStream.setExpectedMedias([.video])
            await mixer.addOutput(srtStream)
            await mixer.startRunning()
            try Task.checkCancellation()

            phase = .connecting(url.host ?? "OBS")
            do {
                try await srtConnection.connect(url)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                throw StreamError.connectionFailed
            }
            try Task.checkCancellation()
            guard await srtConnection.connected else { throw StreamError.connectionFailed }

            await srtStream.publish()
            try Task.checkCancellation()

            phase = .live
            streamSummary = "\(profile.width)×\(profile.height) · \(Int(profile.frameRate)) fps · \(profile.bitRate / 1000) kbps · H.264"

            while !Task.isCancelled {
                try await Task.sleep(for: .seconds(1))
                guard await srtConnection.connected else { throw StreamError.disconnected }
                if let performance = await srtConnection.performanceData {
                    networkStats = String(
                        format: "TX %.2f Mbps · RTT %.0f ms",
                        performance.mbpsSendRate,
                        performance.msRTT
                    )
                }
            }
        } catch is CancellationError {
            // The user stopped the stream, or the app went to the background.
        } catch {
            if !Task.isCancelled {
                failure = error
            }
        }

        phase = .stopping

        if let stream {
            await mixer.removeOutput(stream)
            await stream.close()
        }
        await mixer.stopRunning()
        try? await mixer.attachVideo(nil)
        await connection?.close()

        streamSummary = ""
        networkStats = ""
        errorMessage = failure?.localizedDescription
        sessionTask = nil
        phase = .idle
        UIApplication.shared.isIdleTimerDisabled = false
    }
}
