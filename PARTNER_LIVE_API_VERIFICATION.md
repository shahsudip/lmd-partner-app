# Partner App Live API Verification

Date: 2026-12-09

## Result

Live Partner API verification is **blocked**, not passed. A URL was supplied as the staging base: `https://api.lastminutessdeal.com/lmd/api/v1`. This is the live Customer API host/path, not a confirmed Partner staging deployment. No Partner route was called, so there are no observed Partner HTTP statuses, response schemas, or response times to report. Do not treat Customer API results as evidence of Partner backend availability.

## Source and backend evidence

- The supplied `LMD_Flutter_Partner_QA_Package.zip` has SHA-256 `1695B72C38B663A234B642256093951762BCBDFF857562980996A78D6B293B6B`.
- The supplied `LMD_Partner_Red_Release_Handoff.pdf` has SHA-256 `ABBEA789240DFB1AF6927251C82BA5A0F935A567BC0F3D820D854E5D1D6E6355`.
- Duplicate copies of both files under `LMD\1` were byte-identical to the root copies.
- The handoff states that release is not approved and identifies real OAuth, database, private uploads, approval, seller provisioning, device testing, and multiple-room support as release gates.
- The ZIP contains a Flutter starter and an Express router scaffold. The router requires real service adapters for identity, Google OAuth, storage, OTP, database operations, agreement retrieval, and seller provisioning. It is not the official deployed backend.
- The supplied package does not contain the `Lmd_user` backend source. Although the user reported accepting the company invitation outside this session, GitHub still lists `LastMinutesDeals/Lmd_user` under pending repository invitations and returns 404 for the private repository. Access is therefore unverified; no clone or backend change was attempted.
- The existing [API contract gap analysis](API_CONTRACT_GAP_ANALYSIS.md) inventories the scaffold's nine routes, request/response expectations, and missing authoritative contracts. These are proposed/local contract details, not verified live endpoints.
- The supplied base URL includes `/lmd/api/v1`, while the Partner client previously appended that prefix again. `ApiConfig.endpoint` now recognizes an existing versioned API prefix, and a regression test verifies the path is not duplicated. This fixes URL construction only; it does not establish that Partner routes exist on that host.

## Local verification performed

| Check | Result |
|---|---|
| `flutter analyze` | Passed; no issues found. |
| `flutter test` | Passed; 31 tests. Includes secure-draft logout deletion/failure cases; responsive home/login checks cover eight viewport sizes and increased text scale. |
| `dart format --output=none --set-exit-if-changed lib test` | Passed; 11 files checked, no formatting changes. |
| `node --test backend/router.test.mjs` | Passed; 7 mocked router tests. These do not contact a backend. |

The Flutter client currently calls `GET /session`, `POST /seller-session`, `POST /mobile-google`, `POST /password-login`, `POST /otp/send`, `POST /otp/verify`, and multipart `POST /submit`. Browser OAuth start/callback routes exist only in the local scaffold. The app blocks submission unless exactly one room is supplied because the scaffold has a flat, single-room payload; no live multi-room request was attempted.

## Existing final artifacts rechecked

- APK: `com.twwios.lmdpartner.dev.lmd_partner`, version `1.0.1+2`, min SDK 24, target SDK 36, ABIs `arm64-v8a`, `armeabi-v7a`, and `x86_64`.
- Previously delivered APK SHA-256: `EC60571E83F892FE648172827ED163F2D4151BDBEAAF4BC8CD6489E184F285AE`. APK Signature Scheme v2 verification passed. It is signed with the Android debug certificate, not a production release key; it is retained as a backup and is not installed.
- The API-prefix-fix debug candidate (`9B7ECEFE...`) was first installed after user approval. Following the security fix below, a fresh candidate was built from the short-path workspace without `API_BASE`: `Athwin_LMD_Partner_Application_SECURITY_FIX_CANDIDATE_20261209.apk`, SHA-256 `545D8244390F76FA6BD6CE84ADA25B9DC3EF4AAA9C4EE55836BF256BBBCA60E3`. It has package `com.twwios.lmdpartner.dev.lmd_partner`, version `1.0.1+2`, and an Android debug signature; it is not live-configured or production-signed.
- The security-fix candidate was installed on the authorized Xiaomi Mi A3. ADB reports version `1.0.1`/code `2`, min SDK 24, target SDK 36, and `base.apk` SHA-256 `545D8244390F76FA6BD6CE84ADA25B9DC3EF4AAA9C4EE55836BF256BBBCA60E3`, matching the candidate exactly. The previously delivered APK (`EC60571E...`) remains preserved but is not installed.
- The delivery primary APK has been promoted to this verified security-fix candidate; the prior primary is preserved separately with its original hash.
- Scrcpy verified candidate home, login, empty email/password required-field validation, and keyboard opening. The home displayed “Live API configuration is unavailable.” No credentials were entered and no authenticated flow was attempted.
- After launch, the app remained responsive and resumed. The recent process-specific logs contained no fatal exception, ANR, fatal signal, Flutter error, or unhandled-exception marker.
- Existing previous-build Scrcpy demo SHA-256: `4DC0B4E2A7E0736CD04B93A22FFDD2030E6885E19E15ABBC3F9D49FC20C924D0`. This is the limited home/login/validation demonstration described in the [video report](VIDEO_VERIFICATION_REPORT.md); it does not demonstrate the security-fix candidate, authenticated flows, or backend-dependent success.
- The prior-build demo was rechecked with `ffprobe`; it is H.264 Main, 720x1560, 30 fps, 55.03 seconds. Full FFmpeg decode passed.
- The former primary APK, prior-build MP4, v5 and v7 ZIPs, and earlier ZIP backups remain preserved; v8 is the current package. The new primary delivery APK matches the installed security-fix candidate. A new candidate recording was not made; Scrcpy 5.0.1 recording requires its startup `--record` option, and the existing MP4 is the prior evaluation APK recording.

## Security review and remediation

- Read-only source review found one medium-severity issue: logout saved and retained a registration draft containing sensitive identity, tax, bank, address, and property data.
- Logout now cancels the draft timer, waits for pending draft writes, deletes the stored draft, clears the app session, and reports a storage deletion failure rather than implying success. Two focused tests cover deletion and explicit failure reporting.
- No real credential values or secret-bearing files were identified in the reviewed tracked/untracked workspace or local Git history. Backend security controls remain unknown because the official backend source is unavailable.

## GitHub and release boundary

The local branch is `athwin/partner-app-frontend`. The user confirmed `LastMinutesDeals/LMD_Seller` for the Partner Flutter App only and proposed this branch name; the local `origin` points to that repository. GitHub reports write access, but the repository has no published refs; its metadata says `main` without an actual branch. The user instructed that publication wait for company confirmation of the initial-branch convention. No push, branch creation, history rewrite, or attribution change was made. The user’s existing changes to `README.md` and `BUILD_VERIFICATION_REPORT.md` and untracked `.vscode/` directory were preserved.

Production release and full end-to-end sign-off remain **NOT APPROVED** pending confirmed Partner staging/deployment, authoritative API contracts, OAuth configuration, safe test identities, production signing/release review, and confirmation of the company's initial-branch convention. Live authentication, OTP, uploads, KYC, bank verification, MOU persistence, approval, seller provisioning, inventory, bookings, and settlements remain unverified.
