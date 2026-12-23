# Security and Privacy Report

## Scope and evidence

This is a source-level implementation review of the Partner App client and supplied local router scaffold. It is not a penetration test, dependency audit, backend/infrastructure audit, or legal/privacy approval. A targeted pattern scan of `lib/`, `android/`, and `backend/` found no PEM private-key blocks, Google API-key-shaped strings, client-secret assignments, or long bearer-token literals. Pattern scans cannot prove the absence of all secrets.

## Client-side controls observed

- API and Seller Portal URLs are supplied as build-time values, not embedded credentials. `ApiConfig` requires HTTPS, a host, no URL user information, query, or fragment.
- API endpoints are constructed with URI path segments so a base path beginning with `//` cannot replace the configured host; a regression test covers this case.
- Bearer tokens use `flutter_secure_storage` with Android encrypted shared preferences, are omitted when absent, and are cleared on logout or an expired-session response.
- API errors expose generic user-facing messages and status codes rather than rendering raw response bodies.
- Local drafts are versioned and stored through the secure-storage adapter. They can contain sensitive owner, tax, and bank fields and are tied to the signed-in partner email. Logout now waits for pending draft writes and deletes the stored draft; storage deletion failures are reported. Unit tests cover deletion and failure reporting. Draft behavior has not been verified across a physical-device restart.
- The draft excludes image/document bytes, OTP verification, and MOU acceptance. Selected files are prepared for multipart upload and are not written to the draft.
- Image selection includes compression and client-side validation. This does not establish backend encryption, malware scanning, private storage, retention, access control, or deletion behavior.
- The evaluation APK uses a development package ID and debug signing. It is not production-ready.

## Backend and privacy dependencies

No authorized staging endpoint, OAuth setup, safe test identities, or live backend was available. Server-side authentication, authorization, tenant isolation, session expiry/revocation, OTP, storage, KYC, bank verification, MOU evidence, approval, seller provisioning, audit logging, data retention, and deletion are therefore unverified.

The local router scaffold contains adapter-level business constants for commission and listing fee; the business owner must confirm the policy and units before any live transaction. No client-side success is inferred from those scaffold values.

## Required gates before production

1. Obtain the authoritative Partner App API contract and security owner; test authorization, tenant isolation, token expiry/revocation, rate limits, and error handling in staging.
2. Approve OAuth package/signing registration and use test identities through the company secret channel. Do not embed client secrets.
3. Confirm encrypted private upload storage, file validation/malware scanning, retention/deletion, and access controls.
4. Approve KYC/bank data minimization, masking, access, retention, and deletion requirements.
5. Test secure local-storage behavior on supported Android versions and document local draft retention/account-switch behavior.
6. Run the company-required dependency, static analysis, and independent security reviews; replace debug signing with authorized release signing.

No claim of production security or privacy compliance is made.
