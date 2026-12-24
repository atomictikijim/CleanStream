import AVFoundation
import Foundation
import UIKit

enum ReadinessStatus: String, Sendable {
    case pass
    case warn
    case fail
}

struct ReadinessItem: Identifiable, Sendable {
    let id: String
    let title: String
    let detail: String
    let status: ReadinessStatus
}

struct ReadinessReport: Sendable {
    let items: [ReadinessItem]

    var isReady: Bool {
        !items.contains { $0.status == .fail }
    }
}

/// Runs the match-day readiness checks before the user starts the stream.
@MainActor
enum ReadinessCheck {
    static func make(endpoint: String, passphrase: String, obsFound: Bool) -> ReadinessReport {
        var items: [ReadinessItem] = []

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            items.append(ReadinessItem(id: "camera", title: "Camera access", detail: "Camera access is allowed.", status: .pass))
        case .notDetermined:
            items.append(ReadinessItem(id: "camera", title: "Camera access", detail: "CleanStream asks for camera access when you start the stream.", status: .warn))
        case .denied, .restricted:
            items.append(ReadinessItem(id: "camera", title: "Camera access", detail: "Turn on camera access in Settings > Privacy & Security > Camera.", status: .fail))
        @unknown default:
            items.append(ReadinessItem(id: "camera", title: "Camera access", detail: "Camera access is not known yet.", status: .warn))
        }

        if let ip = LocalIPv4Address.preferred() {
            items.append(ReadinessItem(id: "network", title: "Local network", detail: "Phone address: \(ip).", status: .pass))
        } else {
            items.append(ReadinessItem(id: "network", title: "Local network", detail: "Connect the phone to Wi-Fi or an Ethernet adapter.", status: .fail))
        }

        if let problem = SRTEndpoint.passphraseProblem(passphrase) {
            items.append(ReadinessItem(id: "address", title: "OBS address", detail: problem, status: .fail))
        } else if SRTEndpoint.callerURL(from: endpoint, passphrase: passphrase) != nil {
            items.append(ReadinessItem(id: "address", title: "OBS address", detail: "The OBS listener address is valid.", status: .pass))
        } else {
            items.append(ReadinessItem(id: "address", title: "OBS address", detail: "Enter the computer's address, or start the finder on the computer and tap Find OBS computer.", status: .fail))
        }

        if obsFound {
            items.append(ReadinessItem(id: "finder", title: "OBS computer found", detail: "The CleanStream finder found a computer on this network.", status: .pass))
        } else {
            items.append(ReadinessItem(id: "finder", title: "OBS computer found", detail: "No finder was found. Type the address, or start the CleanStream finder on the computer.", status: .warn))
        }

        let device = UIDevice.current
        if !device.isBatteryMonitoringEnabled {
            device.isBatteryMonitoringEnabled = true
        }
        switch device.batteryState {
        case .charging:
            items.append(ReadinessItem(id: "charger", title: "Charger", detail: "The phone is charging.", status: .pass))
        case .full:
            items.append(ReadinessItem(id: "charger", title: "Charger", detail: "The battery is full and the charger is connected.", status: .pass))
        case .unplugged:
            items.append(ReadinessItem(id: "charger", title: "Charger", detail: "Connect the charger for the match.", status: .fail))
        default:
            items.append(ReadinessItem(id: "charger", title: "Charger", detail: "Plug in the charger and check again.", status: .warn))
        }

        switch ProcessInfo.processInfo.thermalState {
        case .nominal, .fair:
            items.append(ReadinessItem(id: "heat", title: "Phone heat", detail: "The phone is cool enough to stream.", status: .pass))
        case .serious:
            items.append(ReadinessItem(id: "heat", title: "Phone heat", detail: "The phone is hot. Cool it before the match. The heat guard limits the stream to 20 fps.", status: .fail))
        case .critical:
            items.append(ReadinessItem(id: "heat", title: "Phone heat", detail: "The phone is very hot. Cool it before the match. The heat guard limits the stream to 15 fps.", status: .fail))
        @unknown default:
            items.append(ReadinessItem(id: "heat", title: "Phone heat", detail: "Phone heat is not known yet.", status: .warn))
        }

        return ReadinessReport(items: items)
    }
}
