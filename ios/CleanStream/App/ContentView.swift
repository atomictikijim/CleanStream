import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var controller = StreamController()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            HStack(alignment: .center, spacing: 36) {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CleanStream")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                        Text("Clean camera feed for pool match livestreams")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("OBS LISTENER ADDRESS")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        TextField(SRTEndpoint.exampleURLString, text: $controller.endpoint)
                            .textFieldStyle(.roundedBorder)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .disabled(!controller.canEdit)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("PROFILE")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Picker("Profile", selection: $controller.profile) {
                            ForEach(StreamProfile.allCases) { profile in
                                Text(profile.title).tag(profile)
                            }
                        }
                        .pickerStyle(.segmented)
                        .disabled(!controller.canEdit)

                        Text(controller.profile.detail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: 460, alignment: .leading)

                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 10, height: 10)
                        Text(statusText)
                            .font(.headline)
                    }

                    if !controller.streamSummary.isEmpty {
                        Text(controller.streamSummary)
                            .font(.footnote.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    if !controller.networkStats.isEmpty {
                        Text(controller.networkStats)
                            .font(.footnote.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    if let errorMessage = controller.errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Button(action: primaryAction) {
                        Text(primaryLabel)
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .tint(controller.canEdit ? .accentColor : .red)
                    .disabled(controller.phase == .stopping)

                    Text("OBS receives video only: no microphone audio, watermarks, or on-screen controls. CleanStream reconnects automatically after a network drop or OBS restart. The stream stops when the app goes to the background.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: 320, alignment: .leading)
            }
            .padding(32)
        }
        .onChange(of: scenePhase) { _, newPhase in
            // Permission alerts make the scene inactive, not background.
            guard newPhase == .background else { return }
            Task { await controller.stop() }
        }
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
        case .stopping:
            return "Stopping…"
        }
    }

    private var statusColor: Color {
        switch controller.phase {
        case .idle:
            return .gray
        case .preparing, .connecting, .reconnecting:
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
        case .stopping:
            break
        }
    }
}
