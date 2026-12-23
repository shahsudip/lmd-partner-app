# Known Limitations

1. Live Google/password authentication, session, OTP, submission, and upload behavior require the authorized Partner App backend, staging URL, OAuth configuration, and approved test identities.
2. The supplied local router accepts one flat initial room. Multiple-room UI and local draft serialization exist, but a live multi-room payload is blocked until an authoritative `rooms[]` contract is supplied.
3. Encrypted local draft recovery is not server-side draft persistence. It stores supported text and room fields bound to the partner email; images/documents, OTP verification, and MOU acceptance are not persisted.
4. Property image camera/gallery/file selection is implemented but has not been physically exercised. Protected onboarding and document/image picker access require an approved test identity.
5. KYC, bank ownership verification, digital MOU persistence, approval/correction, seller provisioning, inventory, bookings, and settlements remain backend-dependent and unverified.
6. The current physical test covers the Mi A3 home/login/empty-validation/keyboard path only. Full onboarding, rotation, tablet/device-class, and protected-screen behavior remain pending.
7. Release signing, production OAuth package registration, security/privacy approval, company release approval, and production distribution are not complete.
8. A private GitHub destination is not configured. Company authorization for the proposed personal-account repository has not been supplied; no repository creation or push is authorized.
