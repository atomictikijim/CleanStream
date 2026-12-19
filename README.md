# CleanStream

CleanStream sends a clean camera feed from an iPhone to OBS Studio for pool match livestreams.

> **Status: the unsigned IPA workflow builds successfully. Device testing is not done yet.** Bluetooth is not used.

## Recommended setup for pool matches

1. **USB camera source — best for match day.** Use [LensLink](https://github.com/MyNamesEMurray/LensLink) or [Moblin + Mobcam](https://github.com/eerimoq/mobcam). It is more reliable than Wi-Fi, has steady latency, and charges the phone. This needs no CleanStream build.
2. **CleanStream over a dedicated 5 GHz Wi-Fi network.** The iPhone sends 1080p SRT video into OBS Media Source. No desktop app or OBS plugin is needed.
3. **CleanStream over an iPhone Ethernet adapter.** Same app and OBS setup, with a wired network link. It needs extra hardware and a cable run.

Compare the options in [docs/transport-options.md](docs/transport-options.md).

## What CleanStream does

```text
iPhone camera
  -> HaishinKit capture + H.264 encoder (video only)
  -> SRT caller (MPEG-TS over UDP)
  -> Local Wi-Fi or wired network
  -> OBS Studio Media Source, SRT listener
```

- **Clean feed:** OBS receives camera frames only. No microphone audio, watermark, app controls, or phone status bar.
- **Profiles:**
  - **Match 1080p (default):** 1920×1080, 30 fps, 6 Mbps, H.264 High, keyframe every 2 seconds.
  - **Practice 720p:** 1280×720, 30 fps, 2.5 Mbps.
  - **Low data 360p:** 640×360, 30 fps, 800 kbps.
- **SRT settings:** The app turns `srt://<host>:<port>` into `srt://<host>:<port>?mode=caller&latency=300&conntimeo=2000`. HaishinKit passes these values to libsrt in milliseconds, so the app uses a 300 ms latency and a 2-second connect timeout. OBS uses microseconds, so its URL uses `latency=300000`.
- **Screen and background:** The app keeps the screen awake while a stream is active. It stops and returns to Ready when the app goes to the background, for example when you open another app, go to the Home screen, or lock the phone. iOS permission alerts do not stop startup.
- **Security:** This is for a trusted local network. It has no SRT passphrase or encryption. Do not expose UDP port 9000 to the internet.

Bluetooth was dropped because about 1 Mbps is too low for a clear 1080p pool feed. Bluetooth research is in [docs/research/open-source-projects.md](docs/research/open-source-projects.md).

## Repository layout

```text
.
├── .github/
│   └── workflows/
│       └── ios-unsigned-ipa.yml
├── README.md
├── docs/
│   ├── obs-setup.md
│   ├── transport-options.md
│   └── research/
│       └── open-source-projects.md
└── ios/
    ├── project.yml
    └── CleanStream/
        ├── App/
        │   ├── CleanStreamApp.swift
        │   └── ContentView.swift
        ├── Streaming/
        │   ├── SRTEndpoint.swift
        │   ├── StreamController.swift
        │   └── StreamProfile.swift
        └── Support/
            └── Info.plist
```

## Build and install without a Mac

The [Build unsigned IPA](.github/workflows/ios-unsigned-ipa.yml) workflow compiles the app on a GitHub-hosted Mac (`macos-26`) with code signing off. You can start it from Windows or Linux. Sideloadly, the install tool, runs only on Windows and Mac. If you only have Linux, you need a Windows virtual machine with USB access to finish the install.

1. Push the repository to GitHub. Open **Actions > Build unsigned IPA > Run workflow** and wait for the run to finish. The workflow also runs when files in `ios/` change.
2. Download the `CleanStream-unsigned-ipa` artifact and unzip it. This gives `CleanStream-unsigned.ipa`.
3. On a Windows or Mac computer, install [Sideloadly](https://sideloadly.io/). On Windows, also install iTunes and iCloud from Apple's website, not from the Microsoft Store. Connect the iPhone by USB, unlock it, and trust the computer.
4. Drag `CleanStream-unsigned.ipa` into Sideloadly, enter your Apple ID, and select **Start**. Enter your password or two-factor code when asked.
5. On the iPhone, turn on **Settings > Privacy & Security > Developer Mode** if asked. Restart the iPhone and confirm when asked. Then trust the developer in **Settings > General > VPN & Device Management**. Open CleanStream and allow camera and local network access.

A free Apple ID signs the app for 7 days. Reinstall it before match day, or set up Sideloadly automatic refresh and keep the computer able to reach the phone. A paid Apple Developer account signs it for up to 1 year. GitHub Actions is free for public repositories. A private repository uses the account's included monthly build time.

## Run the scaffold on macOS

Requirements: macOS with Xcode 26 or newer, XcodeGen 2.40 or newer, a physical iPhone on iOS 17 or newer, OBS Studio 25 or newer, and a local network.

1. Install XcodeGen if needed: `brew install xcodegen`
2. Generate and open the project:

   ```sh
   cd ios
   xcodegen generate
   open CleanStream.xcodeproj
   ```

3. In Xcode, select the **CleanStream** target, set your signing team, and change the placeholder bundle identifier `com.example.cleanstream` to one you own. HaishinKit is pinned to version 2.3.3.
4. Set up the Wi-Fi network and the OBS SRT listener as described in [docs/obs-setup.md](docs/obs-setup.md).
5. Run on a physical iPhone. The Simulator has no camera. Enter the computer's local IP address, choose a profile, and tap **Start clean stream**. Allow camera and local network access when asked.

## Status

In place: XcodeGen spec, SwiftUI screen, SRT streaming controller, three profiles, OBS runbook, transport comparison, research notes, and the unsigned IPA workflow. The workflow builds the app and uploads an unsigned IPA.

Not done yet: iPhone device test, automatic reconnect, native USB transport, camera controls, audio, automatic discovery, SRT encryption, and automated tests.

## Documentation

- [Network and OBS setup for pool matches](docs/obs-setup.md)
- [Transport options for pool matches](docs/transport-options.md)
- [Open-source research](docs/research/open-source-projects.md)

## License

No project license has been selected yet. Dependencies: HaishinKit (BSD-3-Clause) and libsrt (MPL-2.0). LensLink and Mobcam are GPL-licensed.
