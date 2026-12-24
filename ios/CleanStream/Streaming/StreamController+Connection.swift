import CoreGraphics
import Foundation
import HaishinKit
import SRTHaishinKit

extension StreamController {
    /// Connects a new SRT connection and stream, then attaches the stream to the
    /// running mixer. The mixer and camera stay active during reconnect attempts.
    func connectFresh(url: URL) async throws -> (connection: SRTConnection, stream: SRTStream) {
        let activeProfile = profile
        let connection = SRTConnection()
        let stream = SRTStream(connection: connection)

        do {
            var video = await stream.videoSettings
            video.videoSize = CGSize(width: activeProfile.width, height: activeProfile.height)
            video.bitRate = effectiveBitRate(for: activeProfile)
            let fps = effectiveFrameRate(for: activeProfile)
            video.expectedFrameRate = fps
            video.frameInterval = fps >= activeProfile.frameRate ? 0.0 : (1.0 / fps) - 0.001
            video.profileLevel = activeProfile.profileLevel
            video.allowFrameReordering = false
            video.maxKeyFrameIntervalDuration = activeProfile.keyFrameIntervalSeconds
            video.isLowLatencyRateControlEnabled = true
            try await stream.setVideoSettings(video)

            // Video only: no microphone is attached and no audio is expected.
            await stream.setExpectedMedias([.video])

            try await connection.connect(url)
            try Task.checkCancellation()
            guard await connection.connected else { throw StreamError.connectionFailed }

            try? await mixer.setFrameRate(fps)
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

    /// Watches the active connection until it drops, pauses, restarts, or the task is cancelled.
    func monitorConnection(connection: SRTConnection, stream: SRTStream) async throws {
        while !Task.isCancelled {
            try await Task.sleep(for: connectionCheckInterval)

            if pauseRequested || restartRequested {
                return
            }

            let isConnected = await connection.connected
            let readyState = await stream.readyState
            guard isConnected, readyState == .publishing else { return }

            let previousThermal = thermalState
            updateThermalState()
            if thermalState != previousThermal {
                await applyLiveVideoSettings()
            }

            monitorTick += 1
            if let performance = await connection.performanceData {
                networkStats = String(
                    format: "TX %.2f Mbps · RTT %.0f ms",
                    performance.mbpsSendRate,
                    performance.msRTT
                )
                if monitorTick % 2 == 0 {
                    await adaptToNetwork(performance)
                }
            }
        }
        throw CancellationError()
    }

    func adaptToNetwork(_ performance: SRTPerformanceData) async {
        let profileBitRate = Double(profile.bitRate)
        let currentCap = Double(adaptiveBitRate ?? profile.bitRate)
        let currentMbps = currentCap / 1_000_000
        let bandwidth = performance.mbpsBandwidth
        let drops = Int(performance.pktSndDrop) + Int(performance.pktSndLoss)
        let congested = drops > 0 || (bandwidth > 0 && bandwidth < currentMbps * 1.05)

        if congested {
            goodBandwidthWindows = 0
            lowBandwidthWindows += 1
            guard lowBandwidthWindows >= 2 else { return }
            lowBandwidthWindows = 0
            var reduced = currentCap * 0.8
            if bandwidth > 0 {
                reduced = min(reduced, bandwidth * 0.8 * 1_000_000)
            }
            reduced = max(reduced, profileBitRate * 0.3)
            if reduced < currentCap * 0.92 {
                adaptiveBitRate = reduced >= profileBitRate * 0.98 ? nil : Int(reduced)
                await applyLiveVideoSettings()
            }
            return
        }

        lowBandwidthWindows = 0
        if adaptiveBitRate != nil, bandwidth > currentMbps * 1.5 {
            goodBandwidthWindows += 1
            if goodBandwidthWindows >= 6 {
                goodBandwidthWindows = 0
                let raised = currentCap * 1.15
                adaptiveBitRate = raised >= profileBitRate * 0.98 ? nil : Int(raised)
                await applyLiveVideoSettings()
            }
        } else if adaptiveBitRate == nil {
            goodBandwidthWindows = 0
        }
    }

    func closeCurrent(stream: SRTStream?, connection: SRTConnection?) async {
        if let stream {
            await mixer.removeOutput(stream)
            await stream.close()
        }
        await connection?.close()
    }

    func reconnectDelaySeconds(afterAttempt attempt: Int) -> Double {
        switch attempt {
        case 1:
            return 1
        case 2:
            return 2
        case 3:
            return 3
        default:
            return 5
        }
    }
}
