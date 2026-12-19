# Memory Architect – Release guide

Offline isometric memory puzzle (Flutter 3.47 + Flame 1.38). No ads, no login,
no analytics, no network, no in-app purchases.

| | Android | iOS |
|---|---|---|
| ID | `com.memorypuzzle.architectbuild.memorygame` | same |
| Version | `version:` in `pubspec.yaml` (1.0.0+1) | same |
| Target / min | Flutter defaults (`flutter.targetSdkVersion` / `minSdkVersion`) | iOS 15.0+ |
| Orientation | portrait | portrait (iPad: full screen) |

## Project layout

```
lib/
  main.dart, app/ (app, routes, theme)
  models/                      level, object (pieces), player progress
  game/systems/                rules and scoring (pure Dart)
  game/levels/                 level loading
  game/memory_architect_game.dart  Flame game; components/ draws board and objects
  screens/                     splash, home, worlds, levels, gameplay, free build, trophies, settings, credits
  services/                    local_storage_service, audio_service
  legal/legal_content.dart     privacy policy / terms text shown in the app
  widgets/common.dart
assets/levels/world1..5.json   100 levels
assets/audio/                  synthesised sounds + music
tool/                          generators for levels, audio, icons, store art, legal pages
```

Regenerate content (optional): `dart run tool/generate_levels.dart`,
`dart run tool/generate_audio.dart`.

## Tests

```bash
flutter analyze
flutter test
```

`test/levels_test.dart` checks all 100 levels, `test/rules_test.dart` the
scoring rules, `test/app_test.dart` plays level 1, opens every screen and
checks the build panel and hint sheet fit a 360×640 phone.

## Android (Google Play)

1. Upload keystore: `android/app/upload-keystore.jks` (alias `upload`), read
   through `android/key.properties`. Both are git-ignored. Back them up with
   the passwords somewhere safe (password manager / offline drive). Losing them
   means you cannot update the app unless Play App Signing resets the upload key.
2. Bump `version:` in `pubspec.yaml` (the build number must grow every upload).
3. Build:
   ```bash
   flutter build appbundle --release
   ```
   Output: `build/app/outputs/bundle/release/app-release.aab` (Play needs the AAB).
   `flutter build apk --release` gives an installable APK for testing.
   Without `key.properties` the build is debug-signed and Play rejects it.
4. Play Console: create app → upload the AAB to Internal testing first →
   enrol in Play App Signing.

## iOS (App Store Connect)

1. `open ios/Runner.xcworkspace` → Runner target → Signing & Capabilities →
   choose your Team.
2. Create the app in App Store Connect with the same bundle ID.
3. ```bash
   flutter build ipa --release
   ```
   or Xcode: Product → Archive → Distribute App → App Store Connect.
4. Pick the build, fill metadata from `store/STORE_LISTING.md`, set
   availability to all territories except China mainland, submit.

## Store assets (`store/`)

- `STORE_LISTING.md` – names, descriptions, keywords, categories, age rating,
  privacy answers, availability.
- `ios/screenshots/iphone_6.9`, `ios/screenshots/ipad_13`,
  `android/screenshots/phone`, `android/screenshots/tablet_10` – 8 captioned shots each.
- `android/feature_graphic_1024x500.png`, `android/icon_512.png`, `ios/app_store_icon_1024.png`.
- `legal/privacy_policy.pdf|html` – same text as the app.

Regenerate:

```bash
flutter test tool/render_icon.dart && python3 tool/make_icons.py
flutter test tool/capture_shots.dart
python3 tool/make_store_art.py
dart run tool/make_legal.dart
```

## Privacy / permissions audit

- Android release manifest: no `uses-permission` entries; `allowBackup=false`,
  so progress is not copied to cloud backup.
- iOS Info.plist: no usage-description keys, no tracking,
  `ITSAppUsesNonExemptEncryption = false`.
- Dependencies: flame, audioplayers, shared_preferences – none collect data.
- Data stored on the device only (SharedPreferences / UserDefaults).
- App Store privacy label: **Data Not Collected**. Play Data safety: **No data
  collected or shared**.

## Pre-submission checklist

- [ ] Developer name (Credits says "The Memory Architect team")
- [ ] Host the privacy policy and paste its URL in both consoles
- [ ] Support URL / email
- [ ] Test on a real Android phone and a real iPhone (sound, haptics, backgrounding)
- [ ] Play: Data safety, content rating, target audience, Internal test track
- [ ] App Store: privacy label, export compliance (No), exclude China mainland
- [ ] Back up the upload keystore and its password
