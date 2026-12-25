# CleanStream 0.3.0 build 3 test checklist

Use this checklist on a physical iPhone. Connect the phone and the OBS computer to the same non-guest Wi-Fi network. Keep the phone unlocked and on the charger. Mark each item when it passes.

## Before the stream

- [ ] **Version:** Open CleanStream. The screen shows `Version 0.3.0 (3)` under the title.
- [ ] **Find OBS computer (discovery):** On the OBS computer, run `python3 tools/cleanstream-beacon.py`. On the phone, tap **Find OBS computer**. Expect a button `Use <name> (<ip>)`. Tap it. The address field fills with `srt://<ip>:9000`. Stop the script and tap **Find OBS computer** again. Expect the message `No computer found. Start the CleanStream finder on the OBS computer, then try again.` after about 8 seconds.
- [ ] **Readiness check:** With a good address, the charger plugged in, and a cool phone, tap **Check readiness**. Expect green checks for Camera access, Local network, OBS address, Charger, and Phone heat. The OBS computer found row is yellow when the finder is stopped. Unplug the charger and check again: Charger shows ✗. Type `not-an-address` and check again: OBS address shows ✗. Put the good address back.
- [ ] **SRT passphrase:** Enter `abc` and tap **Start clean stream**. Expect the error `Passphrase must be 10 to 79 characters.` Enter `poolmatch2026` in the app. Add `&passphrase=poolmatch2026` to the OBS Media Source URL. Tap **Start clean stream**. OBS shows the picture. Then change only the phone passphrase to `poolmatch2027` and start again. OBS shows no picture. Put `poolmatch2026` back. Clear the passphrase and remove it from the OBS URL: the stream works without encryption again.

## Live stream and OBS dock

Start the stream on **Match 1080p**. Open the **OBS control dock address** in an OBS Custom Browser Dock. Wait for the dock to show the live state.

- [ ] **Dock live stats:** The dock shows the stream state, video summary, send rate, round-trip time, battery level, and phone heat. The battery text includes `charging` when the charger is connected.
- [ ] **Zoom, focus, and lens:** In the dock, tap `2×`: the picture zooms in. Tap `1×`: zoom returns to `1×`. Move the focus slider: the dock shows `Focus locked at NN%` and the picture focus locks. Tap **Auto focus**: the dock shows `Auto focus`. Tap **Ultra-wide**: the picture gets wider and zoom resets to `1×`. On a phone without an ultra-wide rear camera, **Ultra-wide** is disabled. Tap **Wide** to return.
- [ ] **Pause and resume:** In the dock, tap **Pause**. The app shows **Paused**, the dock button changes to **Resume**, and the OBS picture stops. Tap **Resume**. The app shows **Live to OBS** again and the OBS picture returns.
- [ ] **Profile from the dock:** Choose **Practice 720p** in the dock profile menu. The stream reconnects and returns to **Live to OBS** with the new profile. Choose **Match 1080p** again and check that it returns.
- [ ] **Adaptive bit rate:** On **Match 1080p**, move the phone away from the access point until the Wi-Fi signal gets weak. Expect **Low bandwidth** in the app or dock and a lower bit rate. The stream should stay connected. Move the phone close to the access point again. After a short time, full quality should return.
- [ ] **Heat guard:** If the phone gets hot during the test, the app and dock show a heat warning and **heat guard on**. The stream stays live and drops to 20 fps when the heat level is high, or 15 fps when it is very hot. If the phone stays cool, write `not triggered` and test this on a warm day.
- [ ] **Help docs:** If a step fails, use [Troubleshooting](troubleshooting.md). For the match-day order, use [Setup walkthrough](setup-walkthrough.md). The 90-second setup video is not recorded yet.
