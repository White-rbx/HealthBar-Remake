# ArcScriptCenter legacy data reconciliation

**Audit date:** 29 November 2026 (Asia/Bangkok). The Production Worker `arcscriptcenter-api` is bound to `arcscriptcenter-db`. This audit used Worker source inspection, schema metadata and aggregate D1 SELECTs. Each D1 response recorded zero rows written and `changed_db=false`. The report and committed manifest contain counts, never participant rows or join identifiers.

## Population

| Cohort | Count | What it establishes |
| --- | ---: | --- |
| All usage subjects | 972 | Legacy analytics exists. |
| Currently opted in and visible in the underlying full roster | 933 | Current consent, a stored name and a joined masked identifier. Includes 883 beyond a Top 50 listing and 136 with zero recorded time. |
| Currently opted out with a retained masked identifier | 2 | A prior sharing-path artifact. Creation time and the reason for retention are unknown. Neither row is currently in the public roster. |
| Currently opted out without a masked identifier | 37 | Current tables cannot distinguish never opted in from opted out after prior participation. |
| Provisional review queue | 935 | The current roster plus the retained-marker cohort. Eligibility still requires pre-cutoff participation, approved exclusions and ownership. |

All 935 masks joined to a usage subject. The 933 participants total **595,541 seconds**. The provisional queue totals **596,258 seconds**. These figures are source evidence, neither a final eligible count nor an amount authorized for import.

## Consent and identity findings

The active Worker upserts masked IDs when Leaderboard sharing is enabled. An explicit leaderboard revocation resets consent and clears name fields, then deletes the mask and avatar in separate statements. A heartbeat with sharing off also deletes those rows. The identifier table contains the actor key and the masked value, with no insertion timestamp. The subject table stores first and last analytics observations and the current consent flag. The avatar table is an optional cache. Daily, yearly and live-session tables provide analytics history and no historical consent flag. Source inspection shows the separate audit log used by moderation tooling does not receive analytics consent events.

A retained mask is positive evidence of a sharing-path write, not a dated consent record. Because the writes are separate, an interrupted or interleaved update could leave a mask after consent is disabled. Conversely, successful opt-out deletes the mask. Recover earlier opt-ins from authorized provenance such as retained historical consent events or snapshots, if available. Reconcile the 37 separately. The subject's first analytics date and the public Top 50 cannot stand in for first Leaderboard participation. Keep all original records and current privacy preferences.

The legacy actor key comes from a Roblox UserId supplied by the client. A matching digest narrows the row to review. A public ID, username, masked ID, nickname, or Verified Account badge supplies no independent proof of ownership or the origin of past telemetry. The protected process needs fresh ArcID Passkey verification and consent, an approved platform-supported way to verify control of the Roblox subject without Roblox OAuth, and a one-to-one link to reviewed dated evidence. Keep the key and lookup private. Only approved subjects qualify for individual lookup. The aggregate manifest contains no eligible identity list.

## Usage Time discrepancies

| Check | Result |
| --- | ---: |
| Lifetime total across all subjects | 694,737 seconds |
| Daily total across all subjects | 694,496 seconds |
| Yearly total across all subjects | 694,496 seconds |
| Lifetime ahead of daily | 8 subjects, 241 seconds combined |
| Per-subject gaps | 29–32 seconds |
| Lifetime below daily | 0 subjects |
| Daily and yearly agree within the gap cohort | 8 of 8 |
| Current participants within the gap cohort | 7 |

The Worker credits lifetime first, then writes day and year rollups in later statements. Normal credit is capped at 45 seconds. The gap sizes and the agreement of the two rollups are consistent with a missed rollup after lifetime was credited. The table state supplies no per-credit journal to prove that cause or allocate missing seconds to a day. Preserve the lifetime totals and record the discrepancies internally. Do not invent or repair daily records or rewrite totals.

The 1,106 rows cover 972 subjects from 9–29 November (Bangkok dates). There are 146 zero-second rows, and the Worker creates some such rows to record presence. They do not establish positive time or verified activity. ArcID streaks use UTC, so a Bangkok date alone cannot establish a UTC date. Hold streak conversion until there are attributable timestamps or an approved calendar compatibility rule. Keep one displayed Usage Time total. Add only non-overlapping reviewed intervals, keep the existing overlap safeguard otherwise, and retain source provenance internally. New-system activity collection stays off.

## Manifest and dry run

Repeat the [four aggregate SELECTs](asc-legacy-reconciliation-readonly.sql) as one batch. The [redacted Production aggregate manifest](asc-legacy-reconciliation-aggregate-20261129.json) contains no individual records. Validate it offline with the existing dry-run entry point:

```sh
node sandbox/asc-account/legacy-dry-run.mjs --aggregate docs/asc-legacy-reconciliation-aggregate-20261129.json
```

The actual aggregate dry run reconciles the 935 provisional candidates, produces no approved participant count and writes no rows. It rejects unexpected fields, failed read-only metadata checks and inconsistent totals. The separate `--synthetic` mode still tests 65 fixtures and 63 eligible records. Neither command transfers Production data into QA. The existing per-account dry run requires a reviewed private manifest and remains pending.

A future reviewed manifest should contain the cutoff, source revision/checksum, review approvals, the private per-subject link reference, dated participation evidence, exclusion decision, lifetime observation window, any credited date/interval coverage, overlap decision, and import revision. Keep the per-subject manifest in a restricted environment. The protected input needs an independently verified Roblox subject. The existing synthetic candidate uses an archived OIDC fixture. Live activation requires a separately approved ownership method. Do not populate private input from the aggregate manifest. The only shared evidence should be counts, totals, discrepancy categories, and approval references.

## Owner approvals and activation order

1. Approve the effective **UTC cutoff** and designate the **test-account exclusion set** through an access-controlled channel. Fill the [approval template](asc-legacy-cutover-approval.template.json) with references. Keep personal identifiers and values out of GitHub and chat. The template intentionally has no cutoff or exclusion set.
2. Provide an authorized reviewed source for dated historical Leaderboard membership, including people who later opted out. A verified historical source must cover the cutoff and define the handling of historical opt-out and erased records. Reconcile completeness against all 972 usage subjects and report any unrecoverable cohort separately. Approve the lifetime-time discrepancy rule and the source time zone before preparing any per-account manifest.
3. Approve an independent, platform-supported source of ownership proof and its allowed reviewer. Verify the claimant's ArcID using a fresh Passkey and ask for explicit consent before a private lookup. Public profile matching and the Verified Account badge are separate from migration eligibility. Roblox OAuth stays disabled.
4. Request a per-account dry run inside the restricted data boundary after the cutoff, source, and ownership controls are approved. Return only aggregate results for review. Verify claims that are valid, unverified, mismatched, duplicate, expired, excluded, zero-time, or outside the Top 50 using disposable fixtures before any activation decision.
5. Keep the legacy collection and records intact until a separately approved cutover. Grant the award only after a successful migration receipt for an eligible verified owner. Edge v18, Gateway v7, Access, Turnstile, and the five Gateway operations remain in place.

**Remaining blocker:** Full historical participation and one-to-one attribution have not been recovered. Public Release remains gated. No live rows were imported, changed or deleted.


## 30 November analytics follow-up (read-only, not a cutover snapshot)

A separate aggregate-only Production D1 readback on 30 November 2026 (Asia/Bangkok) observed the following. All six query responses reported zero rows written and `changed_db=false`. No individual account, identifier, credential, or private record was returned. The prior 29 November reconciliation and its manifest are unchanged.

| Bangkok day | Distinct usage subjects | Zero-second daily rows | Recorded daily seconds |
|---|---:|---:|---:|
| 24 Nov | 35 | 4 | 32,935 |
| 25 Nov | 38 | 6 | 42,771 |
| 26 Nov | 42 | 2 | 34,372 |
| 27 Nov | 48 | 7 | 43,164 |
| 28 Nov | 44 | 6 | 26,068 |
| 29 Nov | 54 | 8 | 44,354 |
| 30 Nov (partial day) | 266 | 44 | 95,377 |

- Daily rows and distinct subjects for 30 November: 266 each; missing joined subject rows: 0.
- Yearly rows and distinct subjects for 2026: 1,248 each.
- Of the daily cohort, 261 had first-seen timestamps dated 30 November in Bangkok and 5 had earlier dates. The first-seen date is a stored observation, not proof of a new person or account ownership.
- All usage subjects: 1,248; current Leaderboard consent: 1,192; recorded lifetime seconds: 795,133. These are separate measures, not a confirmed eligible migration cohort.
- The results corroborate the dashboard's earlier increase from 263 daily and 1,245 yearly, but not the cause of the increase. Duplicate rows were not observed in the inspected day/year; uniqueness of client-asserted identifiers is not proof of authentic users, correct activity or ownership. The queries were not pinned to one immutable source snapshot.

Keep legacy records intact, preserve consent, do not revise the historical migration manifest based on this follow-up, and keep new trusted Usage Time collection and live migration disabled. Before release, independently inspect request/error volumes and D1 resource usage against account limits; validate any spike against bounded, authorized aggregate evidence without collecting additional personal data. Actual Worker request and quota metrics were not obtained in this audit. No deploy, schema change, or historical import was performed.


## 30 November capacity readback (read-only)

Cloudflare GraphQL Analytics returned aggregate account-wide D1 metrics for 29 and 30 November UTC, and Worker invocations for 29 November UTC and 30 November 00:00–08:25 UTC (07:00–15:25 Bangkok). The 30 November D1 date bucket is partial at retrieval time and not necessarily aligned with the explicit Worker cutoff. Analytics may lag, be sampled, or exclude failed requests before execution; these are not billing-ledger measurements.

| Metric | 29 Nov UTC | 30 Nov UTC (partial) | Published Workers Free daily benchmark |
|---|---:|---:|---:|
| Worker invocations (account aggregate) | 14,452 | 15,859 | 100,000 requests |
| Worker invocation errors | 0 | 0 | Not a quota |
| D1 rows read (account aggregate) | 831,579 | 373,617 | 5,000,000 |
| D1 rows written (account aggregate) | 27,080 | 40,727 | 100,000 |

The partial UTC day corresponds to approximately 15.9% of the published Free request limit, 7.5% of the row-read limit and 40.7% of the row-write limit. Actual account plan and billing counters were not verified; the comparison is a planning benchmark only. Free quotas reset at midnight UTC, not Bangkok midnight.

The Production API accounted for 15,716 of the 15,859 observed Worker invocations on 30 November. Its D1 accounted for 372,162 read rows and 40,515 written rows in the partial daily bucket. Account-wide D1 query counts were 36,261 read queries and 20,108 write queries; query count is not equivalent to billable row count. The six observed D1 databases were compared only by aggregate metrics; no user or request-level data was retrieved.

### Capacity decision and next review

- Prioritize row-write efficiency before changing polling rates or adding services. Review existing write-heavy paths using aggregate metrics and offline/synthetic fixtures. Do not reduce security checks, consent handling, revocation, or the accuracy of accepted progress to save quota.
- Proposed internal observation thresholds: 60%, 80% and 95% of published daily limits; these are advisory only, not deployed alarms or automatic service restrictions. Obtain an end-of-UTC-day observation before estimating sustained headroom. Zero invocation errors in the selected window does not establish zero HTTP errors or zero denied requests.
- Keep new trusted activity and live migration disabled. Do not infer trusted gameplay from request volume or first-seen counts. Do not change a billing plan, buy resources, deploy, or alter Production on this evidence alone.
- The previous follow-up's missing Worker/D1 aggregate metrics are now available within these windows. Sustained load, actual billing quota, SQL restore, and ownership remain release gates.

References: [Workers limits](https://developers.cloudflare.com/workers/platform/limits/), [D1 pricing](https://developers.cloudflare.com/d1/platform/pricing/), [D1 analytics](https://developers.cloudflare.com/d1/observability/metrics-analytics/), [Workers GraphQL metrics](https://developers.cloudflare.com/analytics/graphql-api/tutorials/querying-workers-metrics/).


## Metadata write efficiency review (30 November, offline candidate only)

Read-only inspection of the existing Production Worker identified unconditional conflict updates of unchanged masked leaderboard metadata and avatar cache entries, separate lifetime/day/year credit statements, and explicit consent revocation deletes. The masking update is a candidate for suppressing redundant row writes; the avatar cache already checks for an existing row, so the potential saving there is limited to races or repeated equivalent updates. Do not skip revocation deletes, change polling cadence, or change presence, time, identity or authentication policy. The current daily/yearly INSERT OR IGNORE already prevents duplicate presence rows; it is not evidence of unnecessary row writes. Lifetime/day/year credit consistency remains a separate, higher-risk transactional review.

A generic offline SQLite fixture [metadata-write-efficiency.test.mjs](../sandbox/asc-account/metadata-write-efficiency.test.mjs) passed **5/5**, zero failures and skips on Node.js 22.16.0. It compares unconditional upsert with a null-safe value-change predicate using synthetic metadata only. In a 100-repeat fixture, the unconditional upsert triggered 100 updates; the conditional candidate triggered zero additional updates. New and changed values, null transitions, explicit deletion, reinsertion and subject isolation remain covered. The committed file matched the local tested blob. The consolidated workflow now includes the fixture.

This demonstrates logical SQLite update suppression, not measured Cloudflare billable-row savings, not a production patch, and not an end-to-end consent concurrency test. Before any rollout, verify actual D1 schema, trigger/index effects, concurrent consent and stale requests, and scoped row-write metrics in isolated QA. Do not apply a live patch without separate authorization. No Production or STAGING Worker, database, billing or feature flag was modified. Keep trusted activity and migration disabled.


## Local D1 metadata and consent verification

The [workerd fixture](../sandbox/asc-account/workerd.test.mjs) runs locally with a disposable Miniflare D1 binding and synthetic actors. It uses the two observed leaderboard metadata table shapes and captures D1 statement `meta.rows_written` and `meta.changes`. Ten identical updates consumed 10 reported rows with the original upsert and 0 with the candidate for each table. New or changed values still wrote rows. These are local D1 statement metrics. A fresh isolated hosted D1 remains necessary to confirm Cloudflare usage and metering. [D1 result metadata](https://developers.cloudflare.com/d1/worker-api/return-object/)

The no-op predicate alone cannot prevent a stale write from restoring revoked metadata. The rehearsal requires a server-side consent revision and permitted state in the write statement, and batches the opt-out state change with both metadata deletes. Concurrent writes and revocation left the revoked actor's metadata absent and another actor's metadata intact. Re-opt-in with a newer revision admitted only current writes. `fixture_consent` stands for the proposed state needed for this test. No such schema or write path has been applied to Production.

The live legacy lifetime, daily and yearly credit statements are issued separately. A partial failure can therefore leave a gap, consistent with the existing audit. In local D1, failure of the yearly update rolled back lifetime and daily updates in the same batch, and success advanced all three from 100 to 130. A future credit path needs one reviewed interval and an idempotent claim checked with all three counters in the transaction. Batching addresses atomicity and round trips. Duplicate suppression needs its own correctness test and previous gaps require provenance before any reconciliation. [D1 batch semantics](https://developers.cloudflare.com/d1/worker-api/d1-database/#batch)

Hosted verification should use a fresh isolated target with the two observed schemas and a synthetic consent row. Record statement metrics and final row visibility for initial writes, repeats, changes, concurrent opt-out, stale revisions and a forced rollup failure. Leave the active Sandbox and confidential recovery clone in place. [Capacity decision](asc-public-release-tracker.md#d1-inventory-and-retention-review-30-november-2026)
