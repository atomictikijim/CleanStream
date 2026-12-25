import AVFoundation
import Foundation
import HaishinKit
import SRTHaishinKit
import UIKit

extension StreamController {
    /// Owns the whole session: setup, live monitoring, reconnects, pause, and cleanup.
    /// Only one task can run at a time because a new session cannot start until idle.
    func runSession(url: URL) async {
        var connection: SRTConnection?
        var stream: SRTStream?
        var failure: Error?

        do {
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            try Task.checkCancellation()
            guard granted else { throw StreamError.cameraPermissionDenied }
            updateThermalState()
            phase = .preparing("Configuring encoder…")
            try await attachInitialCamera(to: mixer, lensName: activeLensName)
            try await mixer.setFrameRate(effectiveFrameRate(for: profile))
            await mixer.setVideoOrientation(.landscapeRight)
            if let camera = cameraDevice(for: activeLensName)
                ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) {
                configureCamera(camera)
            }
            await mixer.startRunning()
            try Task.checkCancellation()
            await startZoomControl()

            phase = .connecting(url.host ?? "OBS")
            do {
                let initial = try await connectFresh(url: url)
                connection = initial.connection
                stream = initial.stream
                currentStream = initial.stream
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                throw StreamError.connectionFailed
            }

            phase = .live
            streamSummary = summary()
            networkStats = ""
            updateQualityNote()

            while !Task.isCancelled {
                guard let activeConnection = connection, let activeStream = stream else {
                    throw StreamError.connectionFailed
                }
                try await monitorConnection(connection: activeConnection, stream: activeStream)
                try Task.checkCancellation()

                phase = .reconnecting(1)
                networkStats = ""
                await closeCurrent(stream: activeStream, connection: activeConnection)
                currentStream = nil
                stream = nil
                connection = nil

                if pauseRequested {
                    try await waitWhilePaused()
                }
                if restartRequested {
                    restartRequested = false
                    resetNetworkAdjustments()
                }

                var attempt = 1
                while !Task.isCancelled {
                    if pauseRequested {
                        try await waitWhilePaused()
                    }
                    if restartRequested {
                        restartRequested = false
                        resetNetworkAdjustments()
                        attempt = 1
                    }
                    phase = .reconnecting(attempt)
                    if attempt > 1 {
                        try await waitBeforeReconnect(seconds: reconnectDelaySeconds(afterAttempt: attempt - 1))
                    }
                    if pauseRequested {
                        try await waitWhilePaused()
                        attempt = 1
                        continue
                    }
                    if restartRequested {
                        restartRequested = false
                        resetNetworkAdjustments()
                        attempt = 1
                        continue
                    }

                    do {
                        let reconnected = try await connectFresh(url: url)
                        connection = reconnected.connection
                        stream = reconnected.stream
                        currentStream = reconnected.stream
                        errorMessage = nil
                        networkStats = ""
                        updateThermalState()
                        updateQualityNote()
                        streamSummary = summary()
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
        currentStream = nil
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
        qualityNote = ""
        pauseRequested = false
        restartRequested = false
        focusModeName = "auto"
        focusLockedPosition = nil
        thermalText = "Phone heat: normal"
        resetNetworkAdjustments()
        errorMessage = failure?.localizedDescription
        sessionTask = nil
        phase = .idle
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func waitWhilePaused() async throws {
        phase = .paused
        networkStats = ""
        updateThermalState()
        while pauseRequested && !Task.isCancelled {
            try await Task.sleep(for: .milliseconds(200))
            updateThermalState()
        }
        try Task.checkCancellation()
        phase = .reconnecting(1)
    }

    func waitBeforeReconnect(seconds: Double) async throws {
        let chunks = max(1, Int(seconds * 4))
        for _ in 0..<chunks {
            try await Task.sleep(for: .milliseconds(250))
            if pauseRequested || restartRequested || Task.isCancelled {
                return
            }
        }
    }
}

/// Creates and attaches the camera outside the main actor so Swift 6 accepts
/// sending the device to the mixer actor.
private func attachInitialCamera(to mixer: MediaMixer, lensName: String) async throws {
    let lensType: AVCaptureDevice.DeviceType = lensName == "ultraWide"
        ? .builtInUltraWideCamera
        : .builtInWideAngleCamera
    var found = AVCaptureDevice.default(lensType, for: .video, position: .back)
    if found == nil {
        found = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
    }
    guard let camera = found else {
        throw StreamController.StreamError.cameraUnavailable
    }
    try await mixer.attachVideo(camera)
}
