# CleanStream setup walkthrough

This is a short end-to-end walkthrough for match day. It follows the same steps as the [Network and OBS setup](obs-setup.md) runbook.

## Before match day

1. Install CleanStream on the iPhone. A free Apple ID signs the app for 7 days. Install it again before match day, or use a paid Apple Developer account. For the full steps, see [Install and renew](install-and-renew.md).
2. Connect the iPhone and the OBS computer to the same dedicated 5 GHz Wi-Fi network. Do not use guest Wi-Fi.
3. On the OBS computer, open the CleanStream finder window if you want the app to find the computer by itself:

   ```sh
   python3 tools/cleanstream-beacon.py
   ```

   Keep the window open. The script needs only Python 3 and no extra packages.

4. In OBS, add a **Media Source**. Uncheck **Local File**, set **Input Format** to `mpegts`, and set **Input** to:

   ```text
   srt://<COMPUTER_IP>:9000?mode=listener&latency=300000&timeout=5000000
   ```

   Turn off **Restart playback when source becomes active** and **Close file when inactive**. Keep the source visible. Allow OBS on private networks for UDP port 9000.

5. Connect the iPhone to its charger. Open CleanStream. Tap **Find OBS computer** and select the computer, or type `srt://<COMPUTER_IP>:9000`.
6. Optional: enter an SRT passphrase of 10 to 79 letters, numbers, hyphens, or underscores. Add `&passphrase=<same text>` to the OBS URL to turn on encryption.
7. Tap **Check readiness**. Fix every item marked with ✗. Warnings are optional, such as no finder running.
8. Select **Match 1080p** and tap **Start clean stream**. Allow camera and local network access when iOS asks.
9. In OBS, open **View > Docks > Custom Browser Docks**. Give the dock a name, paste the **OBS control dock address** from the app, and select **Apply**.

## During the match

- Keep CleanStream in the foreground and the phone unlocked. The app keeps the screen awake.
- Use the dock for zoom, focus, lens, profile, pause, send rate, round-trip time, battery, and phone heat.
- Tap **Dim screen** on the phone to turn the display dark. Tap the screen once to wake it. The stream keeps running.
- CleanStream reconnects by itself after a network drop or OBS restart. CleanStream lowers the bit rate when the network is weak and lowers the frame rate when the phone is hot.

## Short setup video plan

No video file is recorded yet. Record this 90-second clip with a phone camera on a tripod and add captions in simple English. Keep the screen recording of OBS and the iPhone in the frame.

| Time | Picture | Caption |
|---|---|---|
| 0:00–0:10 | Phone on a pool table mount and OBS computer side by side. | CleanStream sends phone camera video to OBS for pool streams. |
| 0:10–0:25 | OBS Media Source settings with the listener URL. | Start the OBS listener first on UDP port 9000. Turn off restart playback. |
| 0:25–0:40 | Finder window on the computer, then **Find OBS computer** on the phone. | Run the finder script, then tap Find OBS computer. No IP typing. |
| 0:40–0:55 | Passphrase field and OBS URL with the same passphrase. | Add the same passphrase to both sides to encrypt the stream. |
| 0:55–1:05 | **Check readiness** list with green checks. | Check camera, network, address, charger, and phone heat before the match. |
| 1:05–1:20 | Start stream, OBS picture appears. Dock with zoom, focus, lens, and stats. | Control zoom, focus, lens, profile, and pause from the OBS dock. |
| 1:20–1:30 | Phone dimmed, OBS still live. Reconnect notice after Wi-Fi drop. | Dim screen keeps streaming. The stream reconnects by itself. |

Publish the video file only after it is recorded and checked on a physical iPhone. Until then, this script and the written walkthrough are the setup guide.
