import AVFoundation
import Foundation
import UIKit

extension StreamController {
    func effectiveBitRate(for activeProfile: StreamProfile) -> Int {
        var result = activeProfile.bitRate
        if let adaptiveBitRate {
            result = min(result, adaptiveBitRate)
        }
        switch thermalState {
        case .serious:
            result = Int(Double(result) * 0.6)
        case .critical:
            result = Int(Double(result) * 0.4)
        default:
            break
        }
        return max(result, 200_000)
    }

    func effectiveFrameRate(for activeProfile: StreamProfile) -> Double {
        switch thermalState {
        case .serious:
            return min(activeProfile.frameRate, 20)
        case .critical:
            return min(activeProfile.frameRate, 15)
        default:
            return activeProfile.frameRate
        }
    }

    func applyLiveVideoSettings() async {
        updateQualityNote()
        guard let stream = currentStream else { return }

        let activeProfile = profile
        let fps = effectiveFrameRate(for: activeProfile)
        let bitRate = effectiveBitRate(for: activeProfile)
        do {
            var video = await stream.videoSettings
            video.bitRate = bitRate
            video.expectedFrameRate = fps
            video.frameInterval = fps >= activeProfile.frameRate ? 0.0 : (1.0 / fps) - 0.001
            try await stream.setVideoSettings(video)
            try? await mixer.setFrameRate(fps)
        } catch {
            // Keep the last settings that worked.
        }
    }

    func resetNetworkAdjustments() {
        adaptiveBitRate = nil
        goodBandwidthWindows = 0
        lowBandwidthWindows = 0
    }

    func updateThermalState() {
        let newState = ProcessInfo.processInfo.thermalState
        thermalState = newState
        switch newState {
        case .nominal:
            thermalText = "Phone heat: normal"
        case .fair:
            thermalText = "Phone heat: warm"
        case .serious:
            thermalText = "Phone heat: high, heat guard on"
        case .critical:
            thermalText = "Phone heat: very hot, heat guard on"
        @unknown default:
            thermalText = "Phone heat: unknown"
        }
    }

    func updateQualityNote() {
        var parts: [String] = []
        switch thermalState {
        case .serious:
            parts.append("Heat guard: 20 fps")
        case .critical:
            parts.append("Heat guard: 15 fps")
        default:
            break
        }
        if let adaptiveBitRate, adaptiveBitRate < profile.bitRate {
            parts.append("Low bandwidth: \(adaptiveBitRate / 1000) kbps")
        }
        qualityNote = parts.joined(separator: " · ")
    }

    func thermalName() -> String {
        switch thermalState {
        case .nominal:
            return "nominal"
        case .fair:
            return "fair"
        case .serious:
            return "serious"
        case .critical:
            return "critical"
        @unknown default:
            return "unknown"
        }
    }

    func cameraDevice(for lensName: String) -> AVCaptureDevice? {
        let type: AVCaptureDevice.DeviceType = lensName == "ultraWide"
            ? .builtInUltraWideCamera
            : .builtInWideAngleCamera
        return AVCaptureDevice.default(type, for: .video, position: .back)
    }

    func configureCamera(_ camera: AVCaptureDevice) {
        activeCamera = CameraReference(camera)
        activeLensName = camera.deviceType == .builtInUltraWideCamera ? "ultraWide" : "wide"
        maxZoomFactor = max(1.0, min(Double(camera.maxAvailableVideoZoomFactor), 5.0))
        zoomFactor = 1.0
        focusModeName = "auto"
        focusLockedPosition = nil
        do {
            try camera.lockForConfiguration()
            camera.videoZoomFactor = 1.0
            if camera.isFocusModeSupported(.continuousAutoFocus) {
                camera.focusMode = .continuousAutoFocus
            } else if camera.isFocusModeSupported(.autoFocus) {
                camera.focusMode = .autoFocus
            }
            camera.unlockForConfiguration()
        } catch {
            // The stream still works at the camera's current zoom and focus.
        }
    }

    func applyZoom(_ requested: Double) -> DockState {
        guard let camera = activeCamera?.device, requested.isFinite else {
            return dockState()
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
        return dockState()
    }

    func applyFocus(mode: String, position: Double?) -> DockState {
        guard let camera = activeCamera?.device else { return dockState() }

        do {
            try camera.lockForConfiguration()
            if mode == "locked",
               let position,
               position.isFinite,
               camera.isFocusModeSupported(.locked)
            {
                let clamped = Float(min(max(position, 0), 1))
                camera.setFocusModeLocked(lensPosition: clamped, completionHandler: nil)
                focusModeName = "locked"
                focusLockedPosition = Double(clamped)
            } else if camera.isFocusModeSupported(.continuousAutoFocus) {
                camera.focusMode = .continuousAutoFocus
                focusModeName = "auto"
                focusLockedPosition = nil
            } else if camera.isFocusModeSupported(.autoFocus) {
                camera.focusMode = .autoFocus
                focusModeName = "auto"
                focusLockedPosition = nil
            }
            camera.unlockForConfiguration()
        } catch {
            // Keep the last focus setting that worked.
        }
        return dockState()
    }

    func selectLens(_ name: String) async -> DockState {
        guard name != activeLensName, availableLensNames.contains(name) else { return dockState() }
        let lensType: AVCaptureDevice.DeviceType = name == "ultraWide"
            ? .builtInUltraWideCamera
            : .builtInWideAngleCamera
        guard let probe = AVCaptureDevice.default(lensType, for: .video, position: .back) else {
            return dockState()
        }
        if let current = activeCamera?.device, current === probe {
            return dockState()
        }

        do {
            guard let attachDevice = AVCaptureDevice.default(lensType, for: .video, position: .back) else {
                return dockState()
            }
            try await mixer.attachVideo(attachDevice)
            if let configured = cameraDevice(for: name) {
                configureCamera(configured)
            }
            try? await mixer.setFrameRate(effectiveFrameRate(for: profile))
        } catch {
            // Keep the current lens if the new one cannot start.
        }
        return dockState()
    }

    func batteryStatus() -> (level: Int?, state: String?) {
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
}

/// Keeps the camera available to the control API while HaishinKit uses it.
/// AVCaptureDevice supports configuration from any thread.
final class CameraReference: @unchecked Sendable {
    let device: AVCaptureDevice

    init(_ device: AVCaptureDevice) {
        self.device = device
    }
}
