# ArcScriptCenter × ExperienceSettings public release tracker

**Decision on 30 November 2026 (Bangkok) — Verified Account remains accepted in protected STAGING. Public release remains NO-GO.** Account Edge v19 serves MyAccount and Verified Account behind the existing Access policy. Owner acceptance of Verified Account was recorded on v18. Pairing Gateway v7 serves the existing five-operation protocol.

## Roadmap

| # | Area | Status | Evidence or remaining work |
|---|---|---|---|
| 1 | Feedback & Appeal | Partially completed | The integrated Worker candidate passed 15 synthetic HTTP checks. Finish native mobile submission, authenticated Admin review, and receipt and appeal history acceptance against the release build. [QA](feedback-integrated-candidate-runtime-pass-20261118.md) |
| 2 | Ban & Restricted Mode | Partially completed | Separate staging Ban API and gated Loader/Arcsen previews exist. Confirm restricted tools, warning order and rejoin on the authorized mobile runtime. Existing case moderation keeps its original routes. |
| 3 | ESLogin 1.0 | Completed in STAGING | Original standalone mobile interface 10/10 owner-reported on the accepted build. [Mobile UAT](asc-eslogin-tester-id-preview.md) |
| 4 | Pairing Gateway | Completed in STAGING | Owner Android Termux accepted the browser-approved pairing, session, heartbeat, logout and revoked-session checks. Only the five approved Gateway operations are in scope. [Acceptance](asc-client-sandbox-qa.md) |
| 5 | Account Security & Trusted Devices | Completed in STAGING | Edge v17 Trusted Devices 13/13 owner-reported. Backup and recovery on physical devices are tracked under cross-device authentication. [Trusted Devices](asc-eslogin-trusted-devices-staging.md) |
| 6 | MyAccount & Leaderboard | Partially completed | Edge v13 Android Bio, profile, visibility and badge toggles passed. The protected QA candidate covers independent Profile Moderation, consented sharing and role-scoped queue badges. Part A passed on Android. Part B remains open pending a QA Profile Moderator binding and a request from a separate applicant. [Profile UAT](asc-v13-uat-arcsen-account-card.md) |
| 7 | Achievement System | Partially completed | The original 15-entry catalog is preserved. Native Feedback awards use verified cases and approved decisions. Simulated streak and accumulated usage pass isolated regression. Live activity and Legacy Account remain gated. [Achievements](asc-private-account-achievements-staging.md) |
| 8 | Legacy Data Audit | Partially completed | 972 historical usage subjects, 935 provisional candidates, 933 opted in, and 136 of the opted-in cohort with zero Usage Time. Final pre-cutoff participation, prior opt-outs, exclusions, ownership and historical dates still require evidence. [Reconciliation](asc-legacy-real-data-reconciliation.md) |
| 9 | Legacy Migration WarningUI | Requires Owner UAT | Standalone fixture includes two orientations, queued policy priority, expiry, duplicate prevention, local handoff and all eligible/ineligible cases. The original Loader notice keeps its existing scheduling. [Mobile preview](asc-legacy-migration-notice-staging.md) |
| 10 | Loader, Rejoiner & Arcsen Integration | Requires Owner UAT | The client rejects stale profile and pairing responses, keeps verified progress across a same-account status refresh, and erases local state before waiting for logout. A delayed or cancelled pairing only revokes its own obsolete session. Automated account card, Send-button, and Rejoiner-lock regressions passed. An authorized supported native HTTPS host is required for authenticated in-client UAT. [Client acceptance](asc-client-sandbox-qa.md) |
| 11 | Cross-device Authentication | Requires Owner UAT | Android Chrome Passkey registration and sign-in were previously accepted. Physical backup, account recovery and cross-device operation with an independent device or authenticator remain open. [Android evidence](asc-eslogin-stage6-android-passkey-20261126.md) |
| 12 | Trusted Usage Time Collection | Blocked | Private progress remains readable. The tracking flags and proof binding are absent on deployed STAGING. Authenticated session presence supplies no independent gameplay provenance. [Reconciliation](asc-legacy-real-data-reconciliation.md) |
| 13 | Verified Account System | Completed in STAGING | Owner confirmed physical Android **17/17 PASS**, with 0 failures and 0 skips on protected Edge v18. [Owner UAT](asc-client-sandbox-qa.md#verified-account-owner-uat) |
| 14 | Live Legacy Migration | Blocked | The existing atomic migration and rollback regression tests use synthetic claims. The Founder must approve the actual cutoff, exclusions, dated source, and independent Roblox ownership verification. The new badge and public profile matching do not authorize a transfer. [Migration candidate](asc-legacy-migration-staging.md) |
| 15 | Production Backup & Final QA | Partially completed | Read-only recheck found matching schema on Production and the isolated 22-table clone, clean integrity checks and a current bookmark. A private full SQL archive and isolated import remain unverified. [Recovery evidence](feedback-appeal-production-d1-readiness-20261117.md#read-only-readiness-recheck-on-29-november-2026) |
| 16 | Public Release | Blocked | Requires supported native runtime and platform review, final Production-specific security and recovery evidence, and explicit Founder authorization to release. |

**Totals** — 16 categories. Completed in STAGING 4, partially completed 6, in progress 0, pending 0, blocked 3, requires Owner UAT 3.

## Verified Account in protected STAGING

- The signed-in web session supplies the ArcID. The protected form collects Roblox UserId and username plus optional supporting information. The same form confirms ArcScriptCenter account control for users referred from an official moderated Discord ticket.
- The Founder filters by ArcID and status, sees pending and reviewing counts, reviews any approved private legacy evidence, and can run a public Roblox ID/username consistency check. A matching profile and historical participation are separate from ownership. Verified Account is a separate badge, represented by the approved request state and unique across an ArcID and a Roblox ID.
- Review, additional information, approval, denial, revocation and verification-only restrictions are audited. Each Founder decision requires a new user-verified Passkey assertion tied to the web session, ArcID, request revision and exact action. Approval also requires explicitly confirming account control and evidence review before the assertion. Requests and their audits are pruned with account deletion.
- The D1 admission statement serializes and guards concurrent requests. The defaults are one active request per ArcID, a 10-minute submission cooldown, three accepted requests per rolling 24 hours, a 24-hour denial cooldown, and 150 accepted requests globally per rolling 24 hours. Retries with the same request ID and payload return the existing status. New submissions validate Turnstile hostname and action. Quota responses return HTTP 429 with Retry-After.
- The Founder may apply verification-only restrictions of 1 hour, 24 hours or 7 days after confirming abuse. Restrictions leave account moderation and Violation appeals independent. The history is bounded by the admission cap, follow-up limits, and scheduled cleanup. Denied and revoked requests and their associated history are retained for 180 days. The cleanup retains active restrictions until they expire.
- The rollout applied the additive schema to the isolated Account D1 and configured `ASC_VERIFIED_ACCOUNT=protected-isolated-qa-enabled` on the protected Account Edge. The owner-confirmed ArcID was checked against an active QA account with a Passkey and stored in the `ASC_VERIFIED_FOUNDER_ID` secret binding. The activity and migration flags remain disabled. Discord participation remains optional.
- For rollback, disable the feature binding or return to Edge v17. Keep the additive D1 tables and audit unless an approved retention or rollback decision calls for changes.

## Accepted physical Android UAT

Verified Account on protected Edge v18 passed **17/17**, with **0 FAIL and 0 SKIPPED**. The owner reported Requester Account **5/5**, Founder Administration **7/7**, and Badge & Security **5/5** on 29 November 2026. This area is accepted for v18. [Recorded Owner UAT](asc-client-sandbox-qa.md#verified-account-owner-uat)

## Protected STAGING baseline before Profile Moderation and Achievement completion

| Resource | Observed deployment and isolation |
|---|---|
| `arcscriptcenter-eslogin-edge-qa` | Notification Badge baseline v22 at 100%, version `9c1990a3-f233-4ffc-b3c0-22d6445424a1`, deployment `16abd4e4-af0d-4d95-8882-a15342c6df4d`. Retain v22 for rollback when activating the tested profile and achievement candidate. Access keeps its single-email rule and no OPTIONS bypass. Turnstile remains bound. |
| `arcscriptcenter-eslogin-pairing-qa` | v7 at 100%, version `682e232e-dcd4-402b-ba6e-9605aa7be73c`. The existing public protocol contains `pair/start`, `pair/poll`, `session`, `heartbeat`, `logout`. Account and administrative website operations are outside that protocol. |
| Account QA D1 | Both Workers bind `asc-eslogin-passkey-isolated-qa-20261125`. The additive schema created four tables, four indexes and two audit triggers. Readback returned `quick_check=ok` and zero foreign-key violations. Request, audit and legacy-evidence tables started empty. Its database ID differs from both API STAGING and Production. |
| `arcscriptcenter-api-staging` | v47 at 100%, version `78d736e3-4bde-4031-8a0b-38c4bd4e6888`, bound to `arcscriptcenter-staging`. |
| `arcscriptcenter-dashboard-staging` | Latest Pages Preview deployment `b98bf3f2-b2f2-4a6b-a0c2-2cb866f8aefb`. |

ESLogin Worker version URLs remain disabled. At the v18 deployment, five anonymous Account Edge checks returned the Access challenge and five verification and migration requests to the public Gateway returned 404. After the v19 deployment, all four anonymous probes for MyAccount, Sign In, JS and CSS redirected to Access. The v19 readback also confirmed identical bindings and runtime settings to v18, no Profile Moderator assignment, unchanged Gateway v7 and Production, and ten existing D1 databases.

## Rollout evidence

- Landed Worker source [`fa88d55`](https://github.com/White-rbx/HealthBar-Remake/commit/fa88d55621c954e1990fc5bc971b2974eae2c758). Both [consolidated QA](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46266316926) and [verified-history QA](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46266316925) passed. The uploaded v18 Worker matched the [tested CI artifact](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46266316926/artifacts/15311774078) at SHA-256 `5a20062259de2a132960d374e01e45bff26bff18353b5c134f2fc8e7d76b8d45`.
- Targeted local QA passed 113 checks, including 57 Luau and Loader checks. The focused Chromium CI suite passed 4 checks, including a 320 px touch viewport with distinct applicant and Founder sessions, virtual Passkeys, confirmation dialog cancellation, proof replay rejection, and separate badge and achievement storage. Live anonymous boundary checks passed 10. Each of those scoped suites finished with zero failures and zero skips.
- The 150-request rolling limit and the 180-day retention boundary were verified against synthetic local data. Founder approval and revocation, private audit, request statuses, request replay, expired sessions, and evidence display were verified in automated QA. The protected database began with empty request and historical evidence tables.
- The focused follow-up ran **96 automated checks** with **0 failures and 0 skips** across the selected suites. This includes 58 Luau/Loader checks, 31 account, Passkey, Gateway and aggregate-review checks, 2 synthetic legacy migration checks, and 5 workerd/SQLite activity and Passkey checks. The standalone WarningUI and Loader notice regressions cover priority, expiry, duplicate suppression, cancellation, and synthetic handoff.
- The aggregate legacy dry run still returns 935 provisional candidates and an undetermined eligible count. The synthetic run returned 63 eligible of 65 and zero case conflicts. The activation template now requires approved independent ownership evidence and leaves Roblox OAuth disabled. [Ownership review](asc-legacy-real-data-reconciliation.md#owner-approvals-and-activation-order)
- Both deployed Workers lack the live activity flags and proof binding. Privately reading progress through heartbeat is enabled. The synthetic D1 checks cover bounded, deduplicated intervals and opt-in. Before any rollout, require a platform-supported trusted origin for activity tied to the subject, with timestamps, consent, deduplication, and retention defined. A valid Loader session confirms account access and grants no gameplay evidence. [Usage Time reconciliation](asc-legacy-real-data-reconciliation.md#usage-time-discrepancies)

## 30 November independent backend follow-up

The owner uses Roblox Official. Physical client acceptance is deferred while that setup is in use. The 16 roadmap classifications and accepted 17/17 Verified Account Android results carry forward.

- **Verified baseline.** Both [consolidated CI](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46389031426) and [offline history CI](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46389031398) passed on [`dff42ab`](https://github.com/White-rbx/HealthBar-Remake/commit/dff42ab694f615940a3f4a3308f616201f50fe5f). Consolidated CI exercised mobile and desktop Chromium Passkey registration, login, backup and recovery with virtual authenticators. The accepted physical cross-device scope stays separate.
- **#6 / #10 / #11 — Independent regression.** The focused account security, Passkey, profile moderation, Leaderboard, Gateway and SQLite runs passed. Profile tests covered account-scoped visibility, unauthorized and expired sessions, fresh moderator consent, withdrawal, report handling, and independent activity consent. Workerd reconfirmed profile and session lifecycle. Native Arcsen appearance, Send state, rejoin and multi-device Passkeys still need physical acceptance.
- **#8 / #12 — Legacy data and capacity.** The earlier [aggregate audit](asc-legacy-real-data-reconciliation.md) recorded 266 daily subjects, 1,248 yearly subjects and 40,727 account-wide D1 rows written in its partial reporting window. These observations do not establish the identity or usage of a Roblox participant. Edge v18 and Gateway v7 readback found no bindings enabling new activity collection, legacy linking, or migration. Preserve existing totals and keep collection disabled until a trusted source can independently attest to participant and interval.
- **#14 — Legacy ownership.** Direct migration guards and credential-bound claims passed with synthetic fixtures. An approved Verified Account badge supplied no migration link. Expired or revoked sessions, conflicting or duplicate claims, invalid revisions and excluded subjects received no transfer. A reviewed rank-62 participant with zero recorded Usage Time received the one-time achievement in the fixture. [Ownership options and limits](asc-legacy-migration-staging.md#non-oauth-ownership-review-proposal-30-november-2026)
- **#15 — Metadata and restore.** The original offline metadata suites passed **5/5** and **6/6**. The [local D1 harness](../sandbox/asc-account/workerd.test.mjs) measured **10 → 0 rows written per table** for ten identical updates and exercised consent races and a failed rollup batch. The synthetic private-file restore run passed **6/6**. Measured hosted D1 trial and portable Production recovery remain blocked on a fresh authorized isolated target. [Efficiency evidence](asc-legacy-real-data-reconciliation.md#local-d1-metadata-and-consent-verification) · [Recovery evidence](feedback-appeal-production-d1-readiness-20261117.md#capacity-and-next-private-restore-attempt)
- **Boundary recheck.** Production API remained on its verified version. Protected Edge v18, Gateway v7, the existing Access rule, and Turnstile were confirmed by readback. No database, route, deployment, secret or billing plan was changed.

## D1 inventory and retention review (30 November 2026)

Read-only Cloudflare inventory confirmed 10 D1 databases (account limit previously returned as 10), 14 current Worker settings checked successfully, and three Pages projects. No D1 bindings were returned in the inspected Pages project deployment configurations. The Worker Settings snapshot listed bindings to eight databases. Effective deployed versions were checked separately below.

| Database | Worker Settings bindings | Disposition |
|---|---:|---|
| arcscriptcenter-db | 1 | Preserve Production |
| arcscriptcenter-staging | 3 | Preserve STAGING |
| asc-eslogin-passkey-isolated-qa-20261125 | 2 | Preserve ESLogin protected QA |
| asc-universal-violation-qa-20261121 | 1 | Preserve currently bound QA |
| asc-banned-token-isolated-qa-20261121 | 1 | Preserve currently bound QA |
| asc-banned-center-v2-integration-qa-20261120 | 2 | Preserve currently bound QA |
| asc-unknown-trash-qa-20261118 | 2 | Preserve currently bound QA |
| asc-stage1684-identity-sandbox-20261117 | 1 | Preserve currently bound QA |
| asc-prod-backup-restore-20261117 | 0 | Preserve confidential Production logical clone; not a disposable QA target |
| asc-stage1658-prodlike-20261115 | 0 in Settings | Preserve. The active Sandbox v19 deployment binds this database |

Read-only inspection of the last candidate returned 34 tables including the Cloudflare internal table, 33 application tables, four triggers, 438,272 bytes and quick_check=ok. Application-table COUNT queries (excluding the Cloudflare internal table) found 12 rows total: eight quota rows and four rows across push subscription, push health and two test-control tables. Feedback cases, usage subjects, daily/yearly usage, public leaderboard metadata and webchat message tables were empty at inspection. No record values or credentials were retrieved. All COUNT results reported zero rows written and changed_db=false.

**Retirement recommendation — keep `asc-stage1658-prodlike-20261115` and preserve the confidential Production recovery clone.**

| Evidence | Read-only observation |
| --- | --- |
| Effective Worker binding | `arcscriptcenter-merge-sandbox-1658` v19 serves 100% and binds the candidate as `DB`. Latest uploaded v20 has no such binding. Worker Settings omitted the v19 binding, so it cannot establish whether the D1 is in use. |
| Rollback and history | Checked 166 retained Worker versions across 14 scripts. All 19 references belong to Sandbox v1–v19. The preceding v18 deployment and earlier recorded Android Push and Feedback rollbacks depend on this D1. No current Worker Preview or version URLs were listed for this Sandbox. |
| Current execution | Sandbox remains Access-protected with a five-minute cron. Filtered Analytics showed 576 D1 rows written on 29 Nov UTC and 230 on 30 Nov UTC at the partial-day read. The corresponding Sandbox Worker returned 287 and 114 invocations. Cron is consistent with this cadence. Aggregate metrics cannot identify an individual API caller. |
| Pages, GitHub and API consumers | Checked all 56 returned Pages deployment configurations across the three projects, with zero matching D1 bindings. The archived [one-shot CI](../.github/workflows/feedback-runtime-once-20261117.yml) references named and immutable Sandbox previews, runs only on edits of that workflow, and has no current preview. The scoped audit returned nine D1 query events, a bookmark lookup and a metadata read since 17 Nov. The sample includes inventory review traffic. The records returned do not close the review of separately held API credentials or external automation. |
| Retained data | The target has 33 application tables, healthy integrity with zero foreign-key violations, and an available Time Travel bookmark. One previously tested Push subscription is still enabled, with its last update dated 15 Nov UTC. The Push outbox is empty. The earlier 12-row inventory also recorded quota, health and test-control state. Treat the subscription as confidential and decide its retention and revocation through approved controls without copying its endpoint. [Push design](stage16-71-android-web-push-sandbox.md) |

Retirement would require a separate owner-approved change to retire or replace the protected Sandbox deployment and cron, reconcile its rollback dependencies and external clients, and decide the disposition of retained data. A reused database cannot free a slot for an independent restore and must satisfy equivalent isolation and retention gates. Until those dependencies are resolved and the owner approves a specific retirement, keep all 10 databases. The archived Production clone is a recovery resource.

## MyAccount mobile navigation and protected v19 rollout (30 November 2026)

Owner-reported Android Edge v18 evidence: regular QA account displays a saved profile and a pending private review; Founder QA displays Admin Panel but only Verified Account controls. This is partial browser UAT, not moderator approval or publication acceptance. Owner reports a single device; physical cross-device acceptance remains deferred. The owner requested easier mobile navigation.

The [first consolidated run](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46402606919) failed in the simulated DOM before Chromium started. The new section navigation assumed browser methods missing from that fixture, breaking five Login/MyAccount tests. The fixture now models the navigation DOM and the real-browser suite verifies the same entrypoints. JS/TXT and CSS/TXT are checked byte for byte.

MyAccount opens on Overview. Profile & Bio, Review & sharing, ESLogin, Awards, Security, Support and permission-controlled Administration show only related content. All sections remains available. Profile Review shows the action allowed by the saved state. Saving Join Leaderboard establishes eligibility. Request review submits a private snapshot, approval leaves it private, and sharing requires another explicit action. The browser suite exercises 320, 360, 390 and 430 CSS pixels, 740 × 360 landscape, and desktop.

The active Edge v18 had the profile review and moderation flags, with neither an account moderator binding nor a profile moderator assignment. Verified Account Founder derives from a separate protected binding. The new `ACCOUNT_PROFILE_MODERATOR_IDS` grants only profile review. Queue and Passkey decision routes require that role, a normal account, and an active web session. A decision also requires a fresh Passkey bound to the request and the pending content. Self-approval remains blocked. Verified Account Requests retains its existing Review History. Profile Moderation uses the existing queue and decision records. There is no profile history page. No role assignment is included. [Profile moderation details](asc-private-profile-moderation.md)

[Consolidated QA](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46405265771) and [Verified History QA](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46405265672) passed for [`ae5eca5`](https://github.com/White-rbx/HealthBar-Remake/commit/ae5eca5d6458a67caa6739e250c811815b86f222). Protected Edge v19 was deployed from the exact [CI artifact](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46405265771/artifacts/15371399151) after comparing its manifest and PR merge tree. The verified Edge bundle SHA-256 is `ce4f820b18bac1c65f79f81d6ffa38bead8d0338ae66e2b367ab11e2acc94af1`. Browser fixtures demonstrated Founder-only versus Profile Moderator-only access, Passkey approval, private approved profiles, and queue and recovery-code clearing on sign-out. Protected Android UAT for the new UX is open.

Public release remains NO-GO. The 16-category classifications and the owner's accepted Verified Account Android 17/17 carry forward.

## One mobile acceptance checklist

Keep the physical Roblox items deferred on the current official-client setup. These items record remaining acceptance and do not require switching clients. The protected-browser items can be accepted independently when the approved credentials and devices are available.

1. **WarningUI on Android** — Open the [standalone synthetic tester](../sandbox/LegacyMigrationNoticeTester.lua) in the existing authorized preview host. Check portrait and landscape safe area, text wrapping, scrolling, policy priority, expiry, dismissal, duplicate suppression and simulated handoff. [Scenario list](asc-legacy-migration-notice-staging.md#standalone-mobile-tester)
2. **Native ESLogin, Loader, Rejoiner and Arcsen** — When an authorized host supplies the supported HTTPS interface, pair and rejoin, update synthetic Avatar, Banner and theme in [protected MyAccount](https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/myaccount), and confirm refresh and Send state. Check Restricted Mode, Logout, and Hide ExperienceSettings. Check that a second QA sign-in preserves no prior profile or private progress. Submit synthetic Feedback and verify receipt scope and the conditional Violation/Appeal controls as part of that client run. The accepted physical Android Termux and offline UI tests remain recorded separately. [Client acceptance](asc-client-sandbox-qa.md)
3. **Passkey across devices and recovery** — At [protected Sign In](https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/signin), verify a compatible second-device sign-in and an independent backup Passkey on disposable QA accounts. Confirm recovery revokes old sessions and credentials and rejects reuse of the old recovery code. Keep the existing Access identity and keep recovery codes private. [Cross-device readiness](asc-eslogin-stage6-android-passkey-20261126.md#cross-device-and-recovery-readiness-on-29-november-2026)
4. **Profile Moderation and Achievements** — Follow the [focused mobile checklist](#profile-moderation-and-achievement-mobile-owner-uat). Physical cross-device Passkey UAT remains deferred.

Public release still depends on physical Owner UAT, an approved dated migration source and cutoff, exclusions, independent Roblox ownership evidence, Usage Time provenance, verified Production backup and restore, and a separate release decision.


## 30 November 2026 — Edge v21 MyAccount visual acceptance and system continuation

- **Deployment readback:** protected Account Edge v21, version `b6d4e21d-2d67-47e0-a87d-a351fe0f8da7`, at 100%. Deployment annotation identifies head `80731b7`, CI run `46410735110`, and artifact `15373839227`. Retain Edge v20 as rollback. Pairing Gateway v7 remains at 100%.
- **Owner-reported mobile visual UAT:** owner supplied an Android screenshot of MyAccount All sections showing the new icon navigation, differentiated nested panels, expanded Profile and Leaderboard visibility, and Verified Account Requests with Review History. Owner accepted the improved appearance and requested continuation of system work. This is visual acceptance, not proof of every account action or publication flow.
- **Effective deployed bindings:** Edge and Gateway still point to the same isolated QA D1. Edge private Achievement, Leaderboard preview, profile review and moderation flags are enabled. No `ACCOUNT_PROFILE_MODERATOR_IDS` binding or activity proof binding was found. No new activity recording or legacy migration activation is authorized.
- **Next system acceptance (#6/#7):** test the existing private profile request and withdrawal path, then approval using a separately authorized QA Profile Moderator and a different applicant account. Confirm approval alone remains private; sharing requires explicit consent; Show Achievements controls only badge visibility; Stop sharing removes the projection. Verify the Feedback badge is awarded only from distinct verified native account cases. Do not assign a moderator, enable tracking, alter D1, or expose additional routes without separate authorization.
- **Roadmap status:** MyAccount visual work accepted; #6 and #7 remain partially completed for functional acceptance. The existing 16-category classification, physical-device limitations and public-release NO-GO remain unchanged. PR #16 remains Draft. This entry is documentation-only, not an implementation or deployment.



## Profile Moderation and Achievement completion

- Profile moderation returns the exact actionable request and report total while limiting the detailed page to 30 rows. Administration can show the role-scoped count on sign-in. Section counts refresh after decisions and clear on sign-out. The display caps at 99+ while its accessible name retains the exact total.
- Isolated browser fixtures cover distinct applicant, Verified Account Founder and Profile Moderator access, pending review, denial, withdrawal, resubmission, approval and the private state after approval. Workerd and SQLite cover single-use WebAuthn decisions, stale review and report revisions, reports, sharing and visibility. Shared cards expose consented Feedback awards. Streak, Usage Time awards and activity counters remain private under the existing policy.
- All 15 catalog definitions remain intact. Existing native Feedback events award the first-submission and fifth-approval badges using account-scoped case rows. The SQLite activity fixture tests accumulated credit and replay deduplication. This candidate does not add an activity proof source or enable live collection. Private awards and draft previews require a completed migration receipt before displaying the Legacy Account award. The live migration stays disabled.
- Physical Android acceptance is pending for both systems and the Notification Badge. No live Profile Moderator or general Account Moderator role assignment is part of this work. Public release remains NO-GO. Stop before the Legacy Account Migration phase.

## Profile Moderation and Achievement mobile Owner UAT

Open [protected MyAccount](https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/myaccount) on Android. Use disposable QA accounts. The applicant, Profile Moderator and any test reader can sign in separately on one phone.

1. **Applicant** — In Profile & Bio, save a synthetic Bio. In Review & sharing, enable Join Leaderboard and save the draft. Request review. Check Pending review and withdrawal. Submit again for a moderation decision.
2. **Moderator and badges** — Once the owner separately approves a QA Profile Moderator assignment, use that account. Check the red count on Administration and Profile Moderation before opening the queue. Deny the first request using a fresh Passkey and check that the count drops or hides at zero. On the applicant account withdraw the denied request and resubmit. Approve the new request from the moderator account. Check the count again in portrait and landscape. The Verified Account Founder role on its own should not see Profile Moderation.
3. **Sharing and reports** — Check that an approved profile is private. Explicitly share it and inspect it from a different QA account. Use Show Achievements to hide or show eligible awards while keeping the profile visible. Report the shared QA profile from the reader, then check that the moderator sees the report. Use Stop sharing and confirm that the profile disappears from another QA account’s list.
4. **Awards and sign-out** — In Awards, refresh and expand a row in each category. Check icons and text for Earned, Not earned and Unavailable. Submit one genuine synthetic Feedback entry to check First sent. Reopen Awards after turning off Join Leaderboard and verify the award remains. Five approved Feedback entries require the existing separate Account Moderator permission. Check that Activity and Legacy Account remain gated. Sign out and verify account badges and private review details clear.


## Edge v23 Android Owner UAT — Part A (30 November 2026)

Owner-reported protected STAGING mobile acceptance: **10/10 PASS, 0 FAIL, 0 untested within Part A**. This is physical owner-reported UAT, separate from the previously reported 75/75 automated checks.

| Check | Owner result |
|---|---|
| Save synthetic Bio | PASS |
| Enable Join Leaderboard and save draft | PASS |
| Request Review and see Pending | PASS |
| Withdraw and resubmit request | PASS |
| Open and refresh Awards | PASS |
| Inspect all 15 achievement definitions and state icons | PASS |
| Expand achievements and read criteria | PASS |
| Submit first QA Feedback and see First sent | PASS |
| Disable Join Leaderboard and retain earned achievement | PASS |
| Activity and Legacy Account remain disabled | PASS |

Part B remains pending: authorized Profile Moderator notification counts and fresh-Passkey deny/approve; approval remaining private; explicit sharing, report handling, Show Achievements, Stop sharing, sign-out clearing and the five-distinct-approved-Feedback achievement under the separate Account Moderator permission. No live moderator assignment is authorized by this UAT report. Use separate disposable QA applicant and moderator accounts; the owner may switch accounts on the same Android device. Restore Join Leaderboard eligibility on the disposable applicant before the next review if necessary.

The owner accepted Part A only. Profile Moderation and Achievement System functional owner acceptance remains partial. Keep Edge v23 as the reported test baseline, v22 as rollback, Gateway v7 unchanged, PR #16 Draft, and keep live activity collection, Legacy Account Migration and public release disabled. Do not begin the next phase before the remaining owner acceptance decision. This is a documentation-only update; no live resource changes.


## Edge v23 Android Owner UAT — Part B initial results

Owner-reported first run: **3 PASS, 1 FAIL, 8 PENDING** of 12 expanded checks. Preserve the reported outcomes; the failed notification check is currently configuration-blocked, not a confirmed UI regression.

| Check | Owner result |
|---|---|
| Applicant enables Join Leaderboard, saves draft and requests review | PASS |
| Moderator sees red Administration notification and count | FAIL |
| Deny with fresh Passkey | PENDING |
| Applicant withdraws and resubmits | PASS |
| Approve with Passkey and verify count decreases | PENDING |
| Approved profile remains private | PENDING |
| Explicit sharing | PENDING |
| Other account reads and reports shared profile | PENDING |
| Applicant toggles Show Achievements | PASS (owner-reported control check; shared reader verification still pending) |
| Stop sharing and confirm reader projection disappears | PENDING |
| Five distinct approved Feedback entries award Bug Hunter / Supporter | PENDING |
| Moderator sign-out clears private details and badge | PENDING |

Read-only deployment check confirmed protected Edge v23 at 100%, neither moderator allowlist binding configured, and zero pending profile-review rows belonging to an account other than the proposed QA moderator in the isolated QA database at inspection time. No database writes were reported. These observations do not independently verify the owner's earlier submission or prove a notification UI bug. The earlier attempted role configuration was blocked; no permissions were changed. Recheck owner-authorized configuration and a separate eligible applicant's pending review before retesting. Part A 10/10 remains accepted. No Legacy Account Migration, activity activation, deployment or public release authorized by this report.


## Edge v23 QA moderator configuration follow-up

Read-only inspection found Edge v23 serving 100% and all 23 retained Edge versions lacking both moderator bindings. Profile review and sharing were enabled, and the Founder and Turnstile bindings were present. The owner-selected QA moderator matched one normal account with an enrolled Passkey. Its own profile had one pending request. No eligible pending request or reported profile from another account was in its actionable queue. One other normal QA account with a Passkey exists. The owner still needs to sign in as the separate applicant and verify its ArcID in MyAccount. The D1 checks wrote zero rows.

The targeted SQLite self-review regression passed. Profile Moderation excludes the actor's own requests from its queue and rejects decisions on its own requests. The separate Account Moderation Feedback path does not enforce the same self-review exclusion. Use a different author for the five-approval QA check. The first Android Badge result remains **FAIL**, with missing configuration and an empty eligible queue at the follow-up inspection. Part A stays **10/10 PASS** and Part B stays **3 PASS, 1 FAIL, 8 PENDING**. The earlier configuration write was blocked and this follow-up made no live changes.

### Owner configuration on Android

Open [Cloudflare Workers & Pages](https://dash.cloudflare.com/?to=/:account/workers-and-pages) in Chrome and select `arcscriptcenter-eslogin-edge-qa`. If the Settings tab is hidden on a narrow screen, enable **Desktop site** in Chrome. In **Deployments**, verify that v23 is the active version and retain it for rollback. Then open **Settings → Variables and Secrets → Add**. Select **Secret**, enter `ACCOUNT_PROFILE_MODERATOR_IDS` as the name and paste the owner-selected QA moderator ArcID by itself as the value. Tap **Deploy**, then confirm the new deployment and v23's availability in **Deployments**. Only add `ACCOUNT_MODERATOR_IDS` separately if the owner explicitly approves the broader Account Moderation permission for the Feedback test. It also authorizes account status changes. Use a separately verified Feedback author. Neither role requires changing the Verified Account Founder secret or Access policy. [Dashboard secret setup](https://developers.cloudflare.com/workers/configuration/secrets/#via-the-dashboard) · [Dashboard rollback](https://developers.cloudflare.com/workers/versions-and-deployments/rollbacks/#via-the-cloudflare-dashboard)

### Remaining Mobile UAT B

Use two distinct QA ArcIDs on one Android device. The prior PASS results for the applicant controls and Part A carry forward.

1. With the separate applicant signed in, submit one pending profile review. Sign in as the Profile Moderator and retest the red count on Administration and Profile Moderation in portrait and landscape. Confirm the moderator's own pending request is absent.
2. Deny that request using a fresh Passkey. After the applicant withdraws the denied result and submits a new review as test setup, approve it with a fresh Passkey. Check the count decreases after each decision and hides at zero.
3. Check the approved profile stays private. Explicitly share it, then read and report it from a different QA account. Verify the already-tested Show Achievements switch from the reader side, then use Stop sharing and confirm the profile disappears.
4. For Bug Hunter / Supporter, use an independently authorized Account Moderator to approve five distinct QA Feedback entries from a different QA author. Check the author receives the badge after the fifth approval.
5. Sign out as moderator and check the badge and review details clear. Report the results before Part B is accepted.

Public release stays NO-GO. Legacy Account Migration and live activity collection remain disabled.
