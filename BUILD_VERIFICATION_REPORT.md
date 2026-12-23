# Build Verification Report

## Toolchain and package

- Flutter: 3.50.2
- Dart: 3.14.2
- Android compile/target SDK: 36
- Minimum SDK: 24
- Application ID: `com.twwios.lmdpartner.dev.lmd_partner`
- Version: `1.0.1+2`

## Android evaluation APK

- Result: PASSED
- Build type: Debug; debug certificate; not for production distribution
- APK: `build/app/outputs/flutter-apk/app-debug.apk`
- Rebuilt APK SHA-256 on 2026-12-08: `0E58166979712939A3751D630A674313684B13D47FD2490D8FE8E96D2A3E55B6`
- Earlier device-installed APK SHA-256: `EC60571E83F892FE648172827ED163F2D4151BDBEAAF4BC8CD6489E184F285AE`
- API-prefix-fix debug candidate: SHA-256 `9B7ECEFE380C4D72398A5B4030470E72D3E1417D5500BF252023A2F843B66B8E` (superseded).
- Security-fix debug candidate: `Athwin_LMD_Partner_Application_SECURITY_FIX_CANDIDATE_20261209.apk`, SHA-256 `545D8244390F76FA6BD6CE84ADA25B9DC3EF4AAA9C4EE55836BF256BBBCA60E3`; built without an `API_BASE` define, verified with APK Signature Scheme v2, and not production-signed.
- Security-fix candidate installed on the authorized Xiaomi Mi A3 using ADB; installed `base.apk` SHA-256 exactly matches.

## Automated verification

- `dart format lib test`: 11 files checked, no changes
- `flutter analyze`: no issues found
- `flutter test`: 31/31 passed (7 API client, 5 draft-store, 8 validator, 11 widget/navigation/responsive cases)
- Responsive cases include eight viewports and a 1.8x text-scale login-validation test.
- `node backend/router.test.mjs`: 7/7 passed
- APK debug build: passed.

## Device and application verification

- Device: Xiaomi Mi A3, Android 11/API 30, ARM64, 720 x 1560.
- ADB authorized and connected; battery was 71% during the current candidate UI smoke test.
- Candidate launch, home, Partner Account Login heading, empty-field errors, and software-keyboard display were verified.
- A genuine Flutter hot reload from an earlier source change was recorded: Flutter reported `Reloaded 1 of 1286 libraries`, and the changed label appeared on-device. This was not a no-op reassemble.
- Physical picker, local secure-storage restart recovery, protected onboarding, and backend workflows were not verified.

## 2026-12-09 current-state recheck

- The phone's installed package is version `1.0.1+2`; current `base.apk` SHA-256 `545D8244390F76FA6BD6CE84ADA25B9DC3EF4AAA9C4EE55836BF256BBBCA60E3` matches the security-fix candidate, not the previously delivered APK (`EC60571E...`).
- The candidate was built from a short-path workspace without an API base configured; physical smoke testing is not live API verification or a final release.
- Logout now clears persisted registration drafts after pending writes finish and surfaces storage deletion failures. Two new focused tests cover deletion and failure reporting.

## Release boundary

Google OAuth, live APIs, OTP, uploads, KYC, bank verification, MOU persistence, approval, seller provisioning, and Seller Portal behavior remain unverified because approved staging configuration and test identities are unavailable. Production release is NOT APPROVED.
