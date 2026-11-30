# Legacy Account migration and release gate

**Status** — Synthetic STAGING candidate. Edge v18 and Gateway v7 are at 100% in protected STAGING. A dated source, cutoff, exclusions and an independent method for establishing ownership still need approval. Roblox OAuth remains disabled. Live linking and migration remain disabled. Public Release remains blocked on historical reconciliation and supported live QA.

The [real-data reconciliation](asc-legacy-real-data-reconciliation.md) records the Production aggregate audit and approval steps. It found 935 provisional candidates while the final eligible population remains undetermined.

The [STAGING WarningUI notice](asc-legacy-migration-notice-staging.md) is the initial migration entrypoint. It is informational and uses no recipient lookup. Actual migration remains disabled pending approved ownership verification.

## Legacy schema and trust audit

| Data | Evidence in the repository | Disposition |
| --- | --- | --- |
| Historical Leaderboard participation | Legacy Arcsen reads `/api/v1/analytics/leaderboard?period=…`, masks participant identifiers and displays up to 50 entries. [Function_Two](https://github.com/White-rbx/HealthBar-Remake/blob/ExperienceSettings-(loadstring)/Function_Two.lua#L660-L830) wires the separate time and Leaderboard consents. | The displayed feed cannot establish the full historical population or account ownership. Obtain the complete underlying membership history, including former and non-top-50 participants. Deduplicate by Roblox subject, use the earliest eligible participation before cutoff and exclude the designated test accounts. Keep the legacy membership rows intact. |
| Recorded Usage Time | The legacy presentation consumes `seconds`. [UniversalPresence](https://github.com/White-rbx/HealthBar-Remake/blob/loadstring/UniversalPresence.lua#L167-L202) sends a client-supplied `analyticsUserId` through `/api/v1/presence/heartbeat`; the settings describe approximately 30-second Worker intervals retained in D1. The actual legacy D1 schema and historical export were unavailable. ArcID stores `usage_seconds` separately. | Accept an attributable, pre-cutoff total from a reviewed historical source. Keep source and merge provenance internal. Review presence or analytics separately since it cannot establish verified gameplay duration on its own. Never treat the public ranking feed as the import source. |
| Daily Streak and activity | ArcID stores a UTC last day and a contiguous suffix. No complete, trustworthy legacy daily ledger is available in the reviewed repository. | Bring in only reviewed UTC activity dates, union with the existing ArcID streak suffix, and recalculate current streak. Preserve original historical dates in the receipt. Missing dates stay missing. |
| Achievements | The ArcID catalog defines 14 existing earned awards with server criteria. No complete legacy earned-award ledger was found in the available sources. | Import only reviewed, known awards earned before cutoff. Preserve current ArcID awards. Legacy Account comes only from the successful migration receipt. |
| Feedback, violations and appeals | [Archived feedback schema](asc-feedback-release-qa-20261117-schema-archive-20261125.sql) stores cases, timestamps, status and history. Its `claimed_user_id` is unverified. [Case ownership draft](../migrations/feedback_case_owner_links_STAGING_REVIEW_ONLY_20261119.sql) requires a verified session and receipt. [Verified history draft](../migrations/2026-11-17_stage1680_verified_violation_history_DRAFT.sql) records verified notice subjects. | Accept only independently attributable cases and user-visible notes, linked to the approved source ID. Imported records are read-only. A pending or approved case by itself does not establish historical Leaderboard eligibility. |
| Ban and Restricted Mode | [Managed ban integration](../migrations/ban_v2_full_integration_STAGING_REVIEW.sql) associates verified notices and appeals. The legacy enforcement model also has timed and typed sanctions outside the ArcID three-state account model. | Keep original enforcement active. A confirmed stronger restriction can only tighten ArcID status and revokes sessions. Hold unresolved or timed sanctions out of activation until the sanction owner confirms faithful enforcement. |
| First use or creation | Feedback and notice creation dates are event dates. ArcID creation dates belong to the new account. | Use earliest historical Leaderboard participation with verified provenance. Keep unknown first-use values unknown. |

No Production database or personal record was queried for this audit. A schema or client reference establishes what software expects, not the presence or ownership of real records.

## Integration and dry-run

The migration candidate was exercised with synthetic account links. The deployed workflow can show informational guidance in MyAccount. An eligible future claimant must consent in protected MyAccount with a fresh ArcID Passkey, and an approved independent source must verify ownership and map it to one Roblox subject and one private historical row. The prior OIDC fixture remains historical test evidence. No live rollout uses it. A Verified Account badge, approved request, public profile match, or possession of a past case receipt alone grants no migration rights.

Linking alone earns nothing. The offline-reviewed source must identify historical Leaderboard participation strictly before the approved cutoff, regardless of rank or time. Designated test subjects are excluded on both preview and write. Confirmation is bound to the preview revision and requires a fresh Passkey. One transaction writes the receipt, reconciles progress and copies eligible records. One ArcID and one Roblox subject may use the receipt. A duplicate or interrupted batch cannot partially credit progress. Prior case ownership conflicts require reconciliation.

The UI shows one Usage Time total. When an ArcID was created after the cutoff, its native total and the reviewed pre-cutoff total can be added. When overlap is possible, apply the larger total to avoid double-counting while preserving both prior totals in provenance. A missing attributable total leaves existing ArcID Usage Time intact. Future trusted activity accumulates from that baseline. Usage Time Collection is disabled. No leaderboard consent is changed by migration.

**Legacy Account** (Special) — Accounts that previously used the old system are now being upgraded to the new system. The receipt is the durable one-time award. It appears in MyAccount and private achievements, in the existing Arcsen account panel through the flagged owner-only heartbeat, and on approved shared Leaderboard cards only if Show Achievements is on. The legacy public feed is unchanged.

Run `node sandbox/asc-account/legacy-dry-run.mjs --synthetic`. The 65-row synthetic reconciliation found **63 eligible**, one designated test row, one non-Leaderboard row, and zero duplicate or conflicting cases. Eligible results included one zero-time row and one without a usable time total. There were 52 conservative overlap results and 10 non-overlapping merges. The command also accepts an offline reviewed JSON manifest with a cutoff, as-of time, snapshots and excluded subject list. It prints aggregate counts and writes no rows. The fixture cutoff is arbitrary and has no release meaning.

## Approval, production migration and rollback

1. Approve an effective UTC cutoff tied to the actual release policy. Securely provide an authorized, complete legacy Leaderboard export and designated test-account exclusions. Establish attribution, date and interval semantics, source immutability and review ownership. Reconcile the total participant count, including rows outside the public Top 50, against the full source. Keep incomplete records separate and settle overlapping totals and sanction conflicts before activation. Agree when each linked account switches to one authoritative writer. Preserve records created by the legacy system after cutoff for separate reconciliation, with no automatic second credit.
2. Approve the platform-supported ownership method and authorized reviewer separately. Require current ArcID control, approval of a single private subject match, a reviewed dated source before the cutoff, and a recorded exclusion decision. Leave ambiguous, duplicate, post-cutoff and unverified records out. Validate the results with synthetic data inside isolated STAGING and keep all five Gateway operations and activity flags as deployed.
3. Obtain separate Production authorization after a reviewed dry run. Securely snapshot and reconcile source counts, conflicts, exclusions and checksums. Preserve old tables and enforce existing sanctions for legacy and ArcID entrypoints. Reconcile deletions and source-retention restrictions before every import or restore, so an old export cannot repopulate erased records. Do not use a Production snapshot to run QA.
4. To stop the STAGING migration, leave the migration flags disabled. If a future approved release activates migration, return to the pinned prior protected Edge version to stop new writes. Keep the additive schema and migration receipts. Worker rollback does not undo D1 imports. If a future approved release needs data correction, halt new writes and reconcile by receipt, source revision, saved prior usage, subsequent native progress and case IDs. Do not blindly subtract counters or restore stale sessions or weaker sanctions. Preserve the live deletion and retention state.

## Acceptance after ownership policy approval

The future migration-specific acceptance is gated on an approved source and ownership procedure. With disposable fixtures, verify consent and fresh Passkey, a one-time receipt, reject duplicate or mismatched claims, and verify eligible zero-time and outside-Top-50 claims. Check independent visibility, restrictions and deletion behavior. The current physical tests are consolidated in the [release checklist](asc-public-release-tracker.md#one-mobile-acceptance-checklist).


## Non-OAuth ownership review proposal (30 November 2026)

Preserve the existing protected Founder review workflow and require an authenticated ArcID. Public Roblox profile matching and historical Leaderboard membership are distinct from proof of control. Verified Account approval is not a migration authorization. Discord participation is optional; no webhook, bot, private personal contact, password, cookie, recovery code or OAuth is required. Keep the current approval template unapproved and migration and trusted activity disabled.

| Review result | Migration disposition |
|---|---|
| Public profile matches, historical membership exists, but independent ownership evidence is absent | Hold; no transfer or award |
| Profile or historical source mismatch | Reject or reconcile privately |
| Fresh ArcID authentication or consent absent | Hold; no private lookup |
| Verified Account badge alone | Hold; no transfer |
| Excluded subject, existing receipt, conflicting one-to-one mapping, or evidence after cutoff | Reject or reconcile |
| Independent platform-supported ownership evidence, dated source, consent, cutoff and exclusion review all approved | Eligible for a separate authorized private dry run, not automatic live activation |

The existing runtime reads links of provider `roblox_oidc`; its archived fixture is not an implemented non-OAuth ownership method. Do not relabel a manual badge as such a link or write directly into the link table to bypass proof. A future approved provider needs its own evidence format, private reviewer workflow, expiry, single-use and one-to-one binding, revocation, audit, deletion policy and synthetic regression before enabling migration. Do not expose an eligibility-enumeration endpoint or request personal data unrelated to ownership.

Defense in depth: [c7fe9c8](https://github.com/White-rbx/HealthBar-Remake/commit/c7fe9c86028569f190e60be98462e200a1d95707) adds a fail-closed check at the existing migration entrypoint for the feature flag, nonempty credential context, matching account epoch and valid revision. [b69ba9d](https://github.com/White-rbx/HealthBar-Remake/commit/b69ba9d66ca98685d55c77f6db823488e0d12b9d) adds synthetic disabled-feature, missing-credential and mismatched-epoch assertions to the existing migration suite. CI and full integration results must be verified separately; the change does not by itself validate a fresh Passkey assertion, which remains the caller's responsibility. No deployment or real migration was performed.

The independent ownership method, cutoff, exclusion set and dated source remain unapproved. No new roadmap category or public API is introduced.
