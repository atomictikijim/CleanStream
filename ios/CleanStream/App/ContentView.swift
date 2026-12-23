import SwiftUI
import UIKit

private let readableSecondary = Color(white: 0.82)

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var controller = StreamController()
    @State private var isScreenDimmed = false
    @State private var savedBrightness: CGFloat?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            HStack(alignment: .center, spacing: 36) {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CleanStream")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Clean camera feed for pool match livestreams")
                            .font(.headline)
                            .foregroundStyle(readableSecondary)
                        Text(appVersion)
                            .font(.caption)
                            .foregroundStyle(readableSecondary)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("OBS LISTENER ADDRESS")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(readableSecondary)
                        TextField(SRTEndpoint.exampleURLString, text: $controller.endpoint)
                            .textFieldStyle(.roundedBorder)
                            .foregroundStyle(.white)
                            .tint(.white)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .disabled(!controller.canEdit)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("PROFILE")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(readableSecondary)
                        Picker("Profile", selection: $controller.profile) {
                            ForEach(StreamProfile.allCases) { profile in
                                Text(profile.title).tag(profile)
                            }
                        }
                        .pickerStyle(.segmented)
                        .disabled(!controller.canEdit)

                        Text(controller.profile.detail)
                            .font(.footnote)
                            .foregroundStyle(readableSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if !controller.zoomControlURL.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("OBS ZOOM DOCK ADDRESS")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(readableSecondary)
                            HStack(spacing: 8) {
                                Text(controller.zoomControlURL)
                                    .font(.footnote.monospaced())
                                    .foregroundStyle(readableSecondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                    .textSelection(.enabled)
                                Button("Copy") {
                                    UIPasteboard.general.string = controller.zoomControlURL
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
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
                        .tint(controller.canEdit ? .accentColor : .red)
                        .disabled(controller.phase == .stopping)

                        if controller.phase == .live {
                            Button(action: dimScreen) {
                                Text("Dim screen")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)
                        }
                    }

                    Text("OBS receives video only: no microphone audio, watermarks, or on-screen controls. CleanStream reconnects automatically after a network drop or OBS restart. Dim screen blanks the display but does not lock the phone; the stream stops when the app goes to the background or the phone locks.")
                        .font(.footnote)
                        .foregroundStyle(readableSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: 320, alignment: .leading)
            }
            .padding(32)

            if isScreenDimmed {
                Color.black
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { wakeScreen() }
                    .accessibilityLabel("Screen dimmed. Tap to wake.")
                    .accessibilityAddTraits(.isButton)
            }
        }
        .persistentSystemOverlays(isScreenDimmed ? .hidden : .automatic)
        .preferredColorScheme(.dark)
        .onChange(of: scenePhase) { _, newPhase in
            // Permission alerts make the scene inactive, not background.
            guard newPhase == .background else { return }
            wakeScreen()
            Task { await controller.stop() }
        }
        .onChange(of: controller.phase) { _, phase in
            if phase == .idle {
                wakeScreen()
            }
        }
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "Version \(version) (\(build))"
    }

    private var activeScreen: UIScreen? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.screen
    }

    private func dimScreen() {
        guard let screen = activeScreen else { return }
        if savedBrightness == nil {
            savedBrightness = screen.brightness
        }
        screen.brightness = 0
        isScreenDimmed = true
    }

    private func wakeScreen() {
        if let savedBrightness, let screen = activeScreen {
            screen.brightness = savedBrightness
        }
        savedBrightness = nil
        isScreenDimmed = false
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
