# Partner App Backend Meeting Questions

Please answer these questions in the approved company channel and identify an owner for each contract:

1. Is `backend/router.mjs` the intended Partner App contract or only a prototype? What is the authoritative contract version and service owner?
2. What is the authorized staging HTTPS base URL, required network access, deployment version, and request-correlation scheme?
3. What are the authentication issuer/audience, token lifetime, refresh/revocation rules, and approved pending/approved/rejected/seller test identities?
4. What Android/web Google OAuth client IDs, redirect URI, package ID, and signing fingerprints must be registered? What safe OAuth test account is available?
5. What are OTP enablement, test-phone, delivery, rate-limit, expiration, and verification rules?
6. What server-side draft create/read/update/delete or upsert contract is required, including IDs, partial saves, concurrency, attachment references, retention, and resume behavior?
7. What typed `rooms[]` schema, per-room validation, add/edit/delete behavior, inventory/date rules, and atomic submission behavior replace the current single-room payload?
8. What upload formats, byte limits, malware scanning, encryption, private-storage model, signed URL or multipart flow, retry/resume behavior, retention, deletion, and audit events are required?
9. Which KYC fields/documents and verification provider are authoritative? What are review states, failure reasons, correction/resubmission steps, and retention rules?
10. Which bank ownership verification provider and states are supported? What should be masked, returned, retained, or deleted?
11. What are the immutable MOU text/version/locale, acceptance or e-signature method, evidence receipt, amendment, and reacceptance rules?
12. What are the approval/rejection states, correction endpoints, reviewer audit, notifications, and status polling/webhook behavior?
13. When is a Seller created? What are idempotency, tenant/role mapping, seller-session, recovery, and approved Seller Portal URL rules?
14. What are the authorized contracts for dashboard, inventory, bookings, cancellations/refunds, and settlements, including pagination, state transitions, fees, payout schedules, and test fixtures?
15. What API error catalog, idempotency keys, rate limits, upload retry rules, outage behavior, support contacts, privacy retention, and deletion procedures apply?
16. Please confirm the commission and listing-fee policy/units present in the local adapter scaffold before any transaction flow is enabled.

Do not send production secrets, real KYC/bank data, or personal credentials in meeting notes. Use the approved secret-sharing channel for test credentials.
