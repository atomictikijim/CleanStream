# CleanStream 0.3.0 build 3 release notes (draft)

**Status:** Draft. This is not a full release yet. Physical iPhone testing is still pending.

CleanStream 0.2.0 build 2 is still the latest full release. Version 0.3.0 adds the features below. Test them on a physical iPhone with the [test checklist](test-checklist.md) before you trust this build for a match.

## New features

- **Find OBS computer:** CleanStream can find the OBS computer on your local network. Run `tools/cleanstream-beacon.py` on the computer, then tap **Find OBS computer** in the app. You can still type the address.
- **Readiness check:** Tap **Check readiness** to check camera access, local network, OBS address, passphrase, finder, charger, and phone heat.
- **Heat guard:** When the phone is hot, the stream drops to 20 fps and 60% bit rate. When it is very hot, it drops to 15 fps and 40%.
- **Focus and lens control:** The OBS dock can lock focus, return to auto focus, and switch between the wide and ultra-wide rear cameras.
- **SRT passphrase:** You can add an optional passphrase to encrypt the video. Use the same passphrase in OBS.
- **Adaptive bit rate:** The app lowers the bit rate when the network is weak and restores full quality when the network improves.
- **OBS dock live controls:** The dock shows send rate, round-trip time, battery, and phone heat. It can also change the stream profile and pause or resume the stream.
- **Setup help:** New troubleshooting guide and setup walkthrough. The walkthrough includes a 90-second setup video plan. No video file is recorded yet.

## Documentation

- [Install and renew](install-and-renew.md) — how to install the app, install it again before the 7-day free signing ends, set up Sideloadly automatic refresh, and use a paid Apple Developer account that lasts up to 1 year
- [Test checklist for 0.3.0 build 3](test-checklist.md)
- [Troubleshooting](troubleshooting.md)
- [Setup walkthrough and video plan](setup-walkthrough.md)
- [Network and OBS setup](obs-setup.md) — updated for the new features
- [README](../README.md) — updated for version 0.3.0

## Build artifact

- Version: `0.3.0`, build `3`
- Build workflow run: `51709808813` on `macos-15-intel`
- Build note: the workflow downloads the XcodeGen 2.49.1 release zip directly and checks its SHA-256 hash. Installing XcodeGen took about 1 second instead of waiting for Homebrew.
- Artifact name: `CleanStream-0.3.0-3-unsigned-ipa`
- IPA file in the artifact: `CleanStream-0.3.0-3-unsigned.ipa`
- Download it from the [build run](https://github.com/atomictikijim/CleanStream/actions/runs/51709808813).
- The artifact expires on January 8, 2027. Build it again from the **Actions** tab if it is gone.
- This build is not a GitHub release yet. CleanStream 0.2.0 build 2 is still the latest full release.

## Testing status

Physical iPhone testing is still pending. No one has tested these new features on a physical iPhone yet. Use the [test checklist](test-checklist.md) before match day. CleanStream 0.2.0 build 2 remains the tested match-day version.
