# Badel on iPhone (App Store) — build guide

This is everything needed to build and publish Badel for iOS. The Android app
is already on Google Play as `com.badel.app`.

## What you need

- A **Mac** with **Xcode** (latest) and CocoaPods (`sudo gem install cocoapods`).
- **Flutter 3.50.1** (Dart 3.14). Check with `flutter --version`.
- An **Apple Developer account** ($99 a year) to sign the app and publish it.

## The app

| | |
|---|---|
| Name on the home screen | Badel |
| Bundle ID | `com.badel.app` (same as Android) |
| Version | 1.0.1 (build 2), from `pubspec.yaml` |
| Minimum iOS | 15.0 |
| Languages | English and Arabic (RTL) |
| Backend | Self-hosted Supabase on adham-srv2: `https://badel-api.adham.no` |
| Privacy policy | https://abood-aldeek.github.io/badel/privacy.html |
| Delete account page | https://abood-aldeek.github.io/badel/delete-account.html |

The photo and camera permission texts are already in `ios/Runner/Info.plist`.
The app icon and splash screen for iOS are generated from `assets/icon/`.

## keys.json (not in git)

The app reads its server settings from `keys.json` in the project root. It is
kept out of git on purpose. Abood sends it to you privately. It looks like this:

```json
{
  "SUPABASE_URL": "https://badel-api.adham.no",
  "SUPABASE_ANON_KEY": "<the anon key from the server's .env>"
}
```

The anon key is the same `ANON_KEY` that is in `~/projects/badel-supabase/.env`
on adham-srv2, so you can also copy it from there.

The app also reads the server address from `server.json` in this repo when it
starts. To move the server later, change that file. No new build is needed.

## Build steps

```bash
git clone https://github.com/Abood-ALdeek/badel.git
cd badel
# put keys.json in this folder
flutter pub get
cd ios && pod install && cd ..
flutter build ipa --release
```

Then in Xcode (`open ios/Runner.xcworkspace`): set **Signing & Capabilities →
Team** to your Apple team before building, or the build will fail to sign.

`flutter build ipa` produces `build/ios/ipa/*.ipa`. Upload it with the
**Transporter** app or from Xcode (**Product → Archive → Distribute App**).

To test on an iPhone first: plug it in and run `flutter run --release`.

## App Store Connect

- Create the app with bundle ID `com.badel.app`.
- Category: Shopping. For the age rating, answer the same way as on Google
  Play: users post content and chat, and the app has report and block tools.
- App Review needs a test account: email `abood.aldeek0+review@gmail.com`
  (ask Abood for the password).
- Apple requires an in-app way to delete the account. Badel has it on the
  Profile screen → Delete account.
- Screenshots: `store/shot-1.png` … `shot-7.png` are Android size; Apple needs
  6.7" iPhone screenshots (1290 × 2796), so take new ones on an iPhone or the
  simulator.
