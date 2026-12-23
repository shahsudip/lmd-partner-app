# API Contract Inventory and Gap Analysis

## Contract evidence and boundary

The local integration scaffold in `backend/router.mjs` mounts routes at `/lmd/api/v1/partner-onboarding`. It requires an adapter for identity, Google OAuth, storage, OTP, database operations, agreement retrieval, and seller provisioning. This route file is not evidence that a deployed Partner App staging service exists. No approved staging base URL, adapter configuration, or test credentials were supplied.

## Routes currently defined by the supplied scaffold

| Method and path | Authentication | Request and response shape | Scaffold behavior and status |
|---|---|---|---|
| `GET /google/start` | Browser OAuth flow | Redirects to the URL returned by `adapter.googleStart(req)` | OAuth provider configuration and redirect deployment are adapter dependencies; not live-verified. |
| `GET /google/callback` | Browser OAuth flow | Calls `adapter.googleCallback(req, res)`, then redirects to `/partner-with-us` | Callback, state validation, account linking, and deployment are adapter dependencies; not live-verified. |
| `POST /mobile-google` | None at route level | JSON `{ "idToken": "..." }`; success JSON `{ "token": "..." }` | Rejects an absent adapter token with 401. Authorized Google client configuration and real token exchange are unavailable. |
| `POST /password-login` | None at route level | JSON `{ "email": "...", "password": "..." }`; success JSON `{ "user": { "role": "SELLER", "token": "..." } }` | Only accepts an adapter user with the `SELLER` role and token; credentials and live account are unavailable. |
| `GET /session` | Authenticated partner identity | Success combines public application status, partner email, `otpRequired`, and current `agreement` | Identity, status, and agreement are adapter-backed; no staging session was tested. |
| `POST /otp/send` | Authenticated partner identity | JSON or form body `{ "phone": "+91..." }`; success 204 | Returns 409 if OTP is disabled, 400 for a phone outside the scaffold's India format, then delegates to the adapter. |
| `POST /otp/verify` | Authenticated partner identity | JSON or form body `{ "phone": "...", "code": "..." }`; success 204 | Returns 409 if OTP is disabled; verification is adapter-backed and not live-tested. |
| `POST /submit` | Authenticated partner identity | Multipart text fields listed below; file fields `identity` (one), `business` (one), `bank` (one), and `images` (up to ten). Success is 201 JSON `{ "status": "..." }`. | Requires accepted agreement, matching current agreement version, the fields and files below, and verified phone when OTP is enabled. Calls `adapter.submitAtomic`; no live submission or private-storage behavior is verified. |
| `POST /seller-session` | Authenticated partner identity | Success JSON `{ "user": { "role": "SELLER", ... } }` | Calls `adapter.issueApprovedSellerSession`; returns 403 unless the adapter provides a Seller. No approved account or live seller session was tested. |

### `/submit` required text fields in the scaffold

`firstName`, `lastName`, `userName`, `phone`, `legalName`, `store_name`, `store_description`, `address`, `city`, `state`, `pincode`, `latitude`, `longitude`, `pan_number`, `tax_number`, `accountHolder`, `accountNumber`, `ifsc`, `amenities`, `policies`, `roomName`, `occupancy`, `price`, `inventory`, `stayDate`, and `propertyType`.

The request must also include `accepted=true` and an `agreementVersion` equal to the current adapter agreement. The scaffold validates several formats and numeric ranges. It hardcodes `commission=10` and `listingFee=0` in the adapter call; the business owner must confirm these values and their units before any real submission. The current payload represents one room only.

## Contract gaps and required authoritative decisions

1. **Environment and identity:** Provide the approved Partner App staging HTTPS base URL, deployment/version, authentication issuer/audience, token expiry/refresh/revocation rules, and request identifiers. Confirm whether the supplied router is the intended contract or only a prototype.
2. **Google OAuth:** Provide Android and web OAuth client IDs, authorized redirect URI, package/signing fingerprint registration, consent behavior, token validation rules, and a safe test account. Do not place client secrets in the app.
3. **Persistent drafts:** The frontend now has versioned local draft recovery through Android secure storage, keyed to the signed-in partner email. This is device-local only and is not a backend draft. Define server create/read/update/delete or upsert endpoints, stable application IDs, supported partial state, conflict/version behavior, autosave limits, attachment references, retention, and resume-after-login semantics.
4. **Multiple room variants:** The frontend supports add/edit/remove room variants and serializes supported room text in the local draft. Define a typed `rooms[]` schema, room identifiers, add/update/delete behavior, per-room price/occupancy/inventory/date rules, validation errors, and atomic submission. The scaffold accepts a single flat room, so live multi-room submission remains blocked.
5. **Secure file handling:** The frontend now supports camera/gallery/file selection, image resizing/compression, previews, validation, and multipart request construction. Selected bytes are not retained in the local draft. Specify allowed MIME types, byte limits, malware scanning, encryption, private object storage, signed upload/download URLs or multipart endpoints, file IDs, retry/resume semantics, access control, retention, deletion, and audit events. The scaffold's upload middleware alone does not establish secure storage, and picker/upload behavior has not been physically or live-verified.
6. **KYC:** Define applicant/property KYC fields, verification provider, document types, statuses, review outcomes, resubmission/correction rules, retention, and the API response/error contract.
7. **Bank verification:** Define account ownership verification and provider, required fields, status transitions, failure/correction handling, masking rules, and what must never be returned to the client.
8. **Digital MOU:** Supply the authoritative MOU text and immutable version, locale, acceptance/signature mechanism, timestamps, evidence receipt, storage, and amendment/reacceptance behavior. The scaffold only compares a submitted version to the current agreement.
9. **Approval and correction:** Define application status values and transitions, reviewer actions, rejection reasons, correction/resubmission endpoints, notification behavior, and whether status is available through `GET /session`.
10. **Seller provisioning:** Define when a seller account is created, idempotency, role and tenant mapping, seller-session issuance, approved Seller Portal URL, and account-recovery behavior.
11. **Inventory, bookings, and settlements:** Provide separately authorized endpoint contracts, ownership/tenant scoping, schemas, pagination, status transitions, cancellation/refund effects, fee/commission policy, payout schedule, settlement statements, and test fixtures. None is defined in this onboarding router.
12. **Operational behavior:** Define rate limits, idempotency keys, upload retry rules, error codes, observability/correlation IDs, outage behavior, and data deletion/contact procedures.

## Verification state

Frontend integration and mocked backend tests do not establish that these routes are deployed or that business workflows succeed. No live Partner App API, OAuth, OTP, upload, KYC, bank, MOU, approval, seller, inventory, booking, or settlement test is claimed. Do not substitute the customer application's backend without explicit authorization and a documented contract.
