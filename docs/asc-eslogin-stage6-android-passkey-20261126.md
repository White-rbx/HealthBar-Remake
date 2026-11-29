# ESLogin Stage 6 — protected Android QA observations (2026-11-26)

**Scope:** STAGING-only `arcscriptcenter-eslogin-edge-qa`, GitHub PR #16 Draft. No Production change, no public Allow Everyone, no credential disclosure.

## What was verified

- Protected Android Chrome website loaded on the actual device through Cloudflare Access; staging account website's Login, Sign In and MyAccount shells were displayed.
- Real Android credential creation prompted for a Passkey; after device approval the website displayed **Passkey registered.** and MyAccount.
- Cloudflare isolated synthetic D1 aggregate after registration: **1 account, 1 passkey, 1 active web session, 8 recovery-code records**, foreign-key violations 0. No recovery code values were queried or recorded.
- The tester confirmed signing out and signing back in using the real Passkey. Aggregate D1 session history then showed multiple web sessions, including revoked sessions and a current session, consistent with the reported logout/login cycle. This is **live Android Login PASS** by observed client outcome and aggregate storage.
- Backup Passkey with the **same Google/Android authenticator** returned the expected native WebAuthn error indicating the credential is already registered for the relying party. No second independent authenticator is available. The normal WebAuthn exclusion policy is retained. **Real Backup PASS is not claimed.**
- Real Recovery was **not performed**: it revokes existing authenticators/sessions and replaces recovery codes. Only disconnected Chromium virtual-authenticator integration tests cover successful Recovery. **Real Recovery PASS is not claimed.**

## Duplicate backup error UX fix

- GitHub branch: `feedback-appeal-release-track`.
- GitHub commit: `a17350e9863cf667d6559cb4de0251fe079ec7f7`.
- `sandbox/asc-account/passkey-client.js` and bundled source `.txt` now translate native duplicate-backup `InvalidStateError` into actionable, non-sensitive UI copy while preserving the original WebAuthn exclusion and backend behavior.
- `sandbox/asc-account/login-pages.test.mjs` verifies no `passkey/backup/verify` request is sent after this browser-side failure.
- GitHub Actions consolidated CI: `45727947314` **SUCCESS**; Stage 16.80 offline QA: `45727947315` **SUCCESS**.

## Cloudflare snapshot from the Stage 6 test

- Independent ESLogin STAGING Worker **Version 10**: `d615ff9c-7631-499e-9031-b1b2ca2b96d5`, 100% traffic.
- Version 10 is a narrow replacement of the two client-source spans inside the checked Version 9 Worker bundle. Eight bindings, including QA-only D1, rate limiter, secret bindings and Passkey launch flags, remain intact.
- Emergency rollback target is Version 9 `10dd5161-b452-46fc-a6c2-53f28437a79c`.
- Cloudflare Access remains a single **Allow Email** identity on the independent Worker, with no Everyone allow and no OPTIONS bypass. The tester's email is intentionally omitted from this public report.
- Original Account QA Worker remains Version 10 `6b9420db-381c-4d53-8692-a82b76399b52` at 100% traffic; Production unchanged.
- Latest read-only D1 aggregate: **1 account, 1 registered Passkey, 8 recovery-code records, 0 currently active web sessions**; foreign-key violations 0. Do not infer an authentication failure from the lack of a currently live session; it may expire or have been signed out.

## Cross-device and recovery readiness on 29 November 2026

The Edge v18 CI ran ESLogin registration, sign-in, backup, pairing and recovery with virtual authenticators in mobile and desktop Chromium. The new physical Verified Account acceptance confirms fresh Founder Passkey verification on Android in its approved workflow. Physical cross-device sign-in, independent backup enrollment, and recovery remain open. [Edge v18 CI](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46266316926) · [Owner UAT evidence](asc-client-sandbox-qa.md#verified-account-owner-uat)

Google Password Manager can sync credentials and compatible browsers can also use a nearby device to authenticate with a passkey. Verify a second-device sign-in and an independently enrolled backup credential as separate cases. A test on two compatible phones can exercise the cross-device path without using a PC. Check which provider the system prompt offers and use the existing approved Access identity. [Google Passkey support](https://developers.google.com/identity/passkeys/supported-environments)

Run recovery only on a disposable QA ArcID, using a recovery code kept private and a fresh credential. Confirm an existing session is revoked, old credentials fail and the used code cannot be reused. Keep the Founder account outside recovery testing. See the [consolidated mobile checklist](asc-public-release-tracker.md#one-mobile-acceptance-checklist).
