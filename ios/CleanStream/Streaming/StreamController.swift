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
        case paused
        case stopping
    }

    @Published var endpoint = ""
    @Published var passphrase = ""
    @Published var profile: StreamProfile = .match1080p
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var streamSummary = ""
    @Published private(set) var networkStats = ""
    @Published private(set) var qualityNote = ""
    @Published private(set) var thermalText = "Phone heat: normal"
    @Published private(set) var errorMessage: String?
    @Published private(set) var zoomControlURL = ""

    var canEdit: Bool { phase == .idle }

    let mixer = MediaMixer()
    var sessionTask: Task<Void, Never>?
    var activeCamera: CameraReference?
    var currentStream: SRTStream?
    var zoomServer: ZoomControlServer?
    var zoomFactor: Double = 1.0
    var maxZoomFactor: Double = 1.0
    let zoomControlPort: UInt16 = 9001
    let connectionCheckInterval = Duration.milliseconds(500)

    var activeLensName = "wide"
    var focusModeName = "auto"
    var focusLockedPosition: Double?
    var pauseRequested = false
    var restartRequested = false
    var thermalState: ProcessInfo.ThermalState = ProcessInfo.processInfo.thermalState
    var adaptiveBitRate: Int?
    var goodBandwidthWindows = 0
    var lowBandwidthWindows = 0
    var monitorTick = 0

    var availableLensNames: [String] {
        var names = ["wide"]
        if AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) != nil {
            names.append("ultraWide")
        }
        return names
    }

    var zoomToken: String {
        let key = "cleanStreamZoomToken"
        if let saved = UserDefaults.standard.string(forKey: key), saved.count >= 8 {
            return saved
        }
        let token = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(12))
        UserDefaults.standard.set(token, forKey: key)
        return token
    }

    enum StreamError: LocalizedError {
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
        qualityNote = ""
        pauseRequested = false
        restartRequested = false

        if let problem = SRTEndpoint.passphraseProblem(passphrase) {
            errorMessage = problem
            return
        }
        guard let url = SRTEndpoint.callerURL(from: endpoint, passphrase: passphrase) else {
            errorMessage = StreamError.invalidEndpoint.localizedDescription
            return
        }

        UIApplication.shared.isIdleTimerDisabled = true
        phase = .preparing("Checking camera access…")

        sessionTask = Task { [weak self] in
            guard let self else { return }
            await self.runSession(url: url)
        }
    }

    func stop() async {
        guard phase != .idle, phase != .stopping, let task = sessionTask else { return }

        phase = .stopping
        sessionTask = nil
        task.cancel()
        await task.value
    }

    func resume() {
        pauseRequested = false
    }
}
