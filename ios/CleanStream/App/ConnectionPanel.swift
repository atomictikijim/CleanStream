import SwiftUI

struct ConnectionPanel: View {
    @ObservedObject var controller: StreamController
    @ObservedObject var discovery: OBSDiscovery
    @Binding var readiness: ReadinessReport?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            addressSection
            passphraseSection
            profileSection
            readinessSection
        }
    }

    private var addressSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("OBS LISTENER ADDRESS")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(readableSecondary)
                Spacer()
                Button(discovery.isSearching ? "Searching…" : "Find OBS computer") {
                    discovery.start()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(!controller.canEdit || discovery.isSearching)
            }

            TextField(SRTEndpoint.exampleURLString, text: $controller.endpoint)
                .textFieldStyle(.roundedBorder)
                .foregroundStyle(.white)
                .tint(.white)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .disabled(!controller.canEdit)

            if !discovery.computers.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(discovery.computers) { computer in
                        Button {
                            controller.endpoint = computer.endpointURL
                            discovery.stopAndClearMessage()
                        } label: {
                            Text("Use \(computer.name) (\(computer.ip))")
                                .font(.footnote)
                                .lineLimit(1)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            } else if !discovery.message.isEmpty {
                Text(discovery.message)
                    .font(.caption)
                    .foregroundStyle(readableSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("Type the computer's address, or run the CleanStream finder on the OBS computer and tap Find OBS computer.")
                .font(.caption)
                .foregroundStyle(readableSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var passphraseSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SRT PASSPHRASE (OPTIONAL)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(readableSecondary)
            SecureField("Empty means no encryption", text: $controller.passphrase)
                .textFieldStyle(.roundedBorder)
                .foregroundStyle(.white)
                .tint(.white)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .disabled(!controller.canEdit)
            Text("Use 10 to 79 letters, numbers, hyphens, or underscores. Add the same passphrase to the OBS URL to turn on SRT encryption.")
                .font(.caption)
                .foregroundStyle(readableSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var profileSection: some View {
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
    }

    private var readinessSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("MATCH-DAY CHECK")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(readableSecondary)
                Spacer()
                Button("Check readiness") {
                    readiness = ReadinessCheck.make(
                        endpoint: controller.endpoint,
                        passphrase: controller.passphrase,
                        obsFound: !discovery.computers.isEmpty
                    )
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            if let readiness {
                Text(readiness.isReady ? "Ready for the match." : "Fix the items marked ✗ before the match.")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(readiness.isReady ? .green : .orange)

                ForEach(readiness.items) { item in
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: readinessSymbol(item.status))
                            .font(.caption)
                            .foregroundStyle(readinessColor(item.status))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                            Text(item.detail)
                                .font(.caption)
                                .foregroundStyle(readableSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            } else {
                Text("Check camera, network, address, charger, and phone heat before the match.")
                    .font(.caption)
                    .foregroundStyle(readableSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .background(Color(white: 0.11), in: RoundedRectangle(cornerRadius: 10))
    }

    private func readinessSymbol(_ status: ReadinessStatus) -> String {
        switch status {
        case .pass:
            return "checkmark.circle.fill"
        case .warn:
            return "exclamationmark.triangle.fill"
        case .fail:
            return "xmark.circle.fill"
        }
    }

    private func readinessColor(_ status: ReadinessStatus) -> Color {
        switch status {
        case .pass:
            return .green
        case .warn:
            return .yellow
        case .fail:
            return .orange
        }
    }
}
