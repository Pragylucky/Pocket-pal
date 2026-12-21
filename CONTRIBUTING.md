# Contributing to Pocket Pal

Pocket Pal is free and open source. Contributions should help people understand and manage their own spending without ads, loans, Pay Later prompts, mandatory accounts, or hidden data collection.

## Before opening a pull request

1. Open an issue for a new feature or a data format change so the behavior can be reviewed first. Small fixes can go straight to a pull request.
2. Keep financial amounts in integer paise. Add migrations for schema changes and make import failures leave existing data intact.
3. Run `flutter analyze` and `flutter test`. For UI changes, include Android and iOS screenshots or a short recording, plus reduced-motion behavior.
4. Describe what changed, why, how it was tested, and any device or platform you could not test.

## Design and content rules

- Pip and the built-in themes must use original art and names. Do not submit copyrighted franchise characters, brand art, or copied animation assets.
- Keep custom themes in the validated JSON format. A theme file must never contain transactions or personal data.
- Student deals need a direct source URL, an India eligibility check, a checked date, and clear expiry or recheck behavior. Avoid affiliate redirects and unverified savings claims.
- Facts need a credible source and an ID so the app can avoid repeating them in a cycle.
- Do not include real bank statements, UPI messages, phone numbers, or personal financial details in issues, tests, screenshots, or commits. Use synthetic examples.

## Working locally

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

The repository builds an Android debug APK and an unsigned iOS simulator app in GitHub Actions. Publishing a signed Android release or distributing a physical-device iOS build is a separate release step.
