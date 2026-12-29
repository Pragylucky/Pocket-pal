<p align="center"><img src="docs/media/hero.svg" alt="Pocket Pal — spend with intention, keep it cute" width="100%"></p>

<p align="center">
  <a href="https://github.com/Pragylucky/Pocket-pal/actions/workflows/verify.yml"><img src="https://github.com/Pragylucky/Pocket-pal/actions/workflows/verify.yml/badge.svg" alt="Android and iOS checks"></a>
  <img src="https://img.shields.io/badge/price-free%20forever-ffe65b?labelColor=251630" alt="Free forever">
  <img src="https://img.shields.io/badge/data-offline%20first-c6b5ff?labelColor=251630" alt="Offline first">
  <img src="https://img.shields.io/badge/platform-Android%20%2B%20iOS-77e3b2?labelColor=251630" alt="Android and iOS">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-f98cc5?labelColor=251630" alt="MIT license"></a>
</p>

<p align="center"><a href="#try-it-on-your-phone">Try the app</a> · <a href="#take-a-look">See the screens</a> · <a href="#meet-pip">Meet Pip</a> · <a href="#choose-your-vibe">Choose a vibe</a> · <a href="#build-it-yourself">Build it yourself</a></p>

**Pocket Pal** is an open source spending companion built for Indian students and anyone who wants to know where their money went *and how it felt*. Log a purchase, rate it Worth it / Neutral / Regret, split a bill, and let Pip react. Your ledger stays on your device. No account, ads, loans, Pay Later, or charges.

> [!IMPORTANT]
> This is a **development build for testing**, not a finished public release. Use fictional data until you have tested backup and restore on your own phone. [What is finished and what still needs testing →](docs/STATUS.md)

## Take a look

<table><tr>
  <td align="center"><img src="docs/media/sticker-zine-today.png" alt="Sticker Zine Today with budget jar" width="260"><br><b>The everyday view</b></td>
  <td align="center"><img src="docs/media/sticker-zine-insights.png" alt="Seven day chart and category limits" width="260"><br><b>Spending with context</b></td>
  <td align="center"><img src="docs/media/sticker-zine-goals.png" alt="Savings goal and recent spending" width="260"><br><b>Goals and reflection</b></td>
</tr></table>

The screenshots use fictional amounts. Sticker Zine's jar, chart, buttons, and expense amount pad animate in the app and respect reduced motion.

## Meet Pip

<p align="center"><img src="docs/media/pip-motion-reference.gif" alt="Animated design reference showing Pip studying, celebrating income, and reacting to a big bill" width="350"></p>

Pip studies with a laptop and books, rolls its eyes, asks for quiet, celebrates money coming in, and topples over a big bill. Pet, Play, Rest, and ordinary purchase scenes are also in the app. Choose **Cozy**, **Cheeky**, or **Focused** dialogue, then shuffle through **257 offline facts** across five selectable topics. The GIF is the approved **motion reference**; the app renders Pip with native animated vector layers, not this GIF. [Fact sources →](docs/FACT_SOURCES.md)

<details><summary><b>What happens when I tap Pip?</b></summary>

Open Pip Studio from Today. Tap **Pet**, **Study**, **Play**, **Rest**, **Money in**, **Paid**, or **Big bill** to replay a scene. An expense or income can also trigger a short reaction on Today. Turn off Pip on Today in the studio if you prefer a quieter home. System reduced motion and the theme motion setting stop continuous animation.

</details>

## Choose your vibe

There are **11 built in themes**, including quiet options and the bold Sticker Zine. Change color tokens, font scale, corners, spacing, and motion; import or export a validated theme JSON file offline.

<details><summary><b>Open the theme drawer ✦</b></summary>

<table>
  <tr><td align="center"><img src="docs/media/pocket-classic.png" alt="Pocket Classic theme" width="220"><br>Pocket Classic</td><td align="center"><img src="docs/media/moonlit-academy.png" alt="Moonlit Academy theme" width="220"><br>Moonlit Academy</td><td align="center"><img src="docs/media/candy-cloud.png" alt="Candy Cloud theme" width="220"><br>Candy Cloud</td></tr>
  <tr><td align="center"><img src="docs/media/night-library.png" alt="Night Library theme" width="220"><br>Night Library</td><td align="center"><img src="docs/media/plain-clear.png" alt="Plain and Clear theme" width="220"><br>Plain &amp; Clear</td><td align="center"><img src="docs/media/ink-pop.png" alt="Ink Pop theme" width="220"><br>Ink Pop</td></tr>
</table>

Theme files contain appearance settings only. [Token format and import rules →](docs/USAGE.md#themes)

</details>

## What you can do today

| Tap into | What is there |
| --- | --- |
| **Capture** | Expense and income entry, UPI/card/cash categories, repeat purchase, explicit paste, Android text share, CSV import |
| **Reflect** | Worth it / Neutral / Regret with reason tags and repeat trigger insights |
| **Plan** | Monthly budget, category limits, daily allowance, manual savings goals |
| **Split** | Unlimited local friend splits, groups, equal/custom shares, settlements |
| **Explore** | Monthly insights and a sourced offline student perks catalog |
| **Keep your data** | SQLite on device, JSON backup/restore, spending report CSV |

<details><summary><b>Privacy and policy choices</b></summary>

Pocket Pal does **not** read SMS, monitor other apps' notifications, ask for banking credentials, or connect to bank accounts. Android sharing starts only when you choose Pocket Pal in a share sheet; you review the amount before saving. There is no iOS share extension yet. Backups are plain JSON and **not encrypted**. [Read the privacy notes →](PRIVACY.md)

</details>

## Try it on your phone

### Android

1. Open the [latest Android build run](https://github.com/Pragylucky/Pocket-pal/actions/workflows/verify.yml?query=branch%3Amain) and choose a run with a green check.
2. Download its **pocket-pal-debug-apk** artifact, unzip it, and install `app-debug.apk` on your Android phone. GitHub artifacts expire after **7 days**; choose the newest successful run.
3. Follow the [phone test script](docs/PHONE_TEST.md) with fictional data. A debug APK is for testing; signed public releases will be published separately.

If Android refuses to update a previous debug build, **export your backup before uninstalling**. Debug builds from different machines may have different signing keys.

### iPhone

The repository's CI verifies an **iOS simulator build**. To test on a physical iPhone, use a Mac with Xcode and your own Apple signing setup, then run the Flutter project on that device. There is no installable iPhone build or TestFlight link yet. [Release steps →](docs/RELEASE.md)

## Build it yourself

Use Flutter **3.50.3** (the version used in CI), Android development tools for Android, and Xcode on a Mac for iOS.

```sh
flutter pub get
flutter test
flutter run
```

The full setup, backup, CSV, and theme details are in the [usage guide](docs/USAGE.md). The [build status](docs/STATUS.md) lists the remaining physical device and release checks.

## Make it better

Created and directed by **[@Pragylucky](https://github.com/Pragylucky)**: the product vision, student needs, Pip, and visual direction. Built collaboratively with Codex. [Credits →](CONTRIBUTORS.md)

Issues and pull requests are welcome for bugs, accessibility, motion polish, themes, and sourced student perks. Read [CONTRIBUTING.md](CONTRIBUTING.md) before sending a PR. This project is [MIT licensed](LICENSE) and the core tracker will stay free for everyone.
