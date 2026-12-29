# Pocket Pal

A free, open-source, offline-first spending companion for Android and iOS. Built for students in India, but usable by anyone. No account, ads, loans, Pay Later, or paid core features.

**Created and directed by [@Pragylucky](https://github.com/Pragylucky).** The product vision, student-first requirements, Pip's personality, and visual direction come from Pragylucky. Implementation is being developed collaboratively with Codex. See [CONTRIBUTORS.md](CONTRIBUTORS.md) for credits.

## Current status

This repository contains an **early development build**, not a public release. It has a Flutter Android/iOS project, a local SQLite ledger, expense and income entry, a monthly budget and category limits, manual savings goals, expense editing with delete/undo, a Today view, optional post-purchase reflection with reason tags, local friend splits with equal/custom shares, editing and settlements, monthly insights, an interactive Pip studio, a first theme studio, manual ledger backup/restore, and an initial sourced Student Perks catalog. Pip has 257 [offline facts](docs/FACT_SOURCES.md) across five selectable topics that shuffle without repeating within the chosen topics across visits. More character reactions and facts are in development. Make a backup before testing with important financial records; backup/restore has not yet been exercised on physical Android and iOS devices.

The approved visual and motion prototypes are being translated into native app components. Pip now uses bundled vector layers from the approved Figma design, with study, pet, play, rest, income, ordinary-payment, and big-payment reactions. Pip's face and coin also appear in the Android and iOS launcher icon. Expense reactions play after reflection closes. Cozy, Cheeky, and Focused personalities change Pip's dialogue and are stored locally. The animation is a work in progress and can be disabled by the operating system's reduced-motion setting.

Follow the [phone test guide](docs/PHONE_TEST.md) for a sample ledger with expected balances.
See [build status and remaining release gates](docs/STATUS.md) for a current feature matrix.

## Run locally

1. Install [Flutter stable](https://docs.flutter.dev/install) and the Android or iOS development tools for your platform.
2. Run `flutter pub get`.
3. Run `flutter test`.
4. Run `flutter run` with a connected device or simulator.

The initial project was generated with Flutter 3.50.3. Android and iOS folders are committed, but neither signed release build has been produced yet.

## Data rules

Read [Privacy and local data](PRIVACY.md) before using real records.

- All records are local in SQLite. Amounts are integer paise, never floating point.
- Expenses and reflections have separate linked rows. Splits reference their source transaction and use exact paise shares.
- The app does not ask for banking credentials, read SMS, or collect other apps' notifications. Android text sharing runs only when you explicitly choose Pocket Pal in a share sheet.
- Theme JSON and ledger backup files are imported/exported only by explicit user action. Optional sync will also require explicit action when implemented.

## Everyday use

- On Today, tap Pip to visit the studio. The daily allowance divides your remaining monthly budget by the days left, including today.
- Tap a recent purchase’s rating badge to reflect or change how it felt; the entry menu still has the same action.
- In Pip studio, turn off **Show Pip on Today** for a quieter home screen. The top-bar Pip button stays available.
- Tap the replay arrow beside **Add expense** to review and repeat a recent individual purchase. Saving creates a new entry.
- The expense sheet defaults to today. Tap the date button to log an earlier purchase or correct an entry’s date.
- New individual expenses reuse the category and payment method from your most recent individual purchase. You can change either before saving.
- Sticker Zine uses an on-screen amount pad for expenses, income and budgets. Tap digits, decimal or backspace; its expense button shows the current category and payment method. Scroll below it to change those defaults, the date or the note before saving. Other themes use the device keyboard.
- Copy payment text, then tap the paste icon by the expense amount to choose a detected rupee amount. Review the entry and save; no raw copied text is stored.
- On Android, you can also use another app’s **Share → Pocket Pal** action for plain text containing a labelled rupee amount. Pocket Pal asks you to choose the amount, opens an editable expense form, and saves only after you confirm. iOS currently uses the manual and paste flow; no iOS share extension is included yet.
- Money in also defaults to today and can be logged or corrected for an earlier date.
- Open **All activity** to search notes, categories, payment methods and reason tags. Filter by income, expenses, splits or regret. Use the entry menu to correct income or rate a purchase.
- Filter activity by month. Insights show each month's spending, income, budget progress, a comparison with the previous month and spending totals by reflection rating.
- In Insights, set, edit or remove the budget for the displayed month independently of other months.
- In Insights, open **Set category limits** to plan a separate amount for each spending category in the displayed month. Limits are optional and do not alter the overall monthly budget. The progress uses only your personal share of a split bill.
- Repeat regret triggers combine the selected month with its preceding two months and show the actual personal spending for reasons tagged on at least two regretted purchases.
- Under **Splits**, add friends, create a group and tap it to start a shared bill. Groups are reusable lists. Editing or removing one keeps existing bills and per-friend balances intact.
- Shared bills can be logged and corrected for earlier dates. Updating a bill date changes the month used in spending totals and preserves its outstanding shares.
- View or copy a bill's original per-person breakdown from its menu. Split and settlement history loads in batches, with older entries available on demand.

## Backups

Tap **Backup & CSV** on Today to save or restore a JSON file. The file includes transactions, reflections, split balances, monthly and category budgets, savings goals, friends, groups, and settings. Restore shows a count preview and replaces the current local data only after confirmation. Import runs inside a SQLite transaction, so a failed validation or constraint check keeps the existing database. Backups are plain JSON and **not encrypted**; store them privately. This build exports version 4 backups up to 20 MB and accepts versions 1, 2 and 3. Version 1 has no saved groups, versions 1 and 2 have no category limits, and versions 1–3 have no savings goals. Older builds cannot import version 4.

## CSV import

Open **Backup & CSV → Import CSV** to preview a UTF-8 file before adding rows. Use the [example template](docs/pocket-pal-example.csv). Files support up to 5,000 entries and 1 MB. Use one line per entry with a local calendar date, a positive amount in rupees and a method of UPI, Cash, Card or Other. Leave income categories empty. For expenses use food, mess, travel, study, hostel, fees, shopping, bills or other.

The preview skips matching date, kind, amount, category, method and note combinations within the file or in active individual entries. Give separate purchases distinct notes if they would otherwise match. CSV import adds individual entries only. Use JSON backups for splits, ratings and settings.

The spending report CSV includes personal expenses, income, split shares and reflections. Use it for spreadsheet analysis; its columns differ from the import template. It excludes settlements and removed entries. Use JSON to restore your complete ledger.

## Student Perks

The catalog has twelve links across food, travel, fashion, tech, and subscriptions. It is bundled offline, stores source and checked dates in SQLite, and marks entries older than 90 days for review. In Insights, browse available offers for a spending category. Opening a source page is optional and requires internet. See [the source register](docs/DEAL_SOURCES.md). There are no affiliate links or precise savings claims in the app.

## Savings goals

Savings goals have manually entered targets and progress. They do not move money or alter spending totals. Sticker Zine shows the first goal on Today; other themes link to Goals from Today.

## Themes

Theme Studio includes eleven original presets, a visual palette editor, controls for font size, corner radius, spacing density, and motion intensity, and offline JSON import/export through the device file picker. Sticker Zine adds bold ink outlines, hard offset shadows, a dotted lilac canvas, a yellow budget card, tactile quick-stat tiles, an amount pad, an animated last-seven-days spending chart, category-limit meters, and a tappable money jar showing the percentage of budget left. The stats, chart and meters use personal spending, including only your share of split bills. Tap a day to see its total or a meter to edit limits. The jar has two moving liquid layers and bubbles; purchases and income trigger coin bursts, a header ticker scrolls, and main buttons press into their shadows. These animations respect reduced motion and the theme's motion setting. Its [Bricolage Grotesque font](https://github.com/google/fonts/tree/main/ofl/bricolagegrotesque) is bundled offline under the [SIL Open Font License](assets/fonts/OFL.txt). Theme JSON contains only appearance tokens and never includes ledger data. Font sizing combines the selected theme with the device's accessibility setting; customized corners and spacing reach the Today, Activity, Insights and Perks screens. Pip’s stage background, floor, speech bubble and action buttons also follow the active theme. Some individual character illustration colors stay fixed. Theme files are limited to 8 KB, use schema version 1, and reject missing or unknown fields, malformed colors, out-of-range values, and low-contrast text. New theme files may include an optional `visualStyle` token (`standard` or `sticker`); older files without it still import as standard themes.

```json
{
  "schemaVersion": 1,
  "name": "My theme",
  "tokens": {
    "colors": {
      "background": "#FAF6F2",
      "surface": "#FFFFFF",
      "ink": "#30263E",
      "accent": "#7051B5",
      "soft": "#EDE4FA",
      "muted": "#766D7C"
    },
    "fontScale": 1.0,
    "cornerRadius": 24.0,
    "spacingDensity": 1.0,
    "motionScale": 1.0
  }
}
```

## Roadmap

1. Test saved groups and activity search with large ledgers on physical devices.
2. Expand insights, theme tokens, Pip personalities and motion controls.
3. Add sourced offline facts, verified student deals and more import formats.
4. Test accessibility, performance, migrations, and release builds on real Android and iOS devices.

GitHub Actions compiles a **debug APK artifact** for development testing. Android release builds now require the owner’s private signing key; see the [release checklist](docs/RELEASE.md). A signed release APK will be provided as a GitHub release asset when Android testing is complete. iOS distribution requires a separate Apple-supported route; an APK cannot install on iPhone.

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for testing, privacy, design, and content rules.

## License

MIT. See [LICENSE](LICENSE).
