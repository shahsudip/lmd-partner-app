# LMD Partner Android

## Scope and delivery status

This is a Flutter Partner App frontend and API-integration scaffold. It has a separate development application ID, `com.twwios.lmdpartner.dev.lmd_partner`, so it does not replace the customer application. It contains no live business data and does not simulate successful authentication, KYC, approval, or submission.

The evaluation APK is debug-signed and is not approved for production distribution.

## Current frontend

- Partner landing and independent login screens with required-field validation.
- Multi-step owner, business, property, room, document, MOU, and review forms.
- Camera, gallery, and file selection for property images; selected images are resized and compressed before upload preparation.
- Add/edit/remove room variants in the frontend.
- Versioned local draft recovery through Android secure storage, keyed to the signed-in partner email.
- HTTPS-only API base URL validation, bearer-token storage, typed request failures, and explicit expired-session handling.

The onboarding form is not a substitute for backend persistence. The local draft intentionally excludes image/document bytes, OTP verification, and MOU acceptance; those must be selected or confirmed again. No live Partner App staging service or approved test credentials were provided.

## Development environment

- Flutter 3.50.2
- Dart 3.14.2
- Android compile/target SDK 36; minimum SDK 24
- Development application ID: `com.twwios.lmdpartner.dev.lmd_partner`
- Puro environment: `lmd`
- Puro SDK: `C:\Users\rainc\.puro\envs\lmd\flutter`
- Persistent Windows user PATH entry: Puro Flutter `bin` directory

## Configuration

Use authorized environment values; never place passwords, signing credentials, or OAuth client secrets in source:

`flutter run --dart-define=API_BASE=https://approved-staging-host --dart-define=GOOGLE_CLIENT_ID=approved-web-client-id --dart-define=SELLER_PORTAL=https://approved-seller-portal`

## Verification

Latest local results:

- `dart format lib test`: 11 files checked, no changes
- `flutter analyze`: no issues
- `flutter test`: 31/31 passed (including eight viewport cases, increased text scale, API-base prefix regression, and logout draft cleanup)
- `node backend/router.test.mjs`: 7/7 passed
- Debug APK build: passed; SHA-256 `EC60571E83F892FE648172827ED163F2D4151BDBEAAF4BC8CD6489E184F285AE`
- Xiaomi Mi A3 install and launch: verified; installed `base.apk` hash matched the built APK
- Physical home/login, empty-field validation, corrected “Partner Account Login” heading, and software-keyboard display: verified

See `BUILD_VERIFICATION_REPORT.md`, `ANDROID_DEVICE_TEST_REPORT.md`, `END_TO_END_TEST_REPORT.md`, and `RESPONSIVE_TEST_REPORT.md` for boundaries and pending checks.

## Backend contract

The local adapter scaffold mounts at `/lmd/api/v1/partner-onboarding`. It defines limited identity/session/OTP/single-room submission/seller-session routes, but is not evidence that a deployed Partner App backend exists. Persistent drafts, multiple-room submission, private uploads, KYC, bank verification, MOU persistence, approval/correction, dashboard, inventory, bookings, and settlements require authoritative backend contracts. Do not assume the customer application's backend is reusable.

## AI-use disclosure

Parts of the source and documentation were created or edited with AI assistance.
