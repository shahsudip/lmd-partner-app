# Partner App Backend Coordination Requirements

## Required access and ownership confirmation

Please provide the following through the approved company channel:

1. Confirmation that `backend/router.mjs` is an intended Partner App API contract, or the authoritative replacement contract and version.
2. Authorized Partner App staging HTTPS base URL, environment owner, deployment/version, and network/access requirements.
3. Google Android and web OAuth client IDs, redirect URI, package and signing-certificate registration requirements, safe test account, and any consent-screen constraints. Do not send client secrets for embedding in the app.
4. Approved test identities for pending, approved, rejected/correction, OTP-required, and seller-provisioned states. Share passwords, OTP access, and personal test data only through the approved secret channel.
5. OTP delivery configuration, authorized test phone number, test mode behavior, expiry/rate limits, and verification contract.
6. Authoritative MOU text, version, locale, acceptance/signature process, and evidence requirements.
7. Approved Seller Portal HTTPS URL and seller account provisioning/session contract.
8. API error catalog, rate limits, idempotency/retry guidance, correlation IDs, data-retention policy, support owner, and backend test procedure.

Do not assume the previous customer application's API or data model is the Partner App backend.

## Supplied local router inventory

The local scaffold mounts at `/lmd/api/v1/partner-onboarding` and defines:

`GET /google/start`, `GET /google/callback`, `POST /mobile-google` (`idToken` JSON), `POST /password-login` (`email` and `password` JSON), authenticated `GET /session`, authenticated `POST /otp/send` and `POST /otp/verify`, authenticated multipart `POST /submit`, and authenticated `POST /seller-session`.

The submission request currently requires identity, business, bank, and image file fields (one identity/business/bank file and up to ten images), accepted agreement/version fields, and one flat room's information. The scaffold invokes adapter placeholders and is not proof of a deployed service or private object storage. It assigns commission 10 and listing fee 0 in the server-side adapter call; confirm the policy and units before any live transaction.

The client now supports versioned device-local draft recovery through Android secure storage, keyed to the signed-in partner email. This does not provide server persistence or cross-device recovery; selected image/document bytes, OTP verification, and MOU acceptance are not saved in that draft. Image selection supports camera/gallery/files and prepares compressed multipart content, but picker behavior and secure server storage have not been tested.

## Missing backend contracts required for end-to-end testing

### Drafts and room variants

Define persistent draft create/read/update/delete or upsert operations, partial-save and resume semantics, stable IDs, optimistic concurrency/versioning, attachment references, retention, and autosave limits. Define a typed `rooms[]` contract with per-room identifiers, price, occupancy, inventory, availability/stay dates, validation, add/edit/delete behavior, and atomic submission. The current scaffold accepts one room; the frontend's multiple-room UI cannot be represented as a live multi-room submission.

### Uploads, KYC, and bank verification

Specify allowed formats and byte limits, encryption, malware scanning, private storage, signed URL or multipart flow, authorization, retries, audit, retention/deletion, and safe file retrieval. Define KYC verification provider, fields/document types, status transitions, rejection/correction, re-submission and data-retention. Define bank-account ownership verification, status/error behavior, masking, and client-visible fields. The local upload middleware does not establish any of these guarantees.

### Digital MOU and review

Provide immutable MOU versions and locale, acceptance/e-signature method, timestamp and evidence receipt, amendment/reacceptance rules. Define submission statuses, approval/rejection actions, correction endpoints and reasons, resubmission, reviewer audit, and notifications. The scaffold exposes current agreement/status but no approval or correction endpoint.

### Seller lifecycle and operations

Define approved seller provisioning and idempotency, seller role/tenant binding, session issuance and revocation, and the approved Seller Portal destination. Provide authorized and tenant-scoped API contracts for inventory, bookings, cancellations/refunds, and settlements, including pagination, state transitions, fee/commission policy, payout schedules, and test fixtures. These operations are not defined by the onboarding router.

## Current verification boundary

Without approved staging access, OAuth configuration, test accounts, and these contracts, live authentication, OTP, draft persistence, uploads, KYC, bank verification, MOU persistence, approval, seller provisioning, inventory, bookings, and settlements remain unverified. Frontend and mocked tests must not be reported as live backend success.
