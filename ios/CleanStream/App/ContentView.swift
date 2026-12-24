import SwiftUI
import UIKit

let readableSecondary = Color(white: 0.82)

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var controller = StreamController()
    @StateObject private var discovery = OBSDiscovery()
    @State private var isScreenDimmed = false
    @State private var savedBrightness: CGFloat?
    @State private var readiness: ReadinessReport?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            GeometryReader { proxy in
                ScrollView([.horizontal, .vertical]) {
                    HStack(alignment: .top, spacing: 36) {
                        leftColumn
                        StreamPanel(
                            controller: controller,
                            onDimScreen: dimScreen,
                            onCheckReadiness: checkReadiness
                        )
                    }
                    .padding(32)
                    .frame(minWidth: proxy.size.width, minHeight: proxy.size.height, alignment: .topLeading)
                }
                .scrollBounceBehavior(.basedOnSize)
            }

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
            discovery.stop()
            Task { await controller.stop() }
        }
        .onChange(of: controller.phase) { _, phase in
            if phase == .idle {
                wakeScreen()
            }
        }
    }

    private var leftColumn: some View {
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

            ConnectionPanel(controller: controller, discovery: discovery, readiness: $readiness)

            if !controller.zoomControlURL.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("OBS CONTROL DOCK ADDRESS")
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
        .frame(maxWidth: 480, alignment: .leading)
    }

    private func checkReadiness() {
        readiness = ReadinessCheck.make(
            endpoint: controller.endpoint,
            passphrase: controller.passphrase,
            obsFound: !discovery.computers.isEmpty
        )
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
}
