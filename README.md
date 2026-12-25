# CleanStream

> **Status:** CleanStream 0.2.0 build 2 is the latest full release. It installed and ran on a physical iPhone. The user reports that everything works, including the phone battery level in the OBS zoom dock. Automatic reconnect passed on a physical iPhone. Versioned IPA names, an app icon, readable text, dim-screen mode, and OBS zoom controls are in that release. Build run `51449590303` produced `CleanStream-0.2.0-2-unsigned.ipa` (version 0.2.0, build 2), published in the `v0.2.0` full release. To install it, download `CleanStream-0.2.0-2-unsigned-ipa.zip` from the [Releases page](https://github.com/atomictikijim/CleanStream/releases/latest), then follow the install steps below.
>
> CleanStream 0.3.0 build 3 is on `main`. Build run `51709808813` produced the `CleanStream-0.3.0-3-unsigned-ipa` artifact (version 0.3.0, build 3). It is not a release yet. Version 0.3.0 adds automatic computer discovery, a readiness check, a phone heat guard, adaptive bit rate, optional SRT passphrase, focus and lens control, and live controls for profile and pause in the OBS dock. These 0.3.0 additions have not been tested on a physical iPhone yet. To try it, download the artifact from the [build run](https://github.com/atomictikijim/CleanStream/actions/runs/51709808813), or build it yourself as shown below.

CleanStream sends H.264 video as MPEG-TS over SRT on your local network. OBS receives it with its built-in Media Source. You do not need a desktop app or an OBS plugin.

For match day, a USB camera app such as [LensLink](https://github.com/MyNamesEMurray/LensLink) or [Moblin + Mobcam](https://github.com/eerimoq/mobcam) is the most reliable choice. It also charges the phone. CleanStream is the Wi-Fi or wired Ethernet option. See [Transport options](docs/transport-options.md).

## What you need

- iPhone on iOS 17 or newer.
- Windows or Mac computer with [Sideloadly](https://sideloadly.io/) to install the app. On Windows, also install iTunes and iCloud from Apple's website, not from the Microsoft Store.
- Computer with OBS Studio 25 or newer.
- Dedicated 5 GHz Wi-Fi network, or an iPhone Ethernet adapter.
- Charger for the iPhone.

## Install on iPhone

1. Download the newest release from the [Releases page](https://github.com/atomictikijim/CleanStream/releases/latest). For version 0.2.0 build 2, the file is `CleanStream-0.2.0-2-unsigned-ipa.zip`. For version 0.3.0 build 3, open the [build run](https://github.com/atomictikijim/CleanStream/actions/runs/51709808813) and download the `CleanStream-0.3.0-3-unsigned-ipa` artifact. Unzip it to get the matching `CleanStream-<version>-<build>-unsigned.ipa` file. The app screen shows the same version and build under its title. An IPA is an iPhone app installer file.

   If you need a different version or the release file is missing, build it yourself: on GitHub, open the **Actions** tab, select **Build unsigned IPA**, and select **Run workflow**. Wait for the run to finish. The workflow also runs when files in `ios/` change. If GitHub cancels the job before it starts because no macOS runner is free, the workflow retries by itself and tries another macOS runner label. Then open the newest successful run and download the versioned `CleanStream-<version>-<build>-unsigned-ipa` artifact from **Artifacts**. Artifacts expire after 14 days, so run the workflow again if the artifact is gone.
2. On the Windows or Mac computer, install Sideloadly. Connect the iPhone by USB, unlock it, and trust the computer when asked.
3. Drag the `CleanStream-<version>-<build>-unsigned.ipa` file into Sideloadly. Enter your Apple ID and select **Start**. Enter your password or two-factor code when asked.
4. On the iPhone, turn on **Settings > Privacy & Security > Developer Mode**. If the setting is not shown, try to open CleanStream once, then check again. Restart the phone and confirm when asked.
5. Trust the developer in **Settings > General > VPN & Device Management**. Then open CleanStream and allow camera and local network access when asked.

A free Apple ID signs the app for 7 days. Install it again before match day, or set up Sideloadly automatic refresh and keep the computer on and able to reach the phone. A paid Apple Developer account costs 99 USD a year and signs the app for up to 1 year. For the full steps, see [Install and renew CleanStream](docs/install-and-renew.md).

## Run CleanStream with OBS

Set up OBS first. For the full network guide, see [Network and OBS setup](docs/obs-setup.md).

1. Connect the iPhone and the OBS computer to the same 5 GHz Wi-Fi network, or connect both to the same router or switch. Do not use guest Wi-Fi.
2. Find the computer's local IPv4 address, for example `192.168.1.50`. On Windows, run `ipconfig` and read **IPv4 Address**. On macOS, open **System Settings > Network > Details > TCP/IP**.
3. In OBS, add a **Media Source**. Uncheck **Local File**, set **Input Format** to `mpegts`, and set **Input** to this URL with your computer's IP:

   ```text
   srt://<COMPUTER_IP>:9000?mode=listener&latency=300000&timeout=5000000
   ```

   Turn **off** **Restart playback when source becomes active** and **Close file when inactive**. Leave **Loop** off. Select **OK** and keep the source visible.
4. Allow OBS through the firewall for **UDP port 9000** on private networks.
5. Optional: start the finder script on the OBS computer and keep its window open. The script needs only Python 3.

   ```sh
   python3 tools/cleanstream-beacon.py
   ```

   On Windows, use `python tools\cleanstream-beacon.py`. Add `--ip 192.168.1.50` if the computer has more than one network adapter. Allow UDP port 5353 if the firewall asks.
6. Connect the iPhone to its charger. Open CleanStream. Tap **Find OBS computer** and select the computer, or enter the short address below with your computer's IP:

   ```text
   srt://<COMPUTER_IP>:9000
   ```

7. Optional: enter an SRT passphrase of 10 to 79 letters, numbers, hyphens, or underscores. Add `&passphrase=<same text>` to the OBS URL to turn on encryption.
8. Tap **Check readiness**. Fix each item marked with ✗. Warnings are optional, such as no finder running. Select **Match 1080p**, then tap **Start clean stream**.
9. Allow camera and local network access when iOS asks. OBS should show the camera picture within a few seconds. The app shows **Live to OBS**, the video format, send rate, and round-trip time.

Keep CleanStream in the foreground and keep the phone unlocked. The app keeps the screen awake while it streams. If the app goes to the background, for example when you go to the Home screen, open another app, or lock the phone, the stream stops and the app returns to **Ready**. iOS permission alerts do not stop startup.

If the network drops or OBS restarts, CleanStream shows **Reconnecting to OBS…** and retries by itself. It keeps retrying until it connects again or you tap **Stop stream**. The retry uses the same address, so stop the stream and update the field if the computer gets a new IP address. Automatic reconnect only works while CleanStream stays in the foreground. OBS must open its listener again for the retry to succeed.

To make the screen dark, tap **Dim screen** while the app is live. CleanStream sets screen brightness to minimum and shows a black screen. The stream keeps running. Tap anywhere on the screen to wake it and restore brightness. The phone stays unlocked: iOS stops camera video if the phone locks or another app comes to the front, so CleanStream cannot send video with the screen truly off.

To control the phone from inside OBS, wait for the app to show an **OBS control dock address**, such as `http://192.168.1.23:9001/abc123def456/`. In OBS, open **View > Docks > Custom Browser Docks**, enter a name, paste the address, and select **Apply**. The dock shows send rate, round-trip time, phone battery, and phone heat. It controls zoom (up to 5×), auto or locked focus, wide or ultra-wide lens, stream profile, and pause or resume. Changing the profile from the dock reconnects the stream. Pause stops sending video and keeps the dock reachable. Zoom, focus, and lens run on the phone before encoding. See [Control camera zoom from OBS](docs/obs-setup.md#control-camera-zoom-from-obs) for full steps and the OBS-only fallback.

CleanStream lowers the bit rate by itself when the network cannot carry the current rate. It shows **Low bandwidth** and returns to full quality when the network recovers. When the phone gets hot, the **heat guard** lowers the frame rate and bit rate. It uses 20 fps at the **serious** heat level and 15 fps at the **critical** level. The stream keeps running. For match-day help, see [Troubleshooting](docs/troubleshooting.md). For a short walkthrough and the 90-second setup video plan, see [Setup walkthrough](docs/setup-walkthrough.md). No setup video file is recorded yet.

## Profiles

| Profile | Picture | Frame rate | Bit rate | H.264 level | Best for |
|---|---|---|---|---|---|
| **Match 1080p** (default) | 1920×1080 | 30 fps | 6 Mbps | High 4.0 | Dedicated Wi-Fi or wired network |
| **Practice 720p** | 1280×720 | 30 fps | 2.5 Mbps | High 4.0 | Weaker Wi-Fi or a quick test |
| **Low data 360p** | 640×360 | 30 fps | 800 kbps | Baseline 3.1 | A poor network |

The app adds `mode=caller&latency=300&conntimeo=2000` to the short address you type. The app uses milliseconds for these values. The OBS URL above uses microseconds for a 300 ms latency.

## Build from source

The app is a SwiftUI iOS project. [XcodeGen](https://github.com/yonaskolb/XcodeGen) generates the Xcode project, and HaishinKit 2.3.3 handles camera capture, encoding, and SRT output. The [Build unsigned IPA](.github/workflows/ios-unsigned-ipa.yml) workflow builds the app and uploads the unsigned IPA. The `tools/cleanstream-beacon.py` finder script needs only Python 3 and no extra packages.

If GitHub cancels the job before it starts because no macOS runner is free, the [Retry unsigned IPA build](.github/workflows/ios-unsigned-ipa-retry.yml) workflow starts the job again by itself. It makes up to four attempts and uses a different free runner label each time: `macos-15-intel`, `macos-26`, `macos-15`, then `macos-26-intel`. It waits 2 minutes between attempts. The workflow downloads the XcodeGen 2.49.1 release zip directly and checks its SHA-256 hash, so it does not wait for Homebrew. It selects the newest Xcode 26 installed on the runner before it builds. It does not retry a build that ran and failed.

To build and run from Xcode on a Mac:

1. Install Xcode 26 or newer and XcodeGen 2.40 or newer (`brew install xcodegen`).
2. Generate the app icon and the project:

   ```sh
   cd ios
   python3 Scripts/make_icon.py
   xcodegen generate
   open CleanStream.xcodeproj
   ```

3. Select the **CleanStream** target, set your signing team, and change the placeholder bundle identifier `com.example.cleanstream` to one you own.
4. Connect a physical iPhone and run the app. The Simulator has no camera.

## Limits and security

- CleanStream sends video only. It does not capture microphone audio.
- It retries a dropped connection while it stays in the foreground. It does not run in the background. Reconnect uses the same address. If the computer address changes, stop the stream and use **Find OBS computer** or enter the new address.
- Dim screen blanks the display but does not lock the phone. iOS stops camera video when the phone locks or the app leaves the screen.
- It has zoom, focus, and lens control, but no exposure control. An SRT passphrase encrypts the video between the phone and OBS when you set the same passphrase on both sides. The OBS control dock uses TCP port 9001 with a token in the address. That connection is not encrypted.
- Use it on a trusted local network only. Do not expose UDP port 9000, TCP port 9001, or UDP port 5353 to the internet.

## More documentation

- [Install and renew CleanStream](docs/install-and-renew.md)
- [Network and OBS setup for pool matches](docs/obs-setup.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Test checklist for 0.3.0 build 3](docs/test-checklist.md)
- [Release notes draft for 0.3.0 build 3](docs/release-notes-0.3.0.md)
- [Setup walkthrough and video plan](docs/setup-walkthrough.md)
- [Transport options for pool matches](docs/transport-options.md)
- [Open-source research](docs/research/open-source-projects.md)

## License

No project license has been selected yet. Dependencies: HaishinKit (BSD-3-Clause) and libsrt (MPL-2.0). LensLink and Mobcam are GPL-licensed.
