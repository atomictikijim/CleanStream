# Network and OBS setup for pool matches

This is the runbook for CleanStream over Wi-Fi or an iPhone Ethernet adapter. For match day, test [LensLink](https://github.com/MyNamesEMurray/LensLink) over USB first. See [Transport options](transport-options.md). For a short walkthrough, see [Setup walkthrough](setup-walkthrough.md). For fixes, see [Troubleshooting](troubleshooting.md).

## What you need

- iPhone on iOS 17 or newer with CleanStream installed.
- Mac or Windows computer with OBS Studio 25 or newer.
- Optional: Python 3 on the OBS computer for the CleanStream finder script.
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

## 2. Find the computer's IP address or use the finder

To use the finder script, run this on the OBS computer and keep the window open:

```sh
python3 tools/cleanstream-beacon.py
```

On Windows, use `python tools\cleanstream-beacon.py`. Add `--ip 192.168.1.50` if the computer has more than one network adapter. Allow UDP port 5353 through the firewall if asked. The script prints the computer address and advertises it on the local network. The iPhone can then find it with **Find OBS computer**. The finder is optional.

To find the address by hand:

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

### Optional SRT encryption

To encrypt the video, add `&passphrase=<YOUR_PASSPHRASE>` to the OBS URL and enter the same passphrase in CleanStream. Use 10 to 79 letters, numbers, hyphens, or underscores. Both sides must use the same text. Without a passphrase, the stream is not encrypted.

## 4. Start the phone stream

1. Connect the iPhone to its charger. Do not lock the phone or switch to another app; the app keeps the screen awake while a stream is active.
2. Tap **Find OBS computer** and select the computer from the list, or type the short address in the address field:

   ```text
   srt://<COMPUTER_IP>:9000
   ```

3. Optional: enter the same passphrase you added to the OBS URL.
4. Tap **Check readiness**. Fix every item marked with ✗. The check covers camera access, local network, OBS address and passphrase, finder discovery, charger, and phone heat.
5. Select **Match 1080p**.
6. Tap **Start clean stream**. Allow camera and local network access when iOS asks.

OBS should show the camera feed within a few seconds. The app shows `Live to OBS`, the video format, send rate, and round-trip time. If the app goes to the background, for example when you go to the Home screen or lock the phone, CleanStream stops the stream and returns to Ready. A permission alert does not stop it.

If the network drops or OBS restarts, the app shows `Reconnecting to OBS…` and keeps retrying by itself. Tap **Stop stream** to cancel, or wait for the app to connect again. Reconnect uses the same address. If the computer's IP address changes, stop the stream and enter the new address, or use the finder. Automatic reconnect only works while CleanStream stays in the foreground. OBS must open its listener again for the retry to succeed.

### Weak network and phone heat

- When the network drops packets or cannot carry the current rate, CleanStream lowers the bit rate by itself. The app and the dock show **Low bandwidth**. CleanStream returns to full quality after the network is stable.
- When the phone is hot, the heat guard lowers the stream to 20 fps and lowers the bit rate. When the phone is very hot, the heat guard lowers the stream to 15 fps. The stream keeps running. The app and the dock show a heat warning.
- Use **Dim screen** and keep the phone out of direct sun to reduce heat.

### Dim the phone screen

Tap **Dim screen** while the app shows `Live to OBS`. The display turns black and screen brightness drops to minimum, but the stream keeps running. Tap anywhere on the screen to wake it and restore the earlier brightness.

This only blanks the display; the phone is still unlocked. iOS stops camera video when the phone locks or another app comes to the front, so CleanStream cannot stream with the screen truly off.

### Control the camera and stream from the OBS dock

While a stream is active, paused, or reconnecting, CleanStream shows an **OBS control dock address** in the app. The address looks like:

```text
http://<PHONE_IP>:9001/<TOKEN>/
```

1. In OBS, open **View > Docks > Custom Browser Docks**.
2. Enter a name, such as `CleanStream`. Paste the address from the app. Select **Apply**.
3. Use the dock controls:
   - **Zoom:** **−**, **+**, **1×**, **2×**, **3×** buttons or the slider. Zoom runs on the phone camera before encoding, up to **5×**.
   - **Focus:** **Auto focus** uses automatic focus. Move the focus slider to lock focus on the table.
   - **Lens:** select **Wide** or **Ultra-wide**. The ultra-wide lens is available only on phones that have it. Changing the lens resets zoom to 1×.
   - **Stream:** select a profile from the list. Changing the profile reconnects the stream with the new profile. Select **Pause** to stop sending video and keep the camera ready. Select **Resume** to connect again.
   - **Status:** the dock shows live state, format, send rate, round-trip time, quality changes, battery level, heat level, and the current lens and focus.
4. The dock shows the phone battery level and says **charging** or **full** when the phone is plugged in. A low battery level turns orange.
5. If the phone gets a new IP address or you reinstall CleanStream, copy the new address from the app into the dock.

The OBS Media Source receives video only and cannot send commands back to the phone. The control dock uses a separate web connection to the phone on **TCP port 9001**. It works only while CleanStream is open. The token is part of the address and stays the same for the app install. Keep the address inside your local network.

If you prefer not to use the dock, you can zoom the OBS Media Source itself with **Transform > Edit Transform** by increasing its size and repositioning it, or with a **Crop/Pad** filter. That zooms the already-encoded video inside OBS and can look softer than phone-side zoom.

## Set up the OBS scene for pool

- Fit the whole table in the frame and place the phone in landscape on a stable mount.
- Use a 1920×1080 canvas at 30 fps. Pool does not need 60 fps.
- Check focus and exposure on a bright pool table. Keep the phone cool and out of direct sun.
- Add a microphone in OBS if you want table sound or commentary. CleanStream sends video only.

## Rehearse for a full match

Run a two-hour test with the phone charging and OBS recording or streaming. Check that:

- The phone does not overheat and stays charged. The heat guard lowers the stream if the phone gets hot.
- The app stays in the foreground and the screen stays awake.
- OBS shows no frozen frames or growing delay. Low bandwidth lowers the bit rate and recovers later.
- The stream reconnects after a Wi-Fi drop and after an OBS restart.
- Dim screen blanks the display without stopping the stream, and a tap wakes it.
- The dock controls zoom, focus, lens, profile, and pause, and shows battery and heat.
- The whole table and the balls are clear.
- A second person can start the stream without help.

## Use an iPhone Ethernet adapter (optional)

- **USB-C iPhone (iPhone 15 and newer):** use a USB-C to Ethernet adapter. For charging too, use a USB-C hub with Power Delivery pass-through that lists iPhone support.
- **Lightning iPhone:** use Apple's Lightning to USB 3 Camera Adapter, a compatible USB-A Ethernet adapter, and external power.

Connect the iPhone and computer to the same router or switch, then follow the same OBS and app steps. The phone uses Ethernet; no settings change.

## Notes

- Do not forward UDP port 9000 or TCP port 9001 from the internet. Use an SRT passphrase for encryption. The dock page is protected only by a token in its local address.
- Use a dedicated Wi-Fi network with WPA2 or WPA3.
- For the lowest-risk match-day setup, test LensLink or Mobcam over USB.
