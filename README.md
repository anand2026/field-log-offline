# Field Log

A Flutter app for Android that lets a field agent record a shop visit without waiting for signal. The two screens show today's visits and a form for the shop name, outcome and optional note.

[Watch the 17-second Android demo](https://github.com/anand2026/field-log-offline/raw/refs/heads/main/docs/demo.mp4)

The recording uses the offline switch on a Pixel 9 Pro XL emulator. Watch the pending count change after saving Sunrise Stores and again when the connection returns.

<img src="docs/today.png" width="300" alt="A pending visit while offline"> <img src="docs/form.png" width="300" alt="Visit form with Follow up selected">

## Run

Use Flutter 3.35.4 (Dart 3.9), Android SDK 36 and JDK 17. Start an Android emulator or connect a phone with USB debugging enabled. From the repository root, run

```sh
flutter run
```

The first build needs internet for dependencies. If Flutter lists multiple devices, select Android. No account, API keys or backend setup required.

## Try it offline

1. Tap the sliders in the top right to simulate an outage. Log a visit and check for **Pending sync**.
2. Tap the same button to reconnect. With a network interface available, the visit changes to **Synced**.
3. To check persistence across restarts, turn off both Wi-Fi and mobile data on the device, save another visit, then close and reopen the app. The demo switch resets on launch, so use device settings for this check.
4. Restore connectivity. Sync runs automatically. Pull down on the list for a manual retry.

**Synced** means a local fake endpoint recorded a receipt for the visit ID. Nothing leaves the device. Connectivity tracks network interfaces, so Wi-Fi without internet still counts as online for this demo. Uninstalling the app clears its data.

## How it works

- [Domain](lib/domain/visits.dart) defines the visit, storage and endpoint interfaces, sync pass and retry policy. It has no Flutter or database imports.
- [Data](lib/data/local.dart) implements those interfaces in SQLite. One committed insert saves the visit with its pending flag. A unique receipt ID makes a repeated request safe if the app stops before acknowledgment.
- [Presentation](lib/presentation) displays local data. The controller serializes sync passes, schedules another pass for saves during sync and backs off after failures at 3, 6, 12, 24 and then 48 seconds. The form keeps the input if a write fails.
- [Startup](lib/main.dart) connects the layers and handles reconnect, resume and local midnight. The list uses local day boundaries. Sync scans pending visits from every day.

## Check the work

Run `flutter analyze` and `flutter test`. The host tests use SQLite through FFI (Linux hosts need libsqlite3). They cover file reopen, date boundaries, replay after a lost acknowledgment, backoff, validation, failed writes and the offline-to-online UI flow. Screenshots above are Flutter widget renders with sample input.

### Emulator checks

I tested the debug APK on a Pixel 9 Pro XL running Android 16. The demo uses the switch above. For the interruption tests I disabled the emulator's Wi-Fi and mobile data.

| Check | Observed result |
| --- | --- |
| Save offline and force-stop | The shop, outcome, note and pending status survived a cold start. |
| Queue eight visits across all four outcomes | Eight new rows, including one for three rapid Save taps on the same form. |
| Disconnect during sync, then force-stop during the next pass | Four of eight synced before disconnection, one more before force-stop and the final three on restart. Each visit had one receipt. |
| Long input | A 200-character shop name and a separate 1,000-character note matched the form contents in SQLite. |
| Compact display | The list scrolled in compact portrait and landscape with the Log visit button visible. |
| Midnight with the app open | The count changed from 12 to zero. All 12 visits and matching receipts remained in SQLite. |

## With more time

I would add Android WorkManager so retries can continue when the app is closed. Currently, pending work survives process exit and resumes on the next launch.
