# Pocket Pal build status

Updated 29 December 2026. This is a development build, not a public release.

| Area | In the repository now | Next release gate |
| --- | --- | --- |
| Spending | Offline SQLite expenses and income, past dates, edits, delete/undo, monthly and category budgets, Today and Insights | Measure capture time and check totals on real Android and iPhone devices |
| Capture | Manual entry, repeat purchase, explicit paste, Android plain-text share, CSV import | Test share handoff from real UPI apps; inspect CSV with a large fictional ledger |
| Reflection | Worth/neutral/regret ratings, reason tags, repeat trigger insights and one-tap rating badges | Check tone and clarity with student testers |
| Friends | Unlimited local equal/custom splits, reusable groups, balances and settlements | Test large groups and edited bills on devices |
| Goals | Manual targets and saved progress, Sticker Zine Today preview | Check accessibility and backup/restore on devices |
| Pip | Layered vector character, seven scenes, three personalities, five fact topics and 257 offline cards | Compare motion on low-end phones; curate more distinct sourced cards toward the 500–600 target |
| Design | Eleven presets, Sticker Zine motion and widgets, custom color/size/spacing/motion tokens and offline theme JSON | Review real-device typography, reduced motion and frame smoothness |
| Student Perks | Twelve offline catalog links with checked dates and no affiliate redirects | Recheck links and eligibility before public launch |
| Data portability | JSON backup/restore v4, report CSV, guarded CSV import | Exercise upgrade, backup and restore on physical Android and iOS devices |
| Android release | CI debug APK and release-signing configuration | Owner creates private keystore, tests signed upgrade, then publishes a GitHub Release |
| iOS release | CI simulator compile | Owner signs on an iPhone and chooses TestFlight or App Store distribution |

## What to test next

1. Run [the phone test script](PHONE_TEST.md) with fictional data on one low-end Android phone and one iPhone. Record missed taps, clipped text, and animation stutter.
2. Export a backup, upgrade to another signed build, and restore only if needed. Verify splits, limits, goals, ratings and Pip preferences.
3. Recheck [Student Perks sources](DEAL_SOURCES.md), then finish [Android signing and iOS distribution](RELEASE.md).

No bank connection, SMS read, notification monitoring, pay-later offer, personal-loan offer, account, subscription or paid feature is planned for the first public release. The app remains free for users.
