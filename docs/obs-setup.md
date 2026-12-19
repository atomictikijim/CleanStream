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
   - Turn **off** both **Restart playback when source becomes active** and **Close file when inactive**. If OBS restarts or closes the listener, CleanStream will not reconnect by itself.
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
| OBS stays black | Input Format is `mpegts`, the URL is correct, and the source is visible. Stop CleanStream, restart OBS (or remove and re-add the Media Source), then start CleanStream again. |
| Phone cannot reach the computer | Both devices are on the same non-guest network. Client isolation is off. The computer's IP is correct. |
| Stream starts, then stops | The Wi-Fi link dropped, OBS closed the source, the computer's IP changed, or the app went to the background. Check OBS and the network, then start again. |
| Heavy stutter | Move the access point closer, use a clean 5 GHz channel, or try **Practice 720p**. |
| No camera prompt or black frames | Allow camera access in **Settings > Privacy & Security > Camera**. Keep the app in the foreground. |
| Local network access was denied | Allow it in **Settings > Privacy & Security > Local Network > CleanStream**. |
| Address worked before but not now | The computer's IP changed. Reserve a fixed address and update the OBS URL and the app field. |

## Notes

- Do not forward UDP port 9000 from the internet. There is no encryption or access control.
- Use a dedicated Wi-Fi network with WPA2 or WPA3.
- If OBS Media Source is unreliable, the next option is a native OBS source plugin or a small desktop receiver. The SRT output can stay the same.
- For the lowest-risk match-day setup, test LensLink or Mobcam over USB.
