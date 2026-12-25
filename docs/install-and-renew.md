# Install and renew CleanStream

CleanStream is not in the App Store. You install it with [Sideloadly](https://sideloadly.io/) and your own Apple ID. Apple sets how long the app works:

| Apple ID | How long the app works | Cost |
|---|---|---|
| Free Apple ID | 7 days | None |
| Paid Apple Developer Program | Up to 1 year | 99 USD a year |

When the signing ends, iOS will not open the app. Renew before match day. Do not wait for the app to stop. A 7-day period starts again each time Sideloadly signs the app.

## Check the date

- Write down the day you install the app. Set a phone reminder for 1 day before the signing ends.
- On the computer, the Sideloadly daemon shows a notification after it refreshes an app. On Windows, the daemon is in the taskbar notification area. On a Mac, it is in the menu bar.

## Option 1: Free Apple ID, install again

This is the manual way. Do it 1 day before match day, or after the app stops opening. You need the computer with Sideloadly, the IPA file, the same Apple ID, and a USB cable (or Wi-Fi sideloading).

1. Get the IPA file. Download the newest release from the [Releases page](https://github.com/atomictikijim/CleanStream/releases/latest), or download the newest `CleanStream-<version>-<build>-unsigned-ipa` artifact from the [build runs](https://github.com/atomictikijim/CleanStream/actions/workflows/ios-unsigned-ipa.yml) and unzip it.
2. Connect the iPhone by USB, unlock it, and trust the computer when asked.
3. Open Sideloadly. Drag the `CleanStream-<version>-<build>-unsigned.ipa` file into Sideloadly. Enter the same Apple ID you used before and select **Start**. Enter your password or two-factor code when asked.
4. Open CleanStream. If iOS asks you to trust the developer again, open **Settings > General > VPN & Device Management** and trust it. You normally do not need to turn on Developer Mode again.
5. If the phone has a new IP address or a new **OBS control dock address**, copy the address from the app into the OBS dock.
6. Tap **Check readiness** and run a short test stream.

Install the new copy over the old one. Do not delete the app first. Sideloadly replaces the old copy when you use the same Apple ID and bundle identifier.

## Option 2: Free Apple ID with automatic refresh

Sideloadly can sign the app again before the 7 days end. This works only while the computer is on and can reach the iPhone.

1. In Sideloadly, keep the automatic refresh switch on when you install. The switch has two round arrows and sits next to **Start**. It is on by default.
2. Set up Wi-Fi sideloading so the computer can reach the phone without a cable. Connect the iPhone by USB once. On Windows, open iTunes, select the device, open **Summary > Options**, select **Sync with this iPhone over Wi-Fi**, and select **Apply**. On a Mac, open Finder, select the iPhone, open **General**, and select **Show this iPhone when on Wi-Fi**. Keep the computer and the phone on the same network.
3. Keep the Sideloadly daemon running. It starts with the computer. On Windows it is in the taskbar notification area. On a Mac it is in the menu bar.
4. The daemon signs apps that are near expiry when it finds the iPhone on USB or Wi-Fi. It shows a notification when it finishes a refresh. If a refresh fails three times in a row, it asks you to check.

Test this before match day. About 1 day after install, connect the phone to the same Wi-Fi network and look for the refresh notification. If no notification comes, use Option 1.

## Option 3: Paid Apple Developer Program

The Apple Developer Program costs 99 USD a year. It signs the app for up to 1 year and removes the 3-app limit for free Apple IDs. Join at [developer.apple.com/programs/enroll](https://developer.apple.com/programs/enroll/), or in the Apple Developer app.

Then install CleanStream the same way as in Option 1, but enter the paid Apple ID in Sideloadly. Use the same Apple ID as the earlier install so Sideloadly replaces the old copy. You still install the app again when the year ends.

On a Mac, you can also build the app from Xcode with your paid team and run it on the iPhone. See [Build from source](../README.md#build-from-source).

## Pick an option

| Option | Computer needed for renewal | How often |
|---|---|---|
| 1. Free Apple ID, install again | Yes, for a few minutes | Every 7 days |
| 2. Free Apple ID, automatic refresh | Yes, on and able to reach the phone | Automatic, every 7 days |
| 3. Paid Apple Developer Program | Only when the year ends | Every 1 year |

Option 3 is the safest for match day if you do not want to depend on a computer each week.

## After you renew

1. Open CleanStream. Check the version under the title.
2. If the **OBS control dock address** changed, copy the address from the app into the OBS Custom Browser Dock again.
3. Tap **Check readiness**. Fix each item marked with ✗.
4. Run a short test stream and check the picture in OBS.
