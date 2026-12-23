# Architecture Overview

## Application layers

| Layer | Location | Responsibility |
|---|---|---|
| Flutter entry and theme | `lib/main.dart`, `lib/app/theme.dart` | Start the Partner App and apply shared visual tokens |
| Partner workflow | `lib/features/partner/partner_app.dart` | Home/login, multi-step onboarding, form validation, session routing, image selection, room variants, agreement and review UI |
| API configuration | `lib/core/api_config.dart` | Read build-time API/OAuth/portal configuration, enforce HTTPS, and build same-host endpoints |
| API client | `lib/core/api_client.dart` | JSON and multipart requests, bearer-token lifecycle, timeout/network errors, status mapping |
| Secure local state | `lib/core/partner_draft_store.dart` | Versioned device-local draft serialization through platform secure storage |
| Domain validation | `lib/core/validators.dart` | Validate partner, business, property, numeric, coordinate, and date inputs |
| Local contract scaffold | `backend/router.mjs`, `backend/WEB_CONTRACT.md` | Mocked route contract and tests; not a deployed backend |

## Data flow

1. The landing/login screens remain usable without a configured API, but the app does not simulate authentication.
2. Authorized build-time `API_BASE` configuration is checked for HTTPS before an API request. Requests are scoped to `/lmd/api/v1/partner-onboarding`; bearer tokens are kept in secure storage.
3. Session-backed partner identity gates onboarding. Onboarding fields and room variants are saved as a versioned local draft; the draft is bound to the signed-in partner email.
4. Image selection uses camera/gallery/file providers, validates and compresses selected images, and prepares multipart upload data. Image/document bytes are not included in local drafts.
5. Submission and approval outcomes are accepted only from the backend response. No live Partner App backend was available for end-to-end testing.

## Persistence boundary

The local draft is a recovery convenience, not server-side persistence, authoritative workflow state, or an approval record. It excludes selected files, OTP verification, and MOU acceptance. The supplied route scaffold handles only one flat room and does not define drafts, KYC/bank verification, approval/correction, dashboard, inventory, bookings, or settlements.

## Validation and testing

`test/` covers API request behavior, endpoint host preservation, draft serialization/version handling, input validators, home/login navigation, text scale, and responsive home/login viewports. `backend/router.test.mjs` tests mocked route behavior only.
