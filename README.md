# Athletic Commons

Flutter customer and venue-administration applications backed by a Cloudflare
Worker API, Cloudflare D1, and Firebase Authentication. The original visual
design and navigation are preserved while production data is loaded through a
typed repository layer.

## Architecture

```text
Customer/Admin Flutter apps
  ├─ Firebase Authentication (identity, sessions, verification, reset)
  └─ HTTPS + Firebase ID token
       └─ Cloudflare Worker
            ├─ JWT signature/issuer/audience verification
            ├─ validation and role/ownership authorization
            ├─ availability and booking operations
            └─ Cloudflare D1 (SQLite)
```

The Flutter app never connects directly to D1. D1 is exposed only as a Worker
binding, so every private operation passes through server-side authorization.
There is no database or administrator secret in the mobile app.

Important paths:

```text
lib/data/cloudflare_backend.dart        Production Flutter repository
lib/data/cloudflare_api_client.dart     Authenticated HTTPS client
lib/data/firebase_auth_service.dart     Account and session implementation
lib/data/preview_backend.dart           Deterministic UI/test preview only
cloudflare/src/index.ts                  Worker API and authorization
cloudflare/migrations/0001_initial.sql   D1 schema, indexes and starter venue
cloudflare/wrangler.toml                 Worker and D1 binding configuration
```

## Product flow

Public users can browse and search active venues without signing in. Availability
is calculated by the Worker from venue rules, exceptions and occupied slot units.
When a guest confirms a booking, Firebase creates an anonymous identity. The
Worker validates the Firebase ID token, creates the associated profile, validates
the venue/service/resource relationship, opening hours and duration, then writes
the booking and its 30-minute reservation units in one D1 batch transaction.

`booking_slots` has a primary key on `(resource_id, starts_at)`. Concurrent
requests for the same resource unit cannot both commit. If any unit conflicts,
D1 rolls the whole batch back and the app asks the customer to choose another
time.

Customers can later upgrade the anonymous identity to email/password, view their
bookings, cancel outside the two-hour cutoff, update their profile and read
notifications. The Worker applies ownership checks to all private operations.
Venue administrators see only owned/assigned venues and bookings. Platform and
super administrators are granted broader access by a trusted D1 role update.

Payments are currently **pay at venue**. The app does not collect card data.

## Prerequisites

- Flutter 3.44.8 or a compatible stable release
- Dart 3.12 or later
- Node.js 20 or later
- A Cloudflare account on the Workers Free plan
- A Firebase project using the no-cost Authentication service
- Android Studio for Android builds

## Install dependencies

```powershell
flutter pub get
cd cloudflare
npm install
```

## Firebase Authentication setup

1. Create a Firebase project.
2. In **Authentication → Sign-in method**, enable **Email/Password** and
   **Anonymous**.
3. Add a Firebase web app and copy its configuration values. The Flutter app
   initializes Firebase explicitly, so a committed `google-services.json` is not
   required.
4. Customize the verification and password-reset templates before production.

The Firebase API key identifies the Firebase project and is expected to be in
the client. Authorization is based on signed ID tokens; no Firebase service
account private key is used by the Flutter app or Worker.

## Cloudflare and D1 setup

From `cloudflare/`:

```powershell
npx wrangler login
npx wrangler d1 create athletic-commons
```

Copy the returned database ID into `cloudflare/wrangler.toml`, replace
`FIREBASE_PROJECT_ID`, and optionally set `ALLOWED_ORIGINS` to a comma-separated
list for Flutter web. Native Android/iOS requests do not send a browser origin.

Apply the schema and deploy:

```powershell
npm run check
npm run db:remote
npm run deploy
```

The migration creates profiles, categories, venues, staff assignments,
resources, services, availability rules/exceptions, bookings, atomic booking
slots, status history, notifications, payments and audit logs. It also inserts
the starter Grand Slam venue.

### Local Worker and D1

```powershell
cd cloudflare
npm run db:local
npm run dev
```

Use `http://10.0.2.2:8787` from the Android emulator or
`http://127.0.0.1:8787` from desktop. Firebase tokens are still verified against
the configured Firebase project.

## Environment configuration

Production entry points require these compile-time values:

```text
CLOUDFLARE_API_BASE_URL
FIREBASE_API_KEY
FIREBASE_APP_ID
FIREBASE_MESSAGING_SENDER_ID
FIREBASE_PROJECT_ID
FIREBASE_AUTH_DOMAIN
FIREBASE_STORAGE_BUCKET
```

The names are listed in `.env.example`; the application does not automatically
read `.env` files. Supply values with `--dart-define` or a private
`--dart-define-from-file` JSON file. Secret/config files are ignored by Git.

Example private `config.production.json`:

```json
{
  "CLOUDFLARE_API_BASE_URL": "https://athletic-commons-api.YOUR_SUBDOMAIN.workers.dev",
  "FIREBASE_API_KEY": "YOUR_FIREBASE_API_KEY",
  "FIREBASE_APP_ID": "YOUR_FIREBASE_APP_ID",
  "FIREBASE_MESSAGING_SENDER_ID": "YOUR_SENDER_ID",
  "FIREBASE_PROJECT_ID": "YOUR_PROJECT_ID",
  "FIREBASE_AUTH_DOMAIN": "YOUR_PROJECT_ID.firebaseapp.com",
  "FIREBASE_STORAGE_BUCKET": "YOUR_PROJECT_ID.firebasestorage.app"
}
```

Run the customer application:

```powershell
flutter run --flavor customer -t lib/main_customer.dart `
  --dart-define-from-file=config.production.json
```

Run the admin application:

```powershell
flutter run --flavor admin -t lib/main_admin.dart `
  --dart-define-from-file=config.production.json
```

Without configuration, production entry points show a safe setup screen rather
than silently using sample data. Android Studio also includes a **Customer
Preview** configuration using `lib/main_preview.dart`; that target is explicitly
development-only.

## Roles and authorization

New profiles always receive `member`. The Worker never accepts a role from the
client. Promote the first trusted administrator after they create/sign in to an
account:

```powershell
cd cloudflare
npx wrangler d1 execute athletic-commons --remote `
  --command "UPDATE profiles SET role='super_admin' WHERE email='owner@example.com'"
```

Supported roles are `member`, `venue_admin`, `platform_admin` and `super_admin`.
Venue owners and rows in `venue_staff` scope provider access. All booking
changes also write status history, notifications and an audit event.

Unlike PostgreSQL, D1 does not provide Row Level Security. Equivalent access
control is centralized in the Worker, and D1 itself is not public. Never expose
a Cloudflare API token or D1 management endpoint to the Flutter application.

## Verification

```powershell
flutter analyze
flutter test
cd cloudflare
npm run check
npm run db:local
```

Public Worker smoke test while `npm run dev` is running:

```powershell
Invoke-RestMethod http://127.0.0.1:8787/health
Invoke-RestMethod http://127.0.0.1:8787/venues
```

## Release builds

```powershell
flutter build apk --release --flavor customer -t lib/main_customer.dart `
  --dart-define-from-file=config.production.json

flutter build apk --release --flavor admin -t lib/main_admin.dart `
  --dart-define-from-file=config.production.json
```

For Play Store publication, create an owner-controlled Android release keystore
and add the ignored `android/key.properties`. The build keeps a debug-signing
fallback only so local release verification works; that fallback is not suitable
for store distribution.

## Deployment checklist

1. Create Firebase and enable email/password plus anonymous sign-in.
2. Create D1, replace the placeholders in `wrangler.toml`, and apply migrations.
3. Deploy the Worker and verify `/health` and `/venues`.
4. Create a member account and promote the trusted owner through Wrangler.
5. Store the Flutter configuration outside Git.
6. Run Worker type-checks, Flutter analysis/tests and both release builds.
7. Configure the release keystore, Firebase email templates, monitoring and
   periodic D1 exports/backups.

Cloudflare and Firebase free tiers have quotas. Requests fail when those quotas
are exhausted; confirm current provider limits before production launch.
