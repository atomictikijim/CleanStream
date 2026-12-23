# Network and OBS setup for pool matches

This is the runbook for CleanStream over Wi-Fi or an iPhone Ethernet adapter. For match day, test [LensLink](https://github.com/MyNamesEMurray/LensLink) over USB first. See [Transport options](transport-options.md).

## What you need

- iPhone on iOS 17 or newer with CleanStream installed.
- Mac or Windows computer with OBS Studio 25 or newer.
- A dedicated 5 GHz Wi-Fi router or access point near the pool table, or a wired Ethernet adapter for the iPhone.
- A charger for the phone.
- The phone and computer on the same local network. Internet is not needed for the video path.

## 1. Set up the network

For Wi-Fi:

1. Use your own 5 GHz router or access point, not venue or guest Wi-Fi.
2. Turn off guest isolation or client isolation. It blocks devices from talking to each other.
3. Put the access point near the table, in line of sight to the phone. A 5 GHz-only network name is best if the router supports it.
4. Connect the computer to the router by Ethernet if possible. This leaves one wireless hop.
5. Connect the iPhone to the same Wi-Fi network.
6. Reserve a fixed IPv4 address for the computer in the router if possible.

## 2. Find the computer's IP address

- **Windows:** run `ipconfig` and read **IPv4 Address** for the adapter on the same network as the phone.
- **macOS:** open **System Settings > Network**, select the active service, then **Details > TCP/IP**.

Use the computer's address, not the router's. It is often something like `192.168.1.50`.

## 3. Start the OBS SRT listener first

1. In OBS, select the scene where the phone feed will appear.
2. In **Sources**, select **+ > Media Source**. Name it `CleanStream iPhone`.
3. In the source properties:
   - Uncheck **Local File**.
   - Set **Input** to the URL below, replacing `<COMPUTER_IP>` with the address from step 2:

     ```text
     srt://<COMPUTER_IP>:9000?mode=listener&latency=300000&timeout=5000000
     ```

   - Set **Input Format** to `mpegts`.
   - Turn **off** both **Restart playback when source becomes active** and **Close file when inactive**. If OBS restarts or closes the listener, CleanStream keeps retrying. Open the Media Source again on the same IP address and UDP port so the retry can connect.
   - Leave **Loop** off.
4. Select **OK**. Keep the source visible in the active scene while streaming.
5. Allow OBS through the firewall on private networks for **UDP port 9000**. On Windows, allow OBS on the Private profile. On macOS, allow incoming connections for OBS if asked.

`latency=300000` is 300 ms because OBS and FFmpeg read SRT latency in microseconds. The app uses 300 ms in its own URL. The higher value wins.

## 4. Start the phone stream

1. Connect the iPhone to its charger. Do not lock the phone or switch to another app; the app keeps the screen awake while a stream is active.
2. Enter the computer's address in the otherwise empty address field. Use the short form; the app adds the caller options:

   ```text
   srt://<COMPUTER_IP>:9000
   ```

3. Select **Match 1080p**.
4. Tap **Start clean stream**. Allow camera and local network access when iOS asks.

OBS should show the camera feed within a few seconds. The app shows `Live to OBS`, the video format, send rate, and round-trip time. If the app goes to the background, for example when you go to the Home screen or lock the phone, CleanStream stops the stream and returns to Ready. A permission alert does not stop it.

If the network drops or OBS restarts, the app shows `Reconnecting to OBS…` and keeps retrying by itself. Tap **Stop stream** to cancel, or wait for the app to connect again. Reconnect uses the same address. If the computer's IP address changes, stop the stream and enter the new address. Automatic reconnect only works while CleanStream stays in the foreground. OBS must open its listener again for the retry to succeed.

### Dim the phone screen

Tap **Dim screen** while the app shows `Live to OBS`. The display turns black and screen brightness drops to minimum, but the stream keeps running. Tap anywhere on the screen to wake it and restore the earlier brightness.

This only blanks the display; the phone is still unlocked. iOS stops camera video when the phone locks or another app comes to the front, so CleanStream cannot stream with the screen truly off.

### Control camera zoom from OBS

While a stream is active or reconnecting, CleanStream shows an **OBS zoom dock address** in the app. The address looks like:

```text
http://<PHONE_IP>:9001/<TOKEN>/
```

1. In OBS, open **View > Docks > Custom Browser Docks**.
2. Enter a name, such as `CleanStream Zoom`. Paste the address from the app. Select **Apply**.
3. Use the dock's **−**, **+**, **1×**, **2×**, and **3×** buttons or the slider. The zoom runs on the phone camera before encoding, up to **5×**. The stream keeps running while you zoom. The dock also shows the phone battery level and says **charging** or **full** when the phone is plugged in. A low battery level turns orange.
4. If the phone gets a new IP address or you reinstall CleanStream, copy the new address from the app into the dock.

The OBS Media Source receives video only and cannot send commands back to the phone. The zoom dock uses a separate web connection to the phone on **TCP port 9001**. It works only while CleanStream is live or reconnecting. The token is part of the address and stays the same for the app install. Keep the address inside your local network.

If you prefer not to use the dock, you can zoom the OBS Media Source itself with **Transform > Edit Transform** by increasing its size and repositioning it, or with a **Crop/Pad** filter. That zooms the already-encoded video inside OBS and can look softer than phone-side zoom.

## Test automatic reconnect

Run this test before match day. Both reconnect tests passed on a physical iPhone: OBS playback paused while Wi-Fi was off and resumed by itself when Wi-Fi came back, and the stream reconnected by itself after OBS closed and restarted.

1. Start the stream and confirm OBS shows the picture.
2. Turn off the iPhone's Wi-Fi for about 15 seconds, or move the phone out of range. The app should show `Reconnecting to OBS…`.
3. Turn Wi-Fi back on. Wait for the app to show `Live to OBS` again. Do not tap **Start clean stream**.
4. If OBS does not show the picture again, reopen or restart the Media Source and keep the app open. Wait for the app to reconnect.
5. Restart OBS and confirm the Media Source is open and visible. The app should reconnect without a new tap.
6. Lock the phone or open another app. The stream should stop and the app should show `Ready` when you return. This is expected; automatic reconnect only works in the foreground.

## Test dim screen and OBS zoom

Run this test before match day.

1. Start the stream and confirm OBS shows the picture.
2. Tap **Dim screen** on the phone. The display should turn black and brightness should drop. Confirm the picture still moves in OBS. Tap the phone screen once. The app and brightness should return, and the stream should stay live.
3. Copy the **OBS zoom dock address** from the app. In OBS, open **View > Docks > Custom Browser Docks**, add the address, and select **Apply**. The dock should show the current zoom and the phone battery level.
4. Select **2×** and confirm the OBS picture zooms in. Select **1×** to reset it.
5. Snap the phone screen off for 10 seconds. Confirm the stream keeps running and the app stays live. Do not lock the phone with the side button; locking ends the stream by design.
6. Tap **Stop stream**. The dock should show `Phone not reachable.` Start the stream again. The dock should recover without changing its address.

## Set up the OBS scene for pool

- Fit the whole table in the frame and place the phone in landscape on a stable mount.
- Use a 1920×1080 canvas at 30 fps. Pool does not need 60 fps.
- Check focus and exposure on a bright pool table. Keep the phone cool and out of direct sun.
- Add a microphone in OBS if you want table sound or commentary. CleanStream sends video only.

## Rehearse for a full match

Run a two-hour test with the phone charging and OBS recording or streaming. Check that:

- The phone does not overheat and stays charged.
- The app stays in the foreground and the screen stays awake.
- OBS shows no frozen frames or growing delay.
- The stream reconnects after a Wi-Fi drop and after an OBS restart.
- Dim screen blanks the display without stopping the stream, and a tap wakes it.
- OBS zoom controls move the phone camera and return to 1× cleanly.
- The whole table and the balls are clear.
- A second person can start the stream without help.

## Use an iPhone Ethernet adapter (optional)

- **USB-C iPhone (iPhone 15 and newer):** use a USB-C to Ethernet adapter. For charging too, use a USB-C hub with Power Delivery pass-through that lists iPhone support.
- **Lightning iPhone:** use Apple's Lightning to USB 3 Camera Adapter, a compatible USB-A Ethernet adapter, and external power.

Connect the iPhone and computer to the same router or switch, then follow the same OBS and app steps. The phone uses Ethernet; no settings change.

## Troubleshooting

| Problem | Check |
|---|---|
| App says OBS did not accept the connection | The OBS Media Source is open, the URL uses `mode=listener`, the IP is the computer's local address, and UDP 9000 is allowed through the firewall. |
| App shows Reconnecting to OBS | CleanStream cannot reach the listener. Check that the Media Source is open on the same IP and UDP port, and that the firewall allows OBS on private networks. The app keeps retrying until you tap **Stop stream**. |
| OBS stays black | Input Format is `mpegts`, the URL is correct, and the source is visible. Restart the OBS Media Source or OBS, keep CleanStream open, and wait for it to reconnect. If it stays black, tap **Stop stream**, then **Start clean stream**. |
| Phone cannot reach the computer | Both devices are on the same non-guest network. Client isolation is off. The computer's IP is correct. |
| Stream stops and app returns to Ready | The app went to the background or was locked, the user tapped Stop, or cleanup ran after a failure. Bring the app to the foreground and tap **Start clean stream**. Dim screen does not lock the phone; it only blanks the display. |
| Dim screen is black and does not wake | Tap anywhere on the screen once. Brightness returns to its earlier value. If the phone locked or another app opened, the stream stopped; unlock the phone and tap **Start clean stream**. |
| OBS zoom dock says Phone not reachable | Keep CleanStream in the foreground with a live or reconnecting stream. Confirm the phone and computer are on the same non-guest network. Copy the current **OBS zoom dock address** from the app and confirm the dock uses the same IP and token. |
| Zoom buttons do nothing | Tap the phone screen if it is dimmed. Check that the app shows `Live to OBS` or `Reconnecting to OBS…` and that Local Network access is allowed for CleanStream. If the app shows no zoom address, reconnect the phone to Wi-Fi and restart the stream. |
| OBS does not accept the reconnect | OBS may not reopen its listener while recording or streaming. Reopen or restart the Media Source, or restart OBS. Keep CleanStream open and let it retry. |
| Heavy stutter | Move the access point closer, use a clean 5 GHz channel, or try **Practice 720p**. |
| No camera prompt or black frames | Allow camera access in **Settings > Privacy & Security > Camera**. Keep the app in the foreground. |
| Local network access was denied | Allow it in **Settings > Privacy & Security > Local Network > CleanStream**. |
| Address worked before but not now | The computer's IP changed. Reserve a fixed address and update the OBS URL and the app field. |

## Notes

- Do not forward UDP port 9000 or TCP port 9001 from the internet. There is no encryption. The zoom page is protected only by a token in its local address.
- Use a dedicated Wi-Fi network with WPA2 or WPA3.
- If OBS Media Source is unreliable, the next option is a native OBS source plugin or a small desktop receiver. The SRT output can stay the same.
- For the lowest-risk match-day setup, test LensLink or Mobcam over USB.
