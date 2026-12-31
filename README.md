# Cartwell

A home-goods shopping app built with Flutter. It runs completely offline, with a real SQLite store behind it and a demo mode in place of payment and delivery providers. No API keys or accounts are needed.

The built-in assistant, **Ask Cartwell**, understands requests such as "a blue mug under RM 50" or "something for rainy commutes". It runs on the phone, so it is free, private and works without a connection.

| Home | Ask Cartwell | Product | Cart | Tracking | Dark mode |
| --- | --- | --- | --- | --- | --- |
| ![Home](docs/screenshots/home.png) | ![Ask Cartwell](docs/screenshots/assistant.png) | ![Product](docs/screenshots/product.png) | ![Cart](docs/screenshots/cart.png) | ![Tracking](docs/screenshots/tracking.png) | ![Dark mode](docs/screenshots/home-dark.png) |

## Run it on Windows

You need Flutter 3.50 or newer, Android Studio, and an Android emulator. This project was built with Flutter 3.50.4, Dart 3.14.4, the OpenJDK 25 that comes with Android Studio, and Android SDK 36 and 37.

Open PowerShell in the folder that contains this file, then run these commands one at a time.

```powershell
flutter pub get
```

```powershell
flutter emulators --launch Pixel_8
```

Wait until the emulator shows its home screen, then start the app:

```powershell
flutter run
```

The first build downloads Gradle packages, so it needs internet access and takes a few minutes. Later builds are much faster. Press `r` in the terminal for hot reload and `q` to quit.

If `Pixel_8` is not found, list your emulators and use the id shown there:

```powershell
flutter emulators
```

### Install a ready-made APK

The APK is not in the repository, because it is larger than GitHub allows. If you were given `cartwell-debug.apk`, or built it yourself, start the emulator and drag the file onto its window. You can also use the command line:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r cartwell-debug.apk
```

### Check and build

```powershell
flutter analyze
```

```powershell
flutter test
```

```powershell
flutter build apk --debug
```

The APK is written to `build\app\outputs\flutter-apk\app-debug.apk`.

## Try these first

1. Open a product and tap its colour options. The picture changes with them.
2. Add something to the cart and apply `WELCOME10`, `HOME25` or `FREESHIP`.
3. Check out with "Declined card" to see the error handling, then with "Card that works".
4. Open the order and watch it move from placed to delivered in eight minutes. Express takes four.
5. Tap **Ask** on the home screen and type "gift ideas under RM 100". Follow up with "only on sale" or "in blue".
6. Go to Account, choose "Sign in or register", then "Use the demo account". It has past orders, addresses and a wishlist. Its login is in `assets/data/demo_account.json`.

## What is real and what is simulated

| Area | Status | Details |
| --- | --- | --- |
| Catalogue, search, filters, sorting | Implemented | 24 seeded products, queried with SQL |
| Ask Cartwell assistant | Implemented, on the device | Rules and TF-IDF ranking, **not a language model**. It understands English and only knows this catalogue and your orders |
| Cart, promo codes, totals | Implemented | Saved in SQLite. The active promo code is not kept after a restart |
| Stock | Implemented | Falls with each order, returns when you cancel, and cannot be oversold |
| Wishlist, reviews, recent searches, recently viewed | Implemented | Saved in SQLite |
| Addresses | Implemented | Add, edit, delete and choose a default |
| Orders | Implemented | History, details, cancel before shipping, buy again |
| Light, dark and system theme | Implemented | Remembered between launches |
| Accounts | On this device only | Real registration and sign-in with salted PBKDF2 hashes, but no server, sync or password reset |
| Card payments | **Simulated** | No network calls and no money. Card details are checked, then dropped |
| Refunds when you cancel | **Simulated** | The order is marked as cancelled. No money is involved |
| Delivery tracking | **Simulated** | Based on the time since the order was placed |
| Products, prices, reviews and people | **Made up** | Written for this demo |

Notifications, a server and iOS are not included. [docs/INTEGRATION.md](docs/INTEGRATION.md) explains how to connect real services.

### Test cards

| Number | Result |
| --- | --- |
| 4242 4242 4242 4242 | Approved |
| 4000 0000 0000 0002 | Declined |
| 4000 0000 0000 9995 | Not enough funds |

Use any future expiry date and any three digits. The buttons above the card form fill these in for you.

## How it is built

- **Flutter and Dart**, using the separate `material_ui` package that current Flutter releases use for Material widgets
- **Riverpod** for state and dependency injection
- **go_router** for navigation, with a saved stack for each tab
- **sqflite** for data and **shared_preferences** for the theme and session
- **flutter_svg** for the product artwork, drawn for this project

```text
lib/
  app/        Startup, dependency wiring, routes and the tab shell
  core/       Theme, database schema, errors, formatting, shared widgets
  features/   One folder per feature, each split into:
                domain/        Entities, rules and repository interfaces
                data/          SQLite and demo implementations
                presentation/  Controllers and screens
assets/       Seed data and product artwork
test/         Unit, database and widget tests
docs/         Architecture and integration guides
```

[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) covers the main decisions.

## Troubleshooting

**`flutter` is not recognised.** Add `C:\src\flutter\bin` (or your own Flutter folder) to PATH and open a new terminal.

**`Unable to establish loopback connection` during a build.** Java cannot create a socket in the Temp folder. This can happen when the build is started by another app that redirects `AppData`. Use a normal PowerShell window, or point Java to another folder first:

```powershell
$env:JAVA_TOOL_OPTIONS = "-Djdk.net.unixdomain.tmpdir=$env:USERPROFILE"
```

**`No such host is known` during the first build.** The connection dropped while Gradle was downloading. Run the same command again, and it continues where it stopped.

**Gradle uses the wrong Java.** Point Flutter to the version that comes with Android Studio:

```powershell
flutter config --jdk-dir "C:\Program Files\Android\Android Studio\jbr"
```

**The emulator is full or the install fails.** Remove the old copy, then run the app again:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" uninstall com.cartwell.cartwell
```

## Before you publish

The app is signed with the debug key. For a store release, choose your own `applicationId` in `android/app/build.gradle.kts`, add a [release signing key](https://docs.flutter.dev/deployment/android#sign-the-app), and replace the simulated services.

## License

[MIT](LICENSE) © 2026 SM Nadim Mahmud
