# CleanStream troubleshooting

Use this page when something does not work on match day. For setup steps, see [Network and OBS setup](obs-setup.md). For a short walkthrough and video plan, see [Setup walkthrough](setup-walkthrough.md).

## Quick checks

1. Keep CleanStream in the foreground and keep the phone unlocked.
2. Keep the phone on the charger. The app shows the battery level in the OBS dock.
3. Connect the phone and OBS computer to the same non-guest network.
4. In OBS, keep the Media Source open with `mode=listener` and UDP port 9000 allowed on private networks.
5. Tap **Check readiness** in CleanStream and fix every item marked with ✗.

## CleanStream will not open after a few days

- A free Apple ID signs the app for 7 days. When the signing ends, iOS will not open the app.
- Install the IPA again with Sideloadly and the same Apple ID. Do not delete the app first. Sideloadly replaces the old copy.
- Or turn on Sideloadly automatic refresh. The computer must be on and able to reach the phone over USB or Wi-Fi.
- A paid Apple Developer account signs the app for up to 1 year. It costs 99 USD a year.
- For all steps, see [Install and renew](install-and-renew.md).

## The app cannot find the OBS computer

- Start the finder script on the OBS computer: `python3 tools/cleanstream-beacon.py`. On Windows, use `python tools\cleanstream-beacon.py`.
- Keep the finder window open. It prints the computer address.
- Allow UDP port 5353 through the firewall on the OBS computer if asked.
- If the computer has more than one network adapter, pass the right address: `python3 tools/cleanstream-beacon.py --ip 192.168.1.50`.
- If discovery still fails, type the computer address in the app field. The finder is optional.

## OBS does not accept the connection

- The OBS Media Source must use `mode=listener`, for example `srt://192.168.1.50:9000?mode=listener&latency=300000&timeout=5000000`.
- Check that the IP address is the OBS computer's local address, not the router's address.
- Allow OBS through the firewall on private networks for UDP port 9000.
- If you set a passphrase, set the same passphrase in OBS and in CleanStream. Use only letters, numbers, hyphens, and underscores, 10 to 79 characters.
- Confirm the OBS Media Source is open and visible in the active scene.

## The stream reconnects or drops

- CleanStream retries by itself while the app stays in the foreground. Keep the phone unlocked and on the CleanStream screen.
- CleanStream lowers the bit rate by itself when the network cannot carry the current rate. It shows **Low bandwidth** and returns to full quality when the network recovers.
- Reconnect uses the same address. If the computer gets a new IP address, stop the stream and enter the new address, or use the finder.
- Move the access point closer, use a clean 5 GHz channel, or select **Practice 720p**.
- Reopen the OBS Media Source if OBS restarted while recording or streaming.

## The phone gets hot

- CleanStream reads the phone heat level. When the phone is hot, the **heat guard** lowers the stream to 20 fps and lowers the bit rate. When the phone is very hot, it lowers the stream to 15 fps.
- The app and the OBS dock show a heat warning. The stream keeps running at the lower rate.
- Keep the phone out of direct sun. Keep the phone on the charger.
- Use **Dim screen** to turn the display dark while the stream runs. This lowers screen heat and battery use.
- Cool the phone before the match if the readiness check reports high heat.

## The OBS dock says Phone not reachable

- Keep CleanStream open with a live, paused, or reconnecting stream.
- Confirm the phone and OBS computer are on the same non-guest network.
- Copy the current **OBS control dock address** from the app and paste it into the dock again if the phone got a new IP address.
- The dock uses TCP port 9001 and a token in the address. Keep the address inside your local network.

## Dock controls do not work

- **Zoom:** tap the phone screen if it is dimmed. Check that the stream is live or reconnecting.
- **Focus:** select **Auto focus** to return to automatic focus. Move the focus slider to lock focus on the table.
- **Lens:** **Ultra-wide** is available only on phones with an ultra-wide rear camera. Changing the lens resets zoom to 1×.
- **Pause:** Pause stops sending video and keeps the camera ready. The dock stays reachable. Select **Resume** to connect again. OBS may stay black until Pause is released.
- **Profile:** changing the profile from the dock reconnects the stream with the new profile.
- **Check readiness** in the app checks camera, network, address, charger, and phone heat. It does not check the OBS listener.

## Dim screen

- Tap **Dim screen** while live. The display turns black and the stream keeps running. Tap anywhere on the screen to wake it.
- Dim screen does not lock the phone. iOS stops camera video when the phone locks or the app goes to the background. The stream then stops by design.

## Address worked before but not now

- The computer's IP address changed. Reserve a fixed address in the router, update the OBS URL, and use **Find OBS computer** or type the new address in the app.

## More help

- [Install and renew](install-and-renew.md)
- [Network and OBS setup](obs-setup.md)
- [Transport options](transport-options.md)
