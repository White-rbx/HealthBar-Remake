# ESLogin Edge v17 Trusted Devices

The protected STAGING sign-in page offers **Remember this browser** as an unchecked option. ArcScriptCenter registers it only after a user-verified Passkey sign-in on a normal account. The random account-scoped Device ID cannot authenticate by itself. The host-only cookie contains a separate 256-bit secret and uses Secure, HttpOnly and SameSite=Strict. D1 stores a SHA-256 digest of the credential. A successful restore rotates the secret atomically and issues a short website session of at most eight hours. Trust expires after 30 days and rotation does not extend it.

**Continue with a remembered browser** is available after the linked website session expires. A website session restored from trust cannot approve Loader pairing. Sign in with a Passkey, then explicitly approve the one-time code. The database enforces this rule even on Edge v16. Roblox never receives the browser credential.

MyAccount lists up to 12 unexpired registrations under **Security & Privacy → Trusted Devices**. It displays the masked ID, coarse browser name, registration time, last authenticated website session check or restore, and expiry. It stores no full user agent, hardware ID, IP address or fingerprint in the device record. Clearing cookies or changing browser profiles can leave an old registration to remove. Private windows generally forget their cookies when they close.

Rename, revoke, revoke all and forget require fresh Passkey verification. Revoking a device ends its linked website session. Forget ends a linked restored session and lets a fresh Passkey session continue. Individual session revocation removes linked trust. Sign out of all devices, recovery, recovery-code regeneration, account deletion and Passkey removal invalidate trust. Account restrictions remove trust. Deletion cancellation cannot recreate credentials, permanent deletion cascades to device records, and the existing isolated cleanup removes expired registrations every 15 minutes.

## STAGING operations

Apply the [additive migration](../migrations/asc_trusted_devices_ISOLATED_QA_ONLY.sql) only to asc-eslogin-passkey-isolated-qa-20261125 before enabling ASC_ACCOUNT_TRUSTED_DEVICES=isolated-qa-enabled. Use the exact Edge bundle from consolidated CI, verify its manifest and commit, and validate the undeployed version before shifting traffic. Preserve Access, Turnstile and the five Gateway v7 routes.

To roll back, return arcscriptcenter-eslogin-edge-qa to Edge v16 (4984ad7a-8223-4c2a-9ee0-21dabfc92c91) at 100%. Keep the additive migration, Access and Gateway v7. Edge v16 has no restore endpoint. Previously restored website sessions may remain usable until revoked or expired, with the D1 pairing restriction still active.

## Owner UAT on Android and desktop

1. Confirm **Remember this browser** starts unchecked. Sign in with a Passkey with and without opting in. Re-sign in with opt-in in the same profile and verify there is still one registration.
2. Check the masked ID, browser name, current-browser indicator and expiry. Rename using a fresh Passkey. Check a separate profile and a private window.
3. Once the short website session expires, use **Continue with a remembered browser**. Confirm MyAccount opens and Loader pairing still asks for fresh Passkey sign-in. Sign in and explicitly approve a one-time code.
4. With disposable accounts, test Forget This Browser, Revoke Device, Revoke All Trusted Devices, individual session revocation, sign out everywhere, recovery, and deletion cancellation. Confirm old trust stays revoked and an unrelated account is unaffected.
5. Verify Google Password Manager and existing Loader, Rejoiner and Arcsen flow. The earlier ESLogin 1.0 mobile UI preview passed 10/10. Record the new website UAT separately.
