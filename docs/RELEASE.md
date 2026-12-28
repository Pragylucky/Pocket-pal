# Pocket Pal release checklist

The GitHub Actions artifact is a **debug APK for testers**. A public Android APK needs a private release signing key. Do not upload a debug build as a release. The Android build now refuses to make a release without `android/key.properties`.

## Android signing and build

1. The project owner creates a keystore on a trusted computer. Follow [Flutter's Android signing guide](https://docs.flutter.dev/deployment/android#sign-the-app). Keep the keystore and passwords outside Git, with a secure backup. Losing this key can prevent users from installing future GitHub APK updates over an existing install.
2. Create `android/key.properties` locally. It is Git ignored. Use an absolute `storeFile` path:

   ```properties
   storePassword=YOUR_PRIVATE_PASSWORD
   keyPassword=YOUR_PRIVATE_PASSWORD
   keyAlias=YOUR_KEY_ALIAS
   storeFile=/absolute/private/path/pocket-pal-release.jks
   ```

3. Set a release version and build number in `pubspec.yaml`, then run `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build apk --release`. The APK is at `build/app/outputs/flutter-apk/app-release.apk`.
4. Inspect the signer certificate fingerprint with Android's `apksigner verify --print-certs` and keep a private record of it. Install the signed APK on a test phone, then install the next signed build **over** it. Confirm the ledger and backup still open. A debug APK may have a different signer; export a JSON backup before switching installation tracks.
5. Publish the tested, signed APK as a GitHub Release asset with the version, commit, fingerprint, minimum Android version, and SHA-256 checksum. Treat that release asset as the official download; the seven-day Actions artifact is only for development testing.

The keystore, `key.properties`, backup files, exported CSV, screenshots of real ledgers, and passwords must stay out of the public repository and release assets.

## iOS

The repository's CI only checks an **unsigned iOS simulator compile**. It does not produce an installable iPhone app. iPhone testing and distribution need Xcode signing on macOS and an Apple-supported distribution route. The [Flutter iOS release guide](https://docs.flutter.dev/deployment/ios) covers TestFlight and App Store submission. An Android APK cannot install on iOS.

## Before a public release

- Complete [phone tests](PHONE_TEST.md) on real Android and iOS devices, including offline use, backup/restore, large ledgers, accessibility, Sticker Zine motion, and upgrades between builds.
- Review the Pip launcher icon at phone size and prepare store listing screenshots with fictional data.
- Review the bundled deal links and their checked dates in [the deal register](DEAL_SOURCES.md).
- Confirm `PRIVACY.md`, app version, release notes, signed artifact, checksum and source commit match.
