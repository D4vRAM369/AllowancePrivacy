<p align="center"><img src="assets/branding/logo-256.png" width="128" alt="Allowance Privacy icon"></p>

<h1 align="center">Allowance Privacy</h1>

<p align="center"><b>English</b> · <a href="README-ES.md">Español</a></p>

<p align="center">
  <a href="https://github.com/D4vRAM369/AllowancePrivacy/releases/latest"><img src="https://img.shields.io/github/v/release/D4vRAM369/AllowancePrivacy?label=release&color=355CA8" alt="Latest release"></a>
  <a href="https://github.com/D4vRAM369/AllowancePrivacy/releases"><img src="https://img.shields.io/github/downloads/D4vRAM369/AllowancePrivacy/total?label=downloads&color=355CA8" alt="Downloads"></a>
  <a href="https://github.com/D4vRAM369/AllowancePrivacy/releases/latest"><img src="https://img.shields.io/badge/Android-4.4%2B-3DDC84?logo=android&logoColor=white" alt="Android 4.4+"></a>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.19.6-02569B?logo=flutter&logoColor=white" alt="Flutter 3.19.6"></a>
  <a href="PRIVACY.md"><img src="https://img.shields.io/badge/Internet-no_permission-2E7D32" alt="No Internet permission"></a>
  <a href="#backups-and-export"><img src="https://img.shields.io/badge/backups-AES--256--GCM_%2B_Argon2id-6A1B9A" alt="Backups: AES-256-GCM + Argon2id"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-blue" alt="License GPL-3.0"></a>
</p>

Privacy-focused Android fork of [Allowance](https://github.com/jameskokoska/Allowance), built to protect your financial information. It installs alongside the original app (`dev.d4vram.allowanceenhanced`) and keeps all of its budgeting features. Origin, changes and license: [FORK_NOTICE.md](FORK_NOTICE.md) (GPL-3.0).

**Fork created and maintained by [D4vRAM369](https://github.com/D4vRAM369)**, building on the original work of [James Kokoska](https://github.com/jameskokoska) and the Allowance contributors. Contact: [d4vram369@proton.me](mailto:d4vram369@proton.me) · [Telegram](https://t.me/D4vRAM369).

[![Buy Me a Coffee](https://img.buymeacoffee.com/button-api/?text=Buy%20me%20a%20coffee&emoji=☕&slug=D4vRAM369&button_colour=5F7FFF&font_colour=ffffff&font_family=Inter&outline_colour=000000&coffee_colour=FFDD00)](https://www.buymeacoffee.com/D4vRAM369)

If you like the base app, please support the original author too: [ko-fi.com/dapperappdeveloper](https://ko-fi.com/dapperappdeveloper).

## Download

Signed APK on the [Releases](https://github.com/D4vRAM369/AllowancePrivacy/releases) page. Each release lists the certificate and APK SHA-256 fingerprints so you can verify them.

**When updating** from 0.2.0, install the APK over the old one without uninstalling, and back up first: the database format changes and you cannot go back and keep your data.

## What it adds

### Privacy

- **App lock:** 6–8 digit PIN (only an Argon2id hash is stored), system fingerprint and auto-lock when you leave (immediate, 30 s, 1 min or 5 min). Growing wait after 5 failed attempts.
- **Hide amounts:** eye toggle on the home screen and a setting to show `••••` on open.
- **Protected screen:** hidden recent-apps thumbnail (Android 13+, on by default) and optional screenshot blocking.
- **No network:** the release build has no `INTERNET` permission and no telemetry. Inherited purchases, reviews and promotions were removed.

### Transactions

- **Voice notes:** one per transaction, up to one minute, with pause and a seek bar (Android 6+). Encrypted, and never stored as an audio file. They save themselves at the one-minute limit.
- **Upcoming payments:** deducted on the day they are due, with the committed amount in view until then.
- **Subscriptions:** weekly, monthly or yearly, with category, icon and automatic charges.
- **Editing:** description, date and time of each transaction.

### Backups and export

| Format | Protection | Contents |
|---|---|---|
| Full backup | AES-256-GCM + Argon2id | Budget, transactions, voice notes, subscriptions and basic settings (currency, language, light or dark mode and haptics) |
| AutoBackup | Always encrypted | Same, in the folder you choose |
| Unencrypted backup | None | Same, without voice notes |
| CSV in a ZIP | AES-256, 7-Zip compatible | Transactions only |
| CSV | None | Transactions only |

The backup password can have a hint and generates a **recovery code**, shown only once. The ZIP protects its password less than the full backup does: use a different one. No backup stores the PIN or the reminders, and everything stays out of Android cloud backup.

**Where to find it:** tap a transaction to add a voice note or change its date. The rest is in Settings → *Suscripciones* (subscriptions), *Privacidad y seguridad* (privacy and security), *Copias y datos* (backups and data) and *Novedades* (what's new). The fork's own screens are in Spanish for now; the What's new panel is also in English.

Changes by version: [CHANGELOG.md](CHANGELOG.md). Privacy policy: [PRIVACY.md](PRIVACY.md).

## Why not Cashew?

The same developer has a much more polished and complete app called [Cashew](https://github.com/jameskokoska/Cashew). It's an amazing app that I've paid a monthly subscription for and recommend, but I like Allowance's minimalism; I just missed privacy options in it.

## Known limits

- Except for voice notes, the local database is not encrypted: the lock protects against someone holding your unlocked phone, not against a rooted device.
- If you forget the PIN and fingerprint is off, there is no recovery: only your backups. If you lose both a backup's password and its recovery code, it cannot be decrypted.
- A new fingerprint added to the system also unlocks the app.

## Build

Flutter 3.19.6 (Dart 3.3.4), Android SDK 34 and JDK 17.

```bash
cd budget_simple
flutter pub get
flutter test
cd android
JAVA_HOME=/path/to/jdk17 ./gradlew assembleDebug
```

`flutter build` may pick Android Studio's JDK, which is incompatible with Gradle 7.5; that is why `gradlew` with JDK 17 is used. For release builds, create your own `android/key.properties` and keystore (both ignored by Git).

The original Allowance README follows; its links and screenshots belong to the original project.

---

<h1 align="center" style="font-size:28px; line-height:1"><b>Allowance</b></h1>

<a href="https://allowance-track.web.app/">
  <div align="center">
    <img alt="Icon" src="promotional/README/icon.png" width="150px">
  </div>
</a>

<br />

<div align="center">
  <a href="https://apps.apple.com/us/app/allowance/id6463812712">
    <img alt="iOS App Store Badge" src="promotional/README/app-store-badge.png" height="60px">
  </a>
  <a href="https://play.google.com/store/apps/details?id=com.budget.allowance">
    <img alt="Google Play Badge" src="promotional/README/google-play-badge.png" height="60px">
  </a>
  <a href="https://github.com/jameskokoska/Allowance/releases/">
    <img alt="GitHub Badge" src="promotional/README/github-badge.png" height="60px">
  </a>
  <a href="https://allowance-track.web.app/">
    <img alt="PWA Badge" src="promotional/README/pwa-badge.png" height="60px">
  </a>
</div>

<br />


## Overview
Allowance uses a calculator-like interface to let you track your spending habits in a unique and simple way. Discover a budget that works for you and narrow down extra spending habits. It is built using Flutter, Dart, and SQL.

## Featured
Allowance was featured on [YouTube](https://www.youtube.com/watch?v=uwY6-5CHj44&t=336s)!
Thanks [Sam Beckman](https://www.youtube.com/@sambeckman)!

<a href="https://www.youtube.com/watch?v=uwY6-5CHj44&t=336s">
  <div align="center">
    <img width="80%" src="promotional/README/review-video-thumbnail.png" alt="Review Video">
  </div>
</a>

<br>

| ![Screenshot 1](promotional/PlayStore/Frame1.png) | ![Screenshot 2](promotional/PlayStore/Frame2.png) | ![Screenshot 3](promotional/PlayStore/Frame3.png) |
| ------------- | ------------- | ------------- |
| ![Screenshot 4](promotional/PlayStore/Frame4.png) | ![Screenshot 5](promotional/PlayStore/Frame5.png) |  |


## Features
- Set a spending goal for a given period of time
- Track transactions and see how much you have left to spend
- Readjust your budget at the end of each period
- Material You theming with custom accent colors

## Usage
To use the app, simply set a spending goal and track your transactions. You can readjust your budget at the end of each period to ensure you're on track with your financial goals.

## Technologies
* [Flutter](https://flutter.dev/) (v3.19.6)
* [Dart](https://dart.dev/)
* [SQL](https://drift.simonbinder.eu/)

## Releases
### iOS: App Store
An App Store release is available at https://apps.apple.com/us/app/allowance/id6463812712
### Android: Google Play
A Google Play release is available at https://play.google.com/store/apps/details?id=com.budget.allowance
### GitHub: Android
The open source GitHub release for Android is available at https://github.com/jameskokoska/Allowance/releases/
### Web App
A web app version of Allowance is available at https://allowance-track.web.app/

## Supported Languages
Allowance is currently available in the following languages:

- English
- French
- Spanish
- Chinese (Simplified)
- Hindi
- Arabic
- Portuguese
- Russian
- Japanese
- German
- Korean
- Turkish
- Italian
- Vietnamese
- Polish
- Dutch
- Thai
- Czech
