# Athletic Commons

Athletic Commons is a mobile-first Flutter project that produces two separate
applications:

- **Athletic Commons** — a public customer app that opens directly to Home and
  Explore without requiring an account.
- **Athletic Commons Admin** — a protected operational app for Admin and Super
  Admin accounts.

The app follows the supplied Athletic Commons UI references and uses a shared
green-and-white design system, Poppins typography, safe-area spacing, responsive
cards, and smooth page transitions.

## Current project status

The mobile frontend and its local demonstration flows are complete and verified.

| Check | Result |
| --- | --- |
| Flutter dependencies | Resolved successfully |
| Static code analysis | No issues found |
| Automated tests | All 13 tests passed |
| Customer Android debug build | Successful |
| Admin Android debug build | Successful |
| Android release builds | Preview signing only; not store-ready |
| Android emulator check | App installed and opened on Android 15 / API 35 |
| Android location permissions | Configured |
| iOS location permission message | Configured |
| iOS device build | Requires macOS and Xcode; not build-tested on Windows |

The generated Android app is available at:

```text
build\app\outputs\flutter-apk\app-customer-debug.apk
build\app\outputs\flutter-apk\app-admin-debug.apk
```

## What is included

### Public customer experience

- Opens directly to the public Home and Explore experience
- No login wall or account required
- Home, Explore, Notifications, and Profile navigation
- Search and local filtering for football, gym, basketball, tennis, and other sports
- Real device location permission flow and nearby-ground filtering within 20 km
- Ground and gym cards with detail and booking flows
- Date, time, customer-information, payment, and confirmation screens
- Notification center and Settings navigation
- Public Profile page explaining the gradual customer-account rollout
- Future member profile, Upcoming, History, receipts, and authentication are
  preserved in the code for the account phase
- Safe-area support for notches and dynamic-island style screens

### Future member account experience

- Secure login form with validation, loading, disabled, and error states
- Automatic member-role detection after login
- Profile Upcoming and History tabs
- Clickable confirmation and receipt records with booking, user, payment, and notes

### Admin experience

- Admin dashboard and notifications
- Booking management with Upcoming, Completed, and Cancelled filters
- Searchable booking records and receipt details
- Ground portfolio and ground editor
- Pricing, hours, amenities, gallery, and facility status controls
- Performance reports and visual summaries

### Super Admin experience

- Platform-wide dashboard
- Booking and ground management
- Venue-owner management
- Admin and role management
- Activity logs
- System settings
- Security center
- Guarded Super Admin-only routes

## Requirements

Install the following before running the project:

- Flutter stable. This project was verified with **Flutter 3.44.8**
- Dart **3.12.2** or the version bundled with the Flutter release above
- Android Studio with an Android SDK and emulator, or a physical Android phone
- Java 17 for Android builds
- Git
- For iOS: a Mac with Xcode and CocoaPods

Confirm the installation:

```powershell
flutter --version
flutter doctor -v
```

Resolve any red errors reported by `flutter doctor` before continuing.

## Quick start on Windows

Open PowerShell and enter:

```powershell
cd "C:\Users\ngawa\OneDrive\Desktop\Booking phase"
flutter pub get
flutter devices
flutter run --flavor customer -t lib/main_customer.dart -d emulator-5554
```

If a different Android device ID is shown by `flutter devices`, replace
`emulator-5554` with that ID:

```powershell
flutter run --flavor customer -t lib/main_customer.dart -d YOUR_DEVICE_ID
```

Run the separate Admin app:

```powershell
flutter run --flavor admin -t lib/main_admin.dart -d emulator-5554
```

You can also open the folder in Android Studio, start an Android emulator, select
the device, and press **Run**.

### If Flutter pauses while checking for SDK updates

Use the no-version-check form of the command:

```powershell
flutter --no-version-check pub get
flutter --no-version-check run --flavor customer -t lib/main_customer.dart -d emulator-5554
```

If the packages are already cached and internet access is unavailable:

```powershell
flutter --no-version-check pub get --offline
```

## Preview login accounts

The public customer app does not ask for a login. These accounts remain in the
local preview authentication service for the Admin app and the future customer
account phase. Roles are detected automatically.

| Role | Username | Password | Opens |
| --- | --- | --- | --- |
| Member | `user` | `Athletic@123` | Future member-account mode |
| Admin | `admin` | `Athletic@123` | Athletic Commons Admin |
| Super Admin | `superadmin` | `Athletic@123` | Athletic Commons Admin |

The Admin app rejects the Member preview account.

Email aliases also work:

- `user@athleticcommons.app`
- `admin@athleticcommons.app`
- `superadmin@athleticcommons.app`

## Run the quality checks

From the project folder:

```powershell
flutter pub get
flutter analyze
flutter test
```

For the same commands without an automatic Flutter SDK version check:

```powershell
flutter --no-version-check pub get
flutter --no-version-check analyze
flutter --no-version-check test --reporter compact
```

The tests cover:

- Home-page structure and main member flow
- Public customer startup without a login wall
- Public customer Profile/account-rollout screen
- Admin-only app authentication
- Member accounts being rejected from the Admin app
- Gym-card mobile layout
- Nearby grounds remaining within the 20 km radius
- Every Settings destination
- Login validation and role-based routing
- Admin sign-out
- Super Admin protected tools
- Admin booking receipts
- Admin ground editing
- Member confirmation details
- Member access being blocked from the Admin portal

## Build and install Android

### Debug APK

```powershell
flutter build apk --debug --flavor customer -t lib/main_customer.dart
flutter build apk --debug --flavor admin -t lib/main_admin.dart
```

Outputs:

```text
build\app\outputs\flutter-apk\app-customer-debug.apk
build\app\outputs\flutter-apk\app-admin-debug.apk
```

Install either application on the selected connected device:

```powershell
flutter install --flavor customer -t lib/main_customer.dart -d emulator-5554
flutter install --flavor admin -t lib/main_admin.dart -d emulator-5554
```

### Release APK

```powershell
flutter build apk --release --flavor customer -t lib/main_customer.dart
flutter build apk --release --flavor admin -t lib/main_admin.dart
```

Do not distribute the release build until a private Android signing key,
production application ID, final launcher icon, and release configuration have
been added.

Preview release APKs are generated at:

```text
build\app\outputs\flutter-apk\app-customer-release.apk
build\app\outputs\flutter-apk\app-admin-release.apk
```

## Run on iOS

iOS builds must be performed on macOS. The two Flutter entry points are ready:

```bash
flutter pub get
cd ios
pod install
cd ..
flutter run -t lib/main_customer.dart
flutter run -t lib/main_admin.dart
```

Open `ios/Runner.xcworkspace` in Xcode to configure the development team,
signing certificate, capabilities, and App Store settings. Before publishing
two separate iOS apps, create Customer and Admin Xcode schemes with unique
bundle identifiers.

## Location feature

The **Locate Me** action requests device location permission and sorts or filters
the app's stored venue data using the current GPS position. To test it:

1. Enable Location Services on the phone or emulator.
2. Allow location access when the app requests it.
3. On an emulator, set a simulated GPS location in the emulator controls.
4. Open Explore and tap **Locate Me**.

The app already contains:

- Android coarse and fine location permissions
- iOS `NSLocationWhenInUseUsageDescription`
- Permission-denied and permanently-denied handling
- A tested 20 km search radius

## Project structure

```text
lib/
  main.dart                         Shared theme, session routing, and customer shell
  main_customer.dart                Public customer app entry point
  main_admin.dart                   Protected admin app entry point
  auth.dart                         Login, preview authentication, roles, permissions
  app_ui.dart                       Shared design tokens and reusable UI
  explore_screen.dart               Sports filters, nearby grounds, location
  search_screen.dart                Search and result filtering
  gym_screen.dart                   Gym result cards and gym experience
  booking_screen.dart               Ground booking and confirmation flow
  notification_center_screen.dart   Member notifications
  public_account_screen.dart        Public profile and gradual account-rollout page
  profile_screen.dart               Profile, settings, history, receipt details
  admin_portal.dart                 Admin and Super Admin experiences

assets/
  fonts/                            Poppins font files
  reference/                        Supplied UI reference images used by the app

test/
  widget_test.dart                  Main member UI and flow tests
  gym_layout_test.dart              Gym mobile layout test
  nearby_radius_test.dart           20 km location test
  settings_routes_test.dart         Settings navigation test
  role_and_receipt_test.dart        Authentication, roles, guards, receipts
  split_app_test.dart               Public customer and protected admin app tests
```

## Important production checklist

The frontend is complete as a polished interactive prototype, but the following
external services and release tasks are still required before a real public
launch:

- Replace `DemoAuthService` with a real authentication API
- Store sessions and tokens using secure device storage
- Add a backend database for users, grounds, bookings, roles, and audit records
- Connect real payment processing and server-verified transactions
- Connect push notifications and email delivery
- Connect password reset, account suspension, and admin actions to the backend
- Generate and share real receipt files instead of preview feedback
- Replace in-memory sample content with API data, loading, retry, and offline states
- Replace the preview Android application IDs with final company-owned IDs and configure release signing
- Set the final Android app name, launcher icon, and splash branding
- Configure the iOS bundle ID, signing, capabilities, and App Store metadata
- Test the iOS build on physical iPhones and current iOS versions
- Add privacy policy, terms, production analytics, crash reporting, and monitoring
- Align Android Studio and Android command-line tools if the SDK XML version warning appears
- Profile and optimize cold-start performance on physical Android and iOS devices

Until these integrations are completed, the preview username and password are
not production authentication and must not be used for real customer accounts.

## Troubleshooting

### No Android device appears

```powershell
flutter devices
flutter emulators
```

Start an emulator in Android Studio or enable USB debugging on a physical phone.

### Android license errors

```powershell
flutter doctor --android-licenses
```

Accept all required licenses and rerun `flutter doctor -v`.

### Dependencies fail to resolve

```powershell
flutter clean
flutter pub get
```

Use `flutter pub get --offline` only when the packages are already cached.

### Location always shows permission denied

Open the device's Settings, select Athletic Commons, enable Location permission,
then restart the app. On an emulator, also provide a simulated location.

### Build reports an SDK XML version warning

The debug APK can still build, but Android Studio and the Android SDK
command-line tools should be updated to compatible versions before release.

### The first emulator launch is very slow

The verified Android 15 emulator had only about 2 GB of memory and took longer
than normal to unpack and start the large debug build after a fresh install. The
app opened correctly after initialization and did not log a Flutter crash. If
Android displays a temporary "not responding" message during a cold debug start:

1. Choose **Wait** rather than closing the app.
2. Give the emulator at least 4 GB of RAM in Android Studio's Device Manager.
3. Cold-boot or restart the emulator.
4. Close other emulator apps.
5. Compare with a release/profile build and a physical phone before launch.

## Verified baseline

Last verified on **30 July 2026** using:

- Flutter 3.44.8 stable
- Dart 3.12.2
- Android 15 emulator (API 35)
- `flutter analyze` with no issues
- `flutter test` with all 13 tests passing
- Successful, separately installable customer and admin Android builds
- A public customer launch with no login wall
- A protected admin launch with Admin and Super Admin role checks
