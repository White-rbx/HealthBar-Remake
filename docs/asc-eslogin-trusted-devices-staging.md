# ESLogin Edge v17 Trusted Devices

The protected STAGING sign-in page offers **Remember this browser** as an unchecked option. ArcScriptCenter registers it only after a user-verified Passkey sign-in on a normal account. The random account-scoped Device ID cannot authenticate by itself. The host-only cookie contains a separate 256-bit secret and uses Secure, HttpOnly and SameSite=Strict. D1 stores a SHA-256 digest of the credential. A successful restore rotates the secret atomically and issues a short website session of at most eight hours. Trust expires after 30 days and rotation does not extend it.

**Continue with a remembered browser** is available after the linked website session expires. A website session restored from trust cannot approve Loader pairing. Sign in with a Passkey, then explicitly approve the one-time code. The database enforces this rule even on Edge v16. Roblox never receives the browser credential.

MyAccount lists up to 12 unexpired registrations under **Security & Privacy → Trusted Devices**. It displays the masked ID, coarse browser name, registration time, last authenticated website session check or restore, and expiry. It stores no full user agent, hardware ID, IP address or fingerprint in the device record. Clearing cookies or changing browser profiles can leave an old registration to remove. Private windows generally forget their cookies when they close.

Rename, revoke, revoke all and forget require fresh Passkey verification. Revoking a device ends its linked website session. Forget ends a linked restored session and lets a fresh Passkey session continue. Individual session revocation removes linked trust. Sign out of all devices, recovery, recovery-code regeneration, account deletion and Passkey removal invalidate trust. Account restrictions remove trust. Deletion cancellation cannot recreate credentials, permanent deletion cascades to device records, and the existing isolated cleanup removes expired registrations every 15 minutes.

## STAGING operations

Apply the [additive migration](../migrations/asc_trusted_devices_ISOLATED_QA_ONLY.sql) only to asc-eslogin-passkey-isolated-qa-20261125 before enabling ASC_ACCOUNT_TRUSTED_DEVICES=isolated-qa-enabled. Use the exact Edge bundle from consolidated CI, verify its manifest and commit, and validate the undeployed version before shifting traffic. Preserve Access, Turnstile and the five Gateway v7 routes.

To roll back, return arcscriptcenter-eslogin-edge-qa to Edge v16 (4984ad7a-8223-4c2a-9ee0-21dabfc92c91) at 100%. Keep the additive migration, Access and Gateway v7. Edge v16 has no restore endpoint. Previously restored website sessions may remain usable until revoked or expired, with the D1 pairing restriction still active.

## Owner UAT

Owner-reported **13/13 PASS** on 29 November 2026 for Edge v17 in protected STAGING.

1. Remember this browser defaulted to off.
2. Opting in registered the browser.
3. Re-registering did not create a duplicate.
4. Masked Device ID displayed correctly.
5. Current Browser displayed correctly.
6. Trust expiry displayed.
7. Rename Device required and accepted a Passkey.
8. Continue with a remembered browser worked.
9. Loader pairing still required a fresh Passkey.
10. Forget This Browser worked.
11. Revoke Device worked.
12. Revoke All Trusted Devices worked.
13. The previous session could not return after revocation.

See the [final acceptance checklist](asc-client-sandbox-qa.md#final-owner-uat-checklist) for remaining live HTTPS, physical Roblox, and account lifecycle checks.
