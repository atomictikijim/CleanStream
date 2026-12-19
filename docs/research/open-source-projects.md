# Open-source landscape

Research date: **2026-12-19**. Repository activity and star counts are snapshots from the GitHub API on that date.

> **Update for pool matches:** Bluetooth is no longer the default transport. For a 1080p pool-match feed, use USB or local Wi-Fi. See [Transport options for pool matches](../transport-options.md). This note records the original Bluetooth research.

## Question

Are there open-source projects that send an iPhone camera feed to OBS Studio in a way similar to CleanStream, especially over Bluetooth?

## Bottom line

**No maintained open-source project was found that sends an iPhone camera feed to OBS Studio over Bluetooth.** Projects that put an iPhone camera directly into OBS use **USB** or **Wi-Fi/LAN**.

There is one important Bluetooth precedent: **[MeshLive](https://github.com/MeshLive)** is an open-source system that carries voice and small video over Bluetooth between its own apps. It is not an OBS source, and its iPhone release does not originate live video yet. It shows that Bluetooth video is possible with a custom low-bitrate protocol, not that a standard OBS-ready path exists.

The original CleanStream scaffold used Bluetooth PAN as an IP link for low-bitrate SRT. For pool matches, that plan was dropped. Use USB or a local Wi-Fi network instead; see [Transport options for pool matches](../transport-options.md).

## Closest OBS projects

| Project | License | Platform | How it gets video to OBS | Bluetooth? |
|---|---|---|---|---|
| [Moblin](https://github.com/eerimoq/moblin) + [Mobcam](https://github.com/eerimoq/mobcam) | Moblin: MIT; Mobcam: GPL-2.0 | iOS/iPadOS sender; Mobcam OBS plugin for macOS, Windows, Linux | Moblin streams with RTMP, SRT, SRTLA, RIST, or WHIP. Mobcam turns Moblin into a low-latency webcam over **USB** for OBS or a virtual camera. | No video transport over Bluetooth. |
| [LensLink](https://github.com/MyNamesEMurray/LensLink) | GPL-2.0-or-later | iOS/iPadOS app; OBS plugin for Windows, macOS, Linux | Direct OBS camera source over **Wi-Fi or USB**. H.264/HEVC, up to 4K60, clean feed, low-latency USB path. | No. |
| [Airlive for OBS](https://github.com/airlive-project/airlive-for-obs) | GPL-2.0 | OBS plugin for macOS 14+ | OBS source plugin receives H.264 over **TCP on the LAN** from the Airlive Camera iPhone app. Uses Bonjour discovery and the open [Airlive Protocol](https://github.com/airlive-project/airlive-protocol) (Apache-2.0). The iPhone app is proprietary. | No. |
| [Airlive Bridge](https://github.com/airlive-project/airlive-bridge) | GPL-3.0 | macOS 13+ | Receives iPhone feeds over local-network TCP or AirPlay. Outputs to OBS, NDI, SRT, RTSP, or HDMI. | No. |
| [obs-ios-camera-source](https://github.com/wtsnz/obs-ios-camera-source) | GPL-2.0 | OBS plugin plus companion iOS app | Sends iPhone camera video to OBS over **USB**. Older approach; repository still receives updates. | No. |
| [AVOLO-CAM](https://github.com/JulienCr/avolo-cam) | GPL-2.0 | iOS app, desktop controller, and OBS plugin | Multi-iPhone system using NDI\|HX, UDP/RTP Flash mode, or SRT over **Wi-Fi/LAN**. Early-stage project. | No. |
| [DistroAV](https://github.com/DistroAV/DistroAV) | GPL-2.0 | OBS plugin for Windows, macOS, Linux | NDI source and output integration for OBS. Useful only if a sender can produce NDI. | No. |

### What each one teaches

- **Moblin + Mobcam** is the closest match for "iPhone as a clean OBS camera." It shows that a dedicated iOS sender plus an OBS-side receiver can work well. Mobcam uses USB, not Bluetooth. Moblin's protocol list is a useful reference for SRT and adaptive streaming features.
- **LensLink** is the closest match for a polished direct-to-OBS camera source. It confirms that users want a clean feed, low latency, and no separate virtual-camera driver. Its transport is Wi-Fi or USB. Its code is GPL-2.0-or-later, so it should not be copied into a differently licensed app without a license decision.
- **Airlive** is the closest match for a native OBS source plugin. Its protocol is open (Apache-2.0) and its plugin is GPL-2.0. It shows a clean design for an iPhone client connecting to an OBS plugin, but uses TCP on a LAN rather than Bluetooth. The iPhone app itself is not open source.
- **obs-ios-camera-source** shows an older USB-based approach. It is useful for comparison, not as the primary foundation.
- **AVOLO-CAM** shows the value of a native OBS plugin and multiple iPhone sources, but runs on Wi-Fi/LAN and is early-stage.
- **DistroAV** is a building block for NDI, not a phone sender. NDI needs much more bandwidth than Bluetooth can provide.

## Bluetooth video projects

### MeshLive

[MeshLive](https://github.com/MeshLive) is an open-source, end-to-end encrypted calls and livestream system that runs over Bluetooth without the internet. It is the closest open-source precedent for carrying video over Bluetooth from Apple devices.

- **Repositories:** [meshlive-apple](https://github.com/MeshLive/meshlive-apple), [meshlive-android](https://github.com/MeshLive/meshlive-android), [meshlive-windows](https://github.com/MeshLive/meshlive-windows). GPL-3.0-or-later.
- **Apple platforms:** the iPhone and experimental Mac apps use Core Bluetooth. The iPhone app can make calls and watch or listen to livestreams. Going live from the iPhone is gated off and listed for a later update.
- **Android transports:** BLE GATT works with most phones and needs no pairing, with a picker maximum of about 1,100 kbps. BLE L2CAP CoC is experimental at about 1,200 kbps. Bluetooth Classic RFCOMM is Android-only at about 1,500 kbps and needs pairing.
- **Media:** small VP9/AV1 video with Opus audio; calls can use hardware H.264/HEVC on Apple devices. The project explicitly designs for Bluetooth's slow link with pacing, adaptive bitrate, keyframe control, and bounded media age.
- **Why it is not a direct fit:** it is a peer-to-peer/mesh communications app, not an OBS source. It has no clean feed into OBS Media Source or a virtual camera. Its desktop receiver is a legacy development tool, not an OBS integration.
- **What to borrow:** the design lessons for a custom Bluetooth link: BLE discovery, GATT or L2CAP byte streams, frame pacing, small keyframes, and adaptive bitrate. The code is GPL-3.0, so do not copy it unless the project adopts a compatible license.

### omarchy-iphone-camera

[omarchy-iphone-camera](https://github.com/randyellis-wealthberry/omarchy-iphone-camera) (MIT) turns an iPhone into a Linux webcam over Wi-Fi or USB. It uses Bluetooth only to show that the iPhone is nearby. Its README includes a "Why not Bluetooth?" section that matches this research:

- iPhone supports HFP/HSP, A2DP, AVRCP, PBAP, MAP, PAN, and HID, but has no general camera/video profile.
- Bluetooth Classic EDR is about 2.1 Mbit/s theoretical and about 1.5 Mbit/s real. 720p30 H.264 needs about 2–2.5 Mbit/s.
- Continuity Camera uses Bluetooth for proximity and handshake; media goes over Wi-Fi or USB.

It is a small, recent project, so treat the README as a secondary source. Its conclusions agree with Apple's documented platform limits and with MeshLive's engineering notes.

## Bluetooth findings

- No project in the OBS table uses Bluetooth for video transport.
- Bluetooth can carry small video with a custom protocol, as MeshLive shows. The usable budget is roughly the 1 Mbps class, not enough for normal 720p30 H.264.
- A custom BLE path needs a matching desktop receiver before OBS can use it. OBS cannot consume a BLE GATT characteristic directly.
- Bluetooth PAN can carry a standard IP stream into OBS with no receiver app. The cost is manual Personal Hotspot setup and roughly 1 Mbps of practical throughput. That is too limited for a clear 1080p pool feed.
- No end-to-end benchmark of iPhone camera -> Bluetooth PAN -> OBS was found in this search. Bluetooth is no longer planned, so that test is not a priority.

## Reusable open-source building blocks

| Component | License | Use in CleanStream |
|---|---|---|
| [HaishinKit](https://github.com/HaishinKit/HaishinKit.swift) | BSD-3-Clause | Camera capture, media mixing, H.264 encoding, and stream control. |
| [SRTHaishinKit](https://docs.haishinkit.com/swift/latest/documentation/srthaishinkit/) | BSD-3-Clause; bundled libsrt.xcframework is MPL-2.0 | SRT publish over MPEG-TS. |
| [OBS Studio](https://github.com/obsproject/obs-studio) Media Source | GPL-2.0 | Built-in SRT listener for v0. No custom plugin needed. |
| [Airlive Protocol](https://github.com/airlive-project/airlive-protocol) | Apache-2.0 | Reference only if CleanStream later builds a native OBS source plugin. |
| [MeshLive](https://github.com/MeshLive/meshlive-apple) | GPL-3.0-or-later | Design reference for a custom Bluetooth video link. Not for code reuse without a license decision. |

HaishinKit 2.3.x requires Xcode 26 or newer and iOS 15 or newer. The scaffold targets iOS 17. The app must keep HaishinKit's BSD license notice and libsrt's MPL-2.0 notice when it is distributed.

## Gaps and next research

1. **Test ready-made USB sources for pool matches.** Try LensLink and Mobcam for image detail, phone charging, heat, and a full two-hour run.
2. **Test CleanStream over a dedicated 5 GHz access point.** Check 1080p30 at 6 Mbps, startup order, reconnect behavior, and what happens when the Media Source is hidden.
3. **Keep MeshLive as a watch item.** It shows that Bluetooth video can work with a custom low-bitrate link, but it is not planned for CleanStream and it does not feed OBS.
4. **Check whether a native OBS source plugin is needed.** If Media Source is unreliable, evaluate a libobs source plugin or a small desktop relay. Airlive's plugin is a useful design reference.
5. **Check licensing before reusing code.** Moblin is MIT. Mobcam, LensLink, Airlive for OBS, Airlive Bridge, obs-ios-camera-source, AVOLO-CAM, and DistroAV are GPL. MeshLive is GPL-3.0-or-later. CleanStream has no license yet.

## Sources

- [Moblin](https://github.com/eerimoq/moblin) and [Mobcam](https://github.com/eerimoq/mobcam)
- [LensLink](https://github.com/MyNamesEMurray/LensLink)
- [Airlive for OBS](https://github.com/airlive-project/airlive-for-obs), [Airlive Protocol](https://github.com/airlive-project/airlive-protocol), and [Airlive Bridge](https://github.com/airlive-project/airlive-bridge)
- [obs-ios-camera-source](https://github.com/wtsnz/obs-ios-camera-source)
- [AVOLO-CAM](https://github.com/JulienCr/avolo-cam)
- [DistroAV](https://github.com/DistroAV/DistroAV)
- [MeshLive for Apple](https://github.com/MeshLive/meshlive-apple), [MeshLive Android architecture](https://github.com/MeshLive/meshlive-android/blob/main/docs/dev/architecture.md), and [MeshLive Windows](https://github.com/MeshLive/meshlive-windows)
- [omarchy-iphone-camera](https://github.com/randyellis-wealthberry/omarchy-iphone-camera)
- [HaishinKit](https://github.com/HaishinKit/HaishinKit.swift) and [SRTHaishinKit documentation](https://docs.haishinkit.com/swift/latest/documentation/srthaishinkit/)
- [OBS: Play SRT in OBS Studio](https://obsproject.com/kb/srt-protocol-streaming-guide) and [OBS wiki: Streaming with SRT or RIST](https://github.com/obsproject/obs-studio/wiki/streaming-with-srt-or-rist-protocols)
- [Apple: Share your internet connection from your iPhone](https://support.apple.com/guide/iphone/iph45447ca6/26/ios/26)
- [Microsoft: Connect to a Bluetooth network in Windows](https://support.microsoft.com/en-US/Windows/Hardware/bluetooth/connect-to-a-bluetooth-network-in-windows)
- [FFmpeg protocols: SRT](https://www.ffmpeg.org/ffmpeg-protocols.html#srt)
- [Speedify: iPhone Bluetooth tethering](https://speedify.com/blog/how-to/bluetooth-tethering-iphone-mac) for the roughly 1 Mbps practical limit
