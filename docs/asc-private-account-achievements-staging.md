# Private Achievements and Compact Profile Card in ESLogin STAGING

MyAccount shows all 14 original achievements. The Feedback badges come from native account cases and moderator decisions. A submission and the fifth approval award their respective badges within the same D1 transactions as the events. Refresh reconciles previously recorded native Feedback. Legacy cases require a separately verified link.

The visibility form saves an owner-only draft. The Compact Profile Card preview uses the saved nickname and the selected appearance and badges. Existing drafts never authorize publication. A private or restricted profile has no card projection. The legacy masked Arcsen Leaderboard continues to use its existing feed. A shared account list in Arcsen requires a reviewed consent design and authorized transport.

## Optional QA activity

The branch's existing Gateway quota uses UTC days. No older achievement-specific day boundary was found. This candidate uses midnight UTC (07:00 in Thailand). A missed UTC day resets the current streak and earned badges are retained. A verified observation marks the UTC day when the Gateway received it.

With explicit account opt-in, D1 accepts a sequence only from a currently valid Loader session and an authorized QA experience server. Same-session server observations 5–35 seconds apart can contribute an interval. The account-level timestamp prevents concurrent sessions from double-counting the same time. Long gaps, unpaired requests, restricted or expired sessions, replayed sequences, and intervals across a consent change do not add time. These are server observations of a paired experience, and cannot measure continuous gameplay or attention. The site stores account totals and the last observed day. The latest sequence and server timestamp are retained per session until expiry and pruned in bounded batches on subsequent verified activity. Users can pause tracking and retain earned badges and accumulated time.

The website activity flag `ASC_ACCOUNT_ACHIEVEMENT_ACTIVITY` and Gateway activity flag `ASC_PAIR_ACHIEVEMENT_ACTIVITY` each default off. Keep both off until an owner-controlled Roblox STAGING experience runs the updated server bridge and tests the domain-scoped `ASC_QA_ACTIVITY_PROOF` secret against the matching Gateway `PAIR_ACTIVITY_PROOF` binding. The proof confers no account access. Use an independent 256-bit value from the approved secret stores and never put it in Luau, browser storage or GitHub. The Gateway still exposes only the original five operations, and MyAccount remains behind Cloudflare Access.

Roblox's supported experience client has no arbitrary local file API. `SaveLogin.json` is unavailable in this integration. Returning users use the browser Passkey flow and pair again. Loader authentication stays in memory.

## Remaining original checks

- Test real Google Password Manager sync, phone-assisted desktop sign-in, a second authenticator, and recovery in the protected QA environment. Chromium virtual authenticator tests verify the ceremonies and not device synchronization.
- The protected moderator UI requires the current allowlist and a fresh Passkey. Live acceptance needs a designated QA moderator. Legacy case linking still requires a verified ownership source and a trusted historical case. Account status and legacy timed bans use separate records and enforcement until the account sanction policy is integrated.
- Verify real Roblox pairing, profile updates, logout and restricted UI in the authorized QA experience on Android and desktop. The Cloudflare Gateway and website have independent rollback versions. Worker rollback does not roll back additive D1 schema.
