# Pocket Pal

A free, open-source, offline-first spending companion for Android and iOS. Built for students in India, but usable by anyone. No account, ads, loans, Pay Later, or paid core features.

## Current status

This repository contains an **early development build**, not a public release. It has a Flutter Android/iOS project, a local SQLite ledger, expense and income entry, a monthly budget, expense editing with delete/undo, a Today view, optional post-purchase reflection with reason tags, local friend splits with equal/custom shares and settlements, monthly insights, and an interactive Pip studio. Import/export, themes, the full Pip personality system, a large sourced fact library, and curated offers are still in development. Do not rely on this build as your only copy of important financial records; backup and restore are not implemented yet.

The approved visual and motion prototypes are being translated into native app components. Pip now uses bundled vector layers from the approved Figma design, with study, pet, play, rest, income, and big-payment reactions. Cozy, Cheeky, and Focused personalities change Pip's dialogue and are stored locally. The animation is a work in progress and can be disabled by the operating system's reduced-motion setting.

## Run locally

1. Install [Flutter stable](https://docs.flutter.dev/install) and the Android or iOS development tools for your platform.
2. Run `flutter pub get`.
3. Run `flutter test`.
4. Run `flutter run` with a connected device or simulator.

The initial project was generated with Flutter 3.50.3. Android and iOS folders are committed, but neither signed release build has been produced yet.

## Data rules

- All records are local in SQLite. Amounts are integer paise, never floating point.
- Expenses and reflections have separate linked rows. Splits will reference their source transaction and use exact paise shares.
- The app does not ask for banking credentials, read SMS, or collect other apps' notifications.
- Theme import and export, data export and restore, and optional sync will be explicit user actions when implemented.

## Roadmap

1. Add split editing, group organization, and a fuller activity view.
2. Expand insights, theme tokens, Pip personalities and motion controls.
3. Add sourced offline facts, verified student deals, CSV import, backup and restore.
4. Test accessibility, performance, migrations, and release builds on real Android and iOS devices.

GitHub Actions compiles a **debug APK artifact** for development testing. A signed release APK will be provided as a GitHub release asset when Android testing is complete. iOS distribution requires a separate Apple-supported route; an APK cannot install on iPhone.

## Contributing

Issues and pull requests are welcome. Please describe user-visible behaviour, test data changes, and avoid adding trackers, ads, loan offers, or mandatory online services. A contribution guide and issue templates will follow before public launch.

## License

MIT. See [LICENSE](LICENSE).
