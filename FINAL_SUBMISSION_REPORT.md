# Final Submission Report

## Application build

- Source workspace: `C:\Users\rainc\Downloads\Projects(intern)\Projects(intern)\LMD_Flutter_Partner_App`
- Delivery folder: `C:\Users\rainc\Downloads\Projects(intern)\Projects(intern)\LMD\Athwin_LMD_Partner_Final_Submission`
- APK: `Athwin_LMD_Partner_Application.apk`
- Package: `com.twwios.lmdpartner.dev.lmd_partner`
- Version: `1.0.1+2`
- Evaluation build is debug-signed and is not approved for production.
- APK SHA-256: `545D8244390F76FA6BD6CE84ADA25B9DC3EF4AAA9C4EE55836BF256BBBCA60E3`
- This primary evaluation APK is the verified security-fix candidate. The previously delivered APK (`EC60571E...`) is preserved at `backup/Athwin_LMD_Partner_Application_PRE_SECURITY_FIX.apk`.

## Verification

- `flutter analyze`: passed with no issues.
- Flutter tests: 31/31 passed after the API-base and logout draft-retention fixes.
- Mocked backend router tests: 7/7 passed.
- Responsive home/login regression: eight viewport sizes passed; increased text-scale login validation passed.
- Device: Xiaomi Mi A3, Android 11/API 30, ARM64, 720 x 1560. ADB serial `2b03eb5d8351` was connected and authorized; battery was 71% during current candidate smoke testing. Scrcpy 5.0.1 remained running.
- An earlier recheck found a different installed binary before the security-fix candidate was installed. The current installed `base.apk` hash has since been reverified against the final delivery APK; see [Android device test report](ANDROID_DEVICE_TEST_REPORT.md).
- Physical smoke test verified app launch, home, Partner Account Login, empty-field validation, keyboard, and scroll behavior. No credentials were entered.
- A genuine source edit had previously been hot-reloaded on-device; 1 of 1286 libraries reloaded and the changed label appeared.
- The final app process remained resumed. The captured process log contained no fatal exception, ANR, Flutter error, or process-death entry.

## Demonstration video

- File: `Athwin_LMD_Partner_Application_Demo.mp4`
- SHA-256: `4DC0B4E2A7E0736CD04B93A22FFDD2030E6885E19E15ABBC3F9D49FC20C924D0`
- Existing Scrcpy recording of the prior evaluation APK; shows the accessible home, partner login, and empty-field validation.
- MP4, H.264 Main, yuv420p, 720 x 1560, constant 30 FPS, 55.03 seconds, faststart enabled. Full FFmpeg decode passed.
- VLC playback was verified. Chrome refused the local file due to its trusted-folder restriction; the restriction was not bypassed.
- The previous-build recording and earlier short recording remain archived separately; neither is represented as evidence for the final APK.
- Protected onboarding and backend-dependent screens were not entered or presented as completed.
- This recording is from the prior evaluation APK, not the current security-fix candidate. No fresh candidate recording was made. Scrcpy 5.0.1 has no in-window recording control; its documented recorder uses the startup `--record` option. No desktop recording was used.

## Submission package

- Current package: `Athwin_LMD_Partner_Final_Submission.zip`; versioned copy: `Athwin_LMD_Partner_Final_Submission_20261209_v8.zip`.
- The package contains one primary security-fix APK and one explicitly labelled backup of the previously delivered APK. The old demo is labelled as a previous-build recording; no current-candidate demo is included or claimed.
- The package includes Partner source, the Gradle wrapper, technical documentation and reports, backend coordination requirements, tests, reference handoff files, and unsent communication drafts. Git metadata, build caches, machine-specific `local.properties`, and unrelated personal files are excluded.
- ZIP integrity and embedded APK/reference checksums were verified. The adjacent checksum manifest records the final ZIP hash and artifact hashes; the in-package manifest records embedded artifacts without a self-referential ZIP hash.
- Earlier ZIPs, the previous APK, and the prior-build demo remain preserved.

## GitHub and attribution

- Local branch: `athwin/partner-app-frontend`; `origin` is configured as `https://github.com/LastMinutesDeals/LMD_Seller.git` for the Partner Flutter App only, as authorized by the user.
- GitHub reports write access, but `LMD_Seller` has no published refs. Its `main` default-branch metadata does not establish an initial-branch convention. No push was made pending company confirmation of the proposed initial branch.
- The user reported accepting the `LastMinutesDeals/Lmd_user` invitation outside this session, but GitHub still lists it as pending and the private repository returns 404. No backend clone or change was made; that repository remains separate.
- No remote branch or published history was changed.
- The Full Application and Travel Discovery repositories were not modified.
- The latest unpublished local commit's automated Copilot co-author trailer was removed; the human commit author and required AI-use disclosures were preserved. No published history was rewritten.

## Backend and release gates

Live authentication, OAuth, OTP, server-persistent drafts, multiple-room submission, private uploads, KYC, bank verification, MOU persistence, approval/correction, seller provisioning, inventory, bookings, and settlements remain unverified. The supplied local router is a mocked adapter scaffold, not an authorized deployed Partner App backend. The URL supplied as staging (`https://api.lastminutessdeal.com/lmd/api/v1`) is the live Customer API host/path and is not confirmed as Partner staging; no Partner route was called.

Required before end-to-end sign-off: confirmed Partner staging/deployment, OAuth configuration, approved test identities, authoritative missing API contracts, and service-owner confirmation. Production release also requires company security/release review and authorized release signing. Production readiness is not claimed.

## 2026-12-09 verification addendum

- Fixed Partner API URL construction so an `API_BASE` already ending in `/lmd/api/v1` does not duplicate that prefix. Fixed logout draft retention by waiting for pending writes, deleting the saved draft, and reporting deletion failures. Flutter tests pass 31/31; `flutter analyze` is clean; formatting and 7 local mocked router tests pass.
- Built and verified the security-fix debug candidate `Athwin_LMD_Partner_Application_SECURITY_FIX_CANDIDATE_20261209.apk`, SHA-256 `545D8244390F76FA6BD6CE84ADA25B9DC3EF4AAA9C4EE55836BF256BBBCA60E3`. It has no API base configured and is debug-signed, not production-signed.
- Candidate device smoke testing verified home, login, empty-field validation, and keyboard opening. The API-unavailable banner is expected because no API base was configured. The current installed Mi A3 `base.apk` hash matches this candidate; the previously delivered APK (`EC60571E...`) remains preserved but is not installed.
- No fresh candidate recording exists; the preserved MP4 is for the prior evaluation APK and must not be presented as a candidate demonstration.
- See [Partner live API verification](PARTNER_LIVE_API_VERIFICATION.md) for the exact live/API, device, and repository boundaries.

## AI-use disclosure

Parts of the source and documentation were created or edited with AI assistance. The project retains its AI-use disclosure. No published history was rewritten.
