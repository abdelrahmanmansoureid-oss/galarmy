# Galarmy — Location-Based Alarm App (iOS & Android)

Galarmy is a Flutter cross-platform alarm application that triggers ringing and vibration whenever you enter a customized GPS geofence zone, and requires completing customizable **Alarmy-style dismissal tasks** before the alarm shuts off.

## Features
- **Interactive Map Picker (OpenStreetMap)**: Search places by name/address, tap anywhere on the map, or lock onto your current GPS position with a live radius circle (`100 m` – `5 km`).
- **Background Location Radar**: Evaluates geofence entry in the background with recurring ("every time I arrive") or one-shot ("trigger once & turn off") modes, weekday schedules, and snooze tracking.
- **Alarm Engine**: Looping built-in alarm tones (`classic_alarm.wav`, `digital_pulse.wav`, `gentle_chime.wav`), gradual volume fade-in, strong vibration patterns, and full-screen intent notifications.
- **Customizable Dismissal Tasks (Missions)** — chain 1 or multiple tasks per alarm:
  1. **Math Problems**: Easy / Medium / Hard difficulty, 1–10 problems, custom numeric keypad.
  2. **Shake Phone**: Accelerometer-based shake counter (`10–100` shakes, `Light` / `Normal` / `Hard` sensitivity).
  3. **Typing / Quote Challenge**: Random wake-up quotes or custom user phrases, optional case-sensitivity, copy/paste disabled.
  4. **Memory Pattern Game**: `3×3` or `4×4` tile pattern recall (`1–5` rounds).

- **Custom Ringtones**: Upload any local audio file (`.mp3`, `.wav`, `.m4a`, `.aac`, `.ogg`, `.flac`) from your phone.
- **Themes & Languages**: Automatically matches your device's Light/Dark mode (overridable in Settings) and supports **English** and **العربية (Arabic RTL)**.
- **Google Account Backup**: Sign in with Google in Settings to back up and restore your alarms & settings in your private Google Drive `appDataFolder`.
  - *Note for Google Sign-In*: Register your Android package (`com.galarmy.galarmy`) + signing SHA-1 and iOS Bundle ID (`com.galarmy.galarmy`) in Google Cloud Console (enable **Google Drive API**) and add your iOS `GIDClientID` + reversed URL scheme to `ios/Runner/Info.plist` for production Google Sign-In.

## Setup Instructions

1. **Install Flutter SDK** (3.22+ / Dart 3.4+):
   - Windows: `winget install Google.Flutter` or follow https://docs.flutter.dev/get-started/install
   - Verify with `flutter doctor`

2. **Generate platform runner scaffolding** (keeps `lib/`, `assets/`, `test/`, `AndroidManifest.xml`, and `Info.plist`):
   ```bash
   flutter create --platforms=android,ios --org com.galarmy .
   ```
   > Note: When running `flutter create .`, review `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist` to make sure the background location, notification, motion, and foreground service permissions in this repo are preserved.

3. **Install dependencies & run tests**:
   ```bash
   flutter pub get
   flutter test
   ```

4. **Run on Android or iOS**:
   ```bash
   flutter run
   ```

## Platform Notes (iOS & Android)
- **Android**: Uses a foreground service (`location|mediaPlayback`) plus `USE_FULL_SCREEN_INTENT` so alarms ring reliably even with the screen locked. Disable battery optimization for the app on aggressive OEM skins (Xiaomi/Samsung/Huawei).
- **iOS**: Requires **Always Allow** location permission and **Time Sensitive / Critical Notifications** for reliable background alerts. Note that iOS restricts starting unprompted looping audio purely from a terminated state without a silent/audio background session or tapping the Time-Sensitive notification; building on a macOS host (or GitHub Actions `macos-latest`) is required for iOS deployment.

## iPhone Sideloading Without a Mac (GitHub Actions + Sideloadly / AltStore)
1. Create a GitHub repository and push this project:
   ```bash
   git remote add origin https://github.com/<your-username>/galarmy.git
   git push -u origin main
   ```
2. Open the **Actions** tab on GitHub and run **Build iOS (Unsigned IPA)** (`.github/workflows/ios-build.yml`).
3. Download the **`Galarmy-unsigned-ipa`** artifact and extract `Galarmy-unsigned.ipa`.
4. When you have a USB cable connected to your Windows PC:
   - Install **Sideloadly** (https://sideloadly.io) or **AltStore** (https://altstore.io).
   - Drag `Galarmy-unsigned.ipa` into Sideloadly (or open it in AltStore on your iPhone), sign in with your Apple ID, and install.
   - On your iPhone, go to **Settings → General → VPN & Device Management**, trust your Apple ID certificate, and launch **Galarmy**.
