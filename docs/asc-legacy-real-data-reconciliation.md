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

The legacy actor key is a keyed digest computed from a client-supplied Roblox UserId. A masked ID or nickname cannot be used to recover ownership, and official OAuth proves control of the Roblox account today without proving who submitted the older telemetry. For approved lookups, validate Roblox's signed subject first after fresh Passkey and consent. Match one verified subject at a time in a restricted environment that already has the legacy key, or using an owner-authorized controlled lookup with that key. Keep the secret and actor digest inside that boundary. No reverse lookup, target enumeration, hashing service for arbitrary IDs, or public verification badge. A matching digest identifies the legacy row to review. It does not by itself establish the historical source's credibility.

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

A future reviewed manifest should contain the cutoff, source revision/checksum, review approvals, the private per-subject link reference, dated participation evidence, exclusion decision, lifetime observation window, any credited date/interval coverage, overlap decision, and import revision. Keep the per-subject manifest in a restricted environment. The existing candidate's private input uses the Roblox OIDC subject. Resolve it inside the authorized lookup boundary once ownership is proven. Do not populate private input from the aggregate manifest. The only shared evidence should be counts, totals, discrepancy categories, and approval references.

## Owner approvals and activation order

1. Approve the effective **UTC cutoff** and designate the **test-account exclusion set** through an access-controlled channel. Fill the [approval template](asc-legacy-cutover-approval.template.json) with references. Keep personal identifiers and values out of GitHub and chat. The template intentionally has no cutoff or exclusion set.
2. Provide an authorized reviewed source for dated historical Leaderboard membership, including people who later opted out. A verified historical source must cover the cutoff and define the handling of historical opt-out and erased records. Reconcile completeness against all 972 usage subjects and report any unrecoverable cohort separately. Approve the lifetime-time discrepancy rule and the source time zone before preparing any per-account manifest.
3. Have an eligible ID-verified Roblox app operator register or approve the STAGING OAuth app in Creator Dashboard. Use only `openid` and the exact callback `https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/oauth/roblox/callback`. The candidate uses the authorization-code flow with PKCE and existing ArcScriptCenter Passkey step-up. Keep the OAuth secret in the approved secret store, using the binding names in the template. No approved app or provider flag is present on the current Edge version. See [Roblox OAuth documentation](https://create.roblox.com/docs/cloud/auth/oauth2-overview).
4. Approve the controlled ownership lookup and request a per-account dry run **in the restricted data boundary**, using only reviewed inputs and returning only aggregates. Explicitly approve any later deployment. Test callback through Access, fresh Passkey, positive and rejected claims, one-time Legacy Account, zero-time and out-of-Top-50 cases with disposable STAGING fixtures. Verify the account and visibility rules before authorizing a real migration.
5. Keep the legacy collection and records intact until a separately approved cutover. Gate the award on a successful migration receipt for an eligible verified owner. Keep Edge v17, Gateway v7, Access, Turnstile, and the five Gateway operations in place for this read-only reconciliation.

**Remaining blocker:** Full historical participation and one-to-one attribution have not been recovered. Public Release remains gated. No live rows were imported, changed or deleted.
