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

The repository's CI only checks an **unsigned iOS simulator compile**. It does not produce an installable iPhone app. An Android APK cannot install on iOS.

- A free Apple developer account can sign an app for testing on your own iPhone through Xcode. Apple says its Personal Team provisioning profile expires after seven days, so this is not a lasting public download route. See [Apple's account guide](https://developer.apple.com/help/account/basics/about-your-developer-account).
- For external iPhone testers, use [TestFlight](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/) after joining the Apple Developer Program and signing a build. TestFlight builds expire after 90 days, and the first external build may require review. It is a beta path, not a permanent launch.
- For broad, lasting iPhone distribution, submit a free app to the App Store. [Apple lists Developer Program membership at US$99 per year](https://developer.apple.com/programs/). This is a developer distribution cost; Pocket Pal remains free to users. [Accredited educational institutions may qualify for a fee waiver](https://developer.apple.com/help/account/membership/program-enrollment/); an individual student's education plan is not itself a waiver.
- The [Flutter iOS release guide](https://docs.flutter.dev/deployment/ios) covers signing and submission. The owner must choose the signing team and distribution account; neither is in this repository.

To test on your own iPhone before joining the paid program, follow [Flutter's iOS device setup](https://docs.flutter.dev/platform-integration/ios/setup): install Xcode and CocoaPods, connect and trust the phone, enable Developer Mode, then open `ios/Runner.xcworkspace`. In Runner's **Signing & Capabilities**, select your Personal Team and keep automatic signing enabled. Run `flutter devices`, then `flutter run -d <device_id>`. If Xcode says the bundle identifier is unavailable to your team, choose a unique identifier for this local test build; record it before making backups or installing later builds.

## Before a public release

- Complete [phone tests](PHONE_TEST.md) on real Android and iOS devices, including offline use, backup/restore, large ledgers, accessibility, Sticker Zine motion, and upgrades between builds.
- Review the Pip launcher icon at phone size and prepare store listing screenshots with fictional data.
- Review the bundled deal links and their checked dates in [the deal register](DEAL_SOURCES.md).
- Confirm `PRIVACY.md`, app version, release notes, signed artifact, checksum and source commit match.
