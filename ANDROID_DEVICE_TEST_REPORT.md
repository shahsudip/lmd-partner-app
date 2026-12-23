# Android Device Test Report

## Device and APK identity

- Model: Xiaomi Mi A3
- ADB device ID: `2b03eb5d8351`
- Android: 11 (API 30)
- Primary ABI: `arm64-v8a`
- Physical resolution: 720 x 1560
- Battery: 71% during the current candidate UI smoke test
- Package: `com.twwios.lmdpartner.dev.lmd_partner`
- Version: `1.0.1+2`; min SDK 24; target SDK 36
- Previously delivered evaluation APK SHA-256: `EC60571E83F892FE648172827ED163F2D4151BDBEAAF4BC8CD6489E184F285AE`
- Current security-fix candidate SHA-256: `545D8244390F76FA6BD6CE84ADA25B9DC3EF4AAA9C4EE55836BF256BBBCA60E3`
- Current installed `base.apk` SHA-256 matches the security-fix candidate, not the previously delivered APK.
- The delivery primary APK was promoted to the same security-fix candidate after preserving the previously delivered APK at `backup/Athwin_LMD_Partner_Application_PRE_SECURITY_FIX.apk`.

## Current-state recheck (2026-12-09)

- Before candidate installation, ADB found a different binary (`90B53E4E...`) than the previously delivered APK. The API-prefix-fix candidate (`9B7ECEFE...`) was installed first, then replaced with the security-fix candidate after the source remediation.
- Current installed package is version `1.0.1+2`; installed `base.apk` SHA-256 `545D8244390F76FA6BD6CE84ADA25B9DC3EF4AAA9C4EE55836BF256BBBCA60E3` matches the security-fix candidate exactly. The previously delivered APK (`EC60571E...`) remains preserved and is not installed.
- The promoted delivery APK has the same SHA-256 as the installed candidate; the former primary is retained as a verified backup.
- Scrcpy verified candidate home, login, empty email/password required-field validation, and keyboard opening. The home reports “Live API configuration is unavailable.” No credentials were entered and no authenticated flow was attempted.
- The candidate process remained resumed. Its recent process-specific log window contained no fatal exception, ANR, fatal signal, Flutter error, or unhandled-exception marker.

## Verified on device

- Authorized ADB connection, security-fix candidate installation, launch, and foreground activity.
- Partner home, its scrollable feature content, independent login, and corrected “Partner Account Login” heading.
- Empty login submission showed required-field errors for email and password; no credentials were entered.
- Focusing the email field displayed the Android software keyboard on the current candidate.
- The existing Scrcpy recording captures the prior evaluation APK, not the current candidate. It does not show protected screens or claim successful authentication.
- A prior genuine Flutter source edit was hot-reloaded; Flutter reported `Reloaded 1 of 1286 libraries`, and the changed label appeared on-device. This was not a no-op reassemble.
- After final launch, the app remained resumed. A 1,200-line process-specific log query found no fatal exception, ANR, Flutter error, or process-death entry. A nonfatal Flutter/Android launch-intent verification warning was present in the launch log.

## Existing Scrcpy recording (prior evaluation APK)

- Scrcpy 5.0.1 built-in recording; serial `2b03eb5d8351`; no audio; H.264 capture; maximum 30 FPS.
- File: `Athwin_LMD_Partner_Application_Demo.mp4` (prior evaluation APK; not the current security-fix candidate)
- Duration: 55.03 seconds
- Format: MP4, H.264 Main, yuv420p, 720 x 1560, constant 30 FPS, faststart enabled
- Full FFmpeg decode passed; `moov` precedes `mdat`.
- SHA-256: `4DC0B4E2A7E0736CD04B93A22FFDD2030E6885E19E15ABBC3F9D49FC20C924D0`
- VLC opened and played the file; the player showed 00:12 elapsed of 00:55.
- Chrome refused the local file because it was outside a trusted folder. The restriction was not bypassed; Chrome playback is unverified.
- No fresh recording of the current security-fix candidate was made. Scrcpy 5.0.1 exposes recording through its startup `--record` option, not an in-window control ([official documentation](https://github.com/Genymobile/scrcpy/blob/v5.0.1/doc/recording.md)); no desktop recording was used.

## UI consistency review

On the accessible home/login screens, branding, typography, button/input style, spacing, and card alignment were consistent. The home is scrollable and login errors remained visible without overlap. Responsive tests cover eight home/login viewports and a 1.8x text-scale case. No onboarding UI change was required by this limited visual audit.

## Not verified on device

Camera/gallery/file selection, encrypted-draft recovery after restart, full onboarding, uploads, OTP, Google OAuth, property submission, KYC, bank verification, MOU persistence, approval, seller provisioning, inventory, bookings, settlements, or Seller Portal behavior. Approved staging configuration and a safe test identity were unavailable.
