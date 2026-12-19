# Transport options for pool matches

A pool match needs clear 1080p30 video, a steady link for 30–120 minutes, a powered phone, and setup that works while players wait.

| Option | Link | Phone charging | Setup | Main risk | Fit for pool |
|---|---|---|---|---|---|
| **USB with LensLink or Mobcam/Moblin** | USB data | Through the cable | Install app and OBS plugin; plug in | Cable placement; Windows needs Apple's device driver | **Best for match day.** No network; steady latency. |
| **Dedicated 5 GHz Wi-Fi + CleanStream** | Wi-Fi to a local access point | With a separate charger | Access point, IP address, OBS Media Source | Wi-Fi interference or wrong network | **Best wireless path.** Uses this app; no desktop app. |
| **iPhone Ethernet adapter + CleanStream** | Wired Ethernet | Needs a powered adapter or hub | Compatible adapters and a cable run | Adapter/power compatibility; cable routing | Very stable when a cable run is practical. |

## 1. USB camera source — best for match day

A USB cable carries video directly to an OBS source. The phone charges while it streams. LensLink reports about 60 ms from camera to OBS over USB at 1080p or 4K, and recommends USB whenever the cable is not in the way.

- **[LensLink](https://github.com/MyNamesEMurray/LensLink)** — GPL-2.0-or-later. OBS plugin and iPhone app. Needs OBS Studio 32 or newer on Windows, macOS, or Linux, and iOS 15 or newer. Adds a **LensLink Camera** source; choose **USB cable**. On Windows, install iTunes for Apple's device driver.
- **[Moblin](https://github.com/eerimoq/moblin) + [Mobcam](https://github.com/eerimoq/mobcam)** — Moblin is MIT; Mobcam is GPL-2.0. Mobcam adds a webcam source to OBS Studio 28 or newer. Use this if you already use Moblin.

Keep the app open, foregrounded, and unlocked. iOS stops camera video when the app is in the background or the screen locks.

**Recommendation:** if you need to stream a match soon, test LensLink over USB before building more of CleanStream. It may already meet your needs.

## 2. Dedicated 5 GHz Wi-Fi + CleanStream — best wireless path

Use your own 5 GHz access point near the table. Connect the computer to it by Ethernet if possible, and connect the iPhone to its Wi-Fi. Run OBS Media Source as an SRT listener, then point CleanStream at the computer's local IP.

- **Enough bandwidth:** 1080p30 at 6 Mbps is easy on a dedicated 5 GHz link.
- **Keep the phone on a charger.** Wi-Fi leaves the charging port free.
- **Avoid venue and guest Wi-Fi.** Guest networks often block devices from talking to each other.
- **Keep the access point close.** 5 GHz is absorbed by people and walls. Line of sight is best.
- **No receiver app needed.** OBS reads MPEG-TS over SRT directly.

Limits: Wi-Fi interference, IP address changes, and phone heat over long sessions. Reserve a fixed address for the computer and test a two-hour run.

## 3. iPhone Ethernet adapter + CleanStream

Use an Ethernet adapter so the iPhone joins the local network by cable. The app and OBS setup do not change.

- **USB-C iPhone (iPhone 15 and newer):** USB-C to Ethernet adapter. For charging too, use a USB-C hub with Power Delivery pass-through that lists iPhone support.
- **Lightning iPhone:** Apple's Lightning to USB 3 Camera Adapter, a compatible USB-A Ethernet adapter, and external power.

Limits: extra hardware, a cable run to the phone, and adapter/power compatibility. This is the most stable network path when the cable run works.

## Not recommended

- **USB network link (Personal Hotspot):** depends on carrier-enabled hotspot and a dynamic USB-side IP. It adds failure points over a direct USB camera app.
- **Bluetooth PAN:** about 1 Mbps in practice, too low for a clear 1080p pool feed, and it needs manual pairing and hotspot setup. Do not use it for matches. The original Bluetooth research is in [Open-source landscape](research/open-source-projects.md).

## Suggested plan

1. Test LensLink over USB with OBS Studio 32 or newer. Check image detail, charging, and a two-hour run.
2. If the cable cannot reach, run CleanStream over a dedicated 5 GHz access point with the 1080p profile.
3. If Wi-Fi is unreliable and a cable run works, use the iPhone Ethernet adapter path.
4. Add a native USB mode to CleanStream only if the ready-made USB tools do not fit. Mobcam and LensLink are the design references.

## Sources

- [LensLink](https://github.com/MyNamesEMurray/LensLink), [connection guide](https://lenslink.cam/docs/connect), [performance](https://lenslink.cam/docs/performance), [FAQ](https://lenslink.cam/docs/faq)
- [Mobcam OBS plugin](https://github.com/eerimoq/mobcam/tree/main/crates/obs-plugin)
- [Apple: iPhone USB-C accessories](https://support.apple.com/en-us/105099) and [Lightning to USB 3 Camera Adapter](https://support.apple.com/en-us/111811)
- [OBS: Play SRT in OBS Studio](https://obsproject.com/kb/srt-protocol-streaming-guide)
- [OBS: Media Sources](https://obsproject.com/kb/media-sources)
