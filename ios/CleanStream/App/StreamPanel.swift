import SwiftUI

struct StreamPanel: View {
    @ObservedObject var controller: StreamController
    let onDimScreen: () -> Void
    let onCheckReadiness: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 10, height: 10)
                Text(statusText)
                    .font(.headline)
                    .foregroundStyle(.white)
            }

            if !controller.streamSummary.isEmpty {
                Text(controller.streamSummary)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(readableSecondary)
            }

            if !controller.networkStats.isEmpty {
                Text(controller.networkStats)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(readableSecondary)
            }

            if !controller.qualityNote.isEmpty {
                Text(controller.qualityNote)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if controller.phase != .idle {
                Text(controller.thermalText)
                    .font(.footnote)
                    .foregroundStyle(controller.thermalText.contains("guard") ? .orange : readableSecondary)
            }

            if let errorMessage = controller.errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 10) {
                Button(action: primaryAction) {
                    Text(primaryLabel)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(controller.phase == .idle || controller.phase == .paused ? .accentColor : .red)
                .disabled(controller.phase == .stopping)

                if controller.phase == .live {
                    Button(action: onDimScreen) {
                        Text("Dim screen")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                } else if controller.phase == .paused {
                    Button {
                        Task { await controller.stop() }
                    } label: {
                        Text("Stop")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }
            }

            Button("Check readiness", action: onCheckReadiness)
                .buttonStyle(.bordered)
                .controlSize(.small)

            Text("OBS receives video only: no microphone audio, watermarks, or on-screen controls. CleanStream reconnects automatically after a network drop or OBS restart. Low bandwidth lowers the bit rate by itself. The heat guard lowers frame rate when the phone is hot. Dim screen blanks the display but does not lock the phone; the stream stops when the app goes to the background or the phone locks.")
                .font(.footnote)
                .foregroundStyle(readableSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: 340, alignment: .leading)
    }

    private var statusText: String {
        switch controller.phase {
        case .idle:
            return "Ready"
        case .preparing(let text):
            return text
        case .connecting(let host):
            return "Waiting for OBS at \(host)…"
        case .live:
            return "Live to OBS"
        case .reconnecting(let attempt):
            return attempt == 1 ? "Reconnecting to OBS…" : "Reconnecting to OBS… (attempt \(attempt))"
        case .paused:
            return "Paused"
        case .stopping:
            return "Stopping…"
        }
    }

    private var statusColor: Color {
        switch controller.phase {
        case .idle:
            return .gray
        case .preparing, .connecting, .reconnecting, .paused:
            return .yellow
        case .live:
            return .green
        case .stopping:
            return .orange
        }
    }

    private var primaryLabel: String {
        switch controller.phase {
        case .idle:
            return "Start clean stream"
        case .preparing, .connecting:
            return "Cancel"
        case .live, .reconnecting:
            return "Stop stream"
        case .paused:
            return "Resume stream"
        case .stopping:
            return "Stopping…"
        }
    }

    private func primaryAction() {
        switch controller.phase {
        case .idle:
            controller.start()
        case .preparing, .connecting, .live, .reconnecting:
            Task { await controller.stop() }
        case .paused:
            controller.resume()
        case .stopping:
            break
        }
    }
}
