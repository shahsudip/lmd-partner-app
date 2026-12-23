# End-to-End Test Report

## Completed

- Flutter analyzer: no issues found.
- Flutter automated tests: 31/31 passed, including API client, secure draft-store/logout cleanup, validator, widget, eight responsive viewport, increased-text-scale, and API-base prefix regression cases.
- Mocked backend router tests: 7/7 passed.
- The security-fix debug candidate (version 1.0.1+2) was installed on the authorized Xiaomi Mi A3. Installed `base.apk` SHA-256 `545D8244390F76FA6BD6CE84ADA25B9DC3EF4AAA9C4EE55836BF256BBBCA60E3` matches the candidate; the previously delivered APK is preserved but not installed.
- Candidate launch, partner home, “Partner Account Login,” empty required-field validation, and software-keyboard display were verified.
- The screen remained scrollable at native portrait resolution (720 x 1560); responsive test sizes passed.
- A prior real Flutter hot reload changed a Dart source label and reloaded 1 of 1286 libraries; it was not a no-op reassemble.
- The current app home displays “Live API configuration is unavailable.” No credentials were entered, and the candidate was not configured for or called against a live Partner API.
- Logout now waits for pending draft writes, clears the persisted sensitive registration draft, and surfaces deletion failures; success and failure cases are covered by tests.

## Not tested or blocked

- Live Google sign-up/password login, OTP, persistent server drafts, multiple-room submission, private uploads, KYC, bank ownership verification, MOU persistence, approval/correction, seller provisioning, inventory, bookings, settlements, and Seller Portal access.
- Camera/gallery/file picker and secure draft recovery across an Android restart.
- Full onboarding regression, tablet/rotation coverage, and post-authentication UI.
- Production signing, release review, company approval, and private repository publication.

The backend-dependent items remain pending because the supplied `https://api.lastminutessdeal.com/lmd/api/v1` URL is the live Customer API path, not confirmed Partner staging; OAuth setup, test identities, external service configuration, and authoritative contracts remain unavailable. Frontend and mocked tests are not live backend success.
