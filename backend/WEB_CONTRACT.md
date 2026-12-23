# Last Minutes Deal — Partner With Us
Twwios Technologies Pvt Ltd | Developer handoff

## Scope and ownership
1. Frontend developer — name to be assigned: deploy `/partner-with-us`, link website CTA to the admin portal origin, test responsive form, Google login, error and status states.
2. Backend developer — name to be assigned: mount router and implement adapter against existing Node/Mongo services; Google OAuth, private uploads, approval, seller provisioning and session.
3. QA / deployment developer — name to be assigned: staging, security, regression, production release and rollback.

## Integration contract (not existing endpoints)
Mount router at `/lmd/api/v1/partner-onboarding` on existing backend. Next rewrite already proxies `/lmd/api/*`. Install/use Express and multipart middleware in backend, not frontend. Use same-origin secure HttpOnly SameSite=Lax session cookie, CSRF protection (origin checks or token), rate limits, no-store responses, sanitized error handler. OAuth callback URL must use portal origin and this API prefix. Google OAuth state, nonce, PKCE, issuer/audience/expiry and verified email must be validated server-side. No Google secrets in frontend. Use Google subject as stable identity. Never silently elevate customer/admin accounts or link accounts solely by email; require authenticated account linking. Existing seller login remains unchanged; Google entry on new page can issue seller session only after approved seller identity is linked.

Adapter methods:
- googleStart(req): returns Google authorization URL; store one-time state/nonce/PKCE server-side.
- googleCallback(req,res): verifies callback and establishes onboarding session; no tokens in redirect URL.
- identity(req): returns verified {sub,email,emailVerified}; never trust client identity.
- publicStatus(identity): returns {status: 'draft'|'pending'|'approved'|'rejected',phoneVerified?:boolean}; no sensitive details. Existing linked sellers may return approved.
- currentAgreement(): returns approved legal text and immutable version; record acceptance timestamp and version server-side.
- sendOtp(identity,phone), verifyOtp(identity,phone,code), isPhoneVerified(identity,phone): implement with SMS provider; hashed code, short expiry, attempt limits, resend cooldown and phone binding. Disabled at launch; phone is mandatory but not verified when disabled.
- submitAtomic({identity,data,files,agreementVersion,commission,listingFee}): validate GSTIN or NOT_APPLICABLE, valid future/current India stay date, category mapping, property coordinates, bank and KYC; validate actual file bytes, size (e.g. 10 MB each), scan malware and store privately; use transaction and unique indexes on Google subject, normalized username and property identity; prevent duplicates/races; store pending application and consent audit; do not publish or mark verified automatically. Return {status:'pending'}. Avoid logging sensitive values. Clean orphan uploads. Implement retention and encryption.
- issueApprovedSellerSession(identity): return existing AuthContext User shape including role SELLER, token and vendor mapping; only for active approved seller. Existing backend must enforce vendor scope for every endpoint.

## Approval and publishing (backend work required)
Use existing admin vendor management or add a permission-protected application queue with pending/rejected/approved states and audit trail. Verify KYC/bank/property, resolve duplicates and map accommodation category IDs. Reuse existing transactional vendor creation service behind backend authorization, never expose `/lmd/api/v1/retail/vendor/admin/create` to public users. Provision customer role SELLER and vendor, create property and initial room variant/inventory, set 10% commission and zero listing fee, publish only after approval and inventory validation. Existing app and website must consume the same approved listing. Subsequent rooms and availability use existing seller modules. Rejection correction, draft persistence, multiple properties and admin queue UI are not implemented in this patch; implement before enabling if required. Existing seller account linking and live publishing need backend implementation.

## Release gates
Keep CTA disabled until adapter and approval are implemented. Backup database and deploy separate branch to staging. Test Google new/existing account, OAuth replay, CSRF, duplicate/concurrent submission, invalid files, mandatory fields, OTP off/on, wrong phone, pending access denied, approved seller session, tenant isolation, website/app listing, existing admin manual onboarding, bookings, inventory, settlements and supplier integrations. Verify no secrets or sensitive logs. Roll back by removing website CTA and disabling new backend route; preserve existing records and reconcile pending applications. No destructive migration.

## Verification
Original source inspected; only existing file changed is exact public-route exception in src/config/routes.ts. New page and integration router added. Router syntax checked with Node. Full Next build and live integration not verified; backend source, credentials and dependencies unavailable. This is an integration scaffold, not a production-ready full-stack implementation.

## Landing page revision
Public routes: `/partner-with-us` and `/partner-with-us/login`. Link the separate customer website footer to the first URL. No public admin link. Existing `/login` is unchanged for compatibility. New password endpoint requires adapter.passwordSellerLogin(email,password,req), which must validate credentials and active SELLER role before issuing a session; reject admin identities server-side. Apply login rate limits and CSRF protection. Google sign-up and login share the existing onboarding adapter. Public copy uses the original logo, benefits and zero-waste mission; verify 500+ claim and settlement terms. No property photography supplied, so landing uses typography rather than unlicensed imagery. Admin application queue, multiple room variants, actual backend adapter and website footer remain release blockers.
