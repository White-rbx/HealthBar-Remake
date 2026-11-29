# Legacy Account Migration notice in WarningUI

The authorized STAGING Loader can show a generic **Account Upgrade** announcement in the original WarningUI. It uses a separate **Legacy Account Migration** category and a locally registered primary callback. It is scheduled after the SetUp and Rejoiner Load gates and the fresh Loader policy check. Policy warnings keep their queue priority. The informational entry expires if it waits five minutes in the queue. It is queued at most once per client session, including Loader re-execution in the same session. **Remind Me Later** only closes the notice. After starting a new client session the announcement can appear again if that QA host is opted in.

The notice uses no recipient lookup, participant data, credential, or authority to transfer records. It makes no network request. Its primary button calls a permitted, host-supplied browser opener with the fixed protected MyAccount destination. If that capability is absent or fails, the UI points the user to their usual ArcScriptCenter website without showing an external URL in Roblox. The MyAccount candidate places its migration section inside the session-verified view and shows generic guidance when the migration flag is off. The currently deployed Edge v17 opens the existing protected MyAccount and does not yet contain that section. No Worker deployment is part of this change.

## Eligibility and ownership

| Context | Result |
| --- | --- |
| Generic STAGING announcement | Identical message for opted-in QA Loader sessions. Does not disclose whether the viewer participated, is excluded, or has already migrated. Those states cannot safely control a generic message without private targeting. |
| Future private recipient channel | Require an approved server-verified mapping to the historical participant, dated Leaderboard evidence before the approved cutoff, and a fresh server check for exclusions and a successful migration receipt. Include zero time and all ranks. Suppress delivery for excluded or completed accounts. |
| Old leaderboard, masked ID or analytics actor key | Can contribute to source reconciliation. The original analytics ingested client-asserted identifiers. Opt-out removed most masks. None of these values authorizes a transfer. |
| Legacy presence session or a device ID | Presence and device continuity do not constitute proof of Roblox ownership. Do not use them to issue invitations. |
| Feedback receipt or existing browser pairing | A receipt protects the associated case when validated. A Loader pairing authorizes an ArcID session. Neither independently binds a Roblox owner to legacy Leaderboard records. |
| Existing verified identity or a future independent ownership channel | A previously issued identity binding could qualify only after its provenance and scope are approved. No such Leaderboard ownership channel is established for this rollout. OAuth remains disabled. |

If a future approved channel proves ownership, any invitation belongs on the protected website with normal account sign-in and fresh Passkey verification. Store only a digest, bind it to the eligible owner and ArcID, require a short server-side expiry, and consume it atomically with the migration check. An already-imported receipt, replay, mismatch, or expiration must fail. Do not send an invitation in the popup. No invitation issuer or eligibility API is added here.

The dry run identified 935 provisional candidates. It did not recover the full dated history or a final eligible count. The cutoff, exclusion set and attribution policy are still unapproved. Keep the original records and current privacy preferences. The display remains one Usage Time total, and provenance stays internal. Only an authorized, completed migration can earn the Legacy Account achievement, once. [Read-only reconciliation](asc-legacy-real-data-reconciliation.md)

## Mobile UAT in an authorized QA host

1. Use the reviewed `sandbox/ASCAccountLoaderPreview.lua` with the existing supported host and set `legacyMigrationNotice = true` in its host options. This preserves the HTTPS and account requirements. An existing legacy QA host can pass the same opt-in as the second argument of `LoaderMainPreview.lua` in its usual preview mode. A supported host may supply `openWebsite(url)` only where the handoff is permitted. Host options contain no historical recipient data.
2. Start a fresh mobile QA client, complete the existing setup and Rejoiner **Get Load** or **Always Load**. Confirm the unchanged WarningUI renders **Account Upgrade** with the requested copy and both buttons. Confirm an existing policy warning finishes first. Verify the notice stays off if the host option is unset, startup is blocked, or the account is locked.
3. Tap **Remind Me Later**. Confirm the UI closes and the notice does not repeat when the Loader reopens in the same session. Check that an existing Ban or Restricted Mode state remains in effect.
4. In a fresh opted-in session, tap **Upgrade My Account**. A supported permitted opener should take you to protected MyAccount. With no opener, check the local instruction to use the usual browser. Confirm a site sign-in is still required when signed out. The migration information section can be exercised with the candidate in isolated browser QA. Live transfer controls should remain disabled.
5. Run the UI with synthetic fixture accounts only. Real migration, historical recipient targeting and invitation acceptance remain pending rather than counting this as delivery or ownership evidence.

The automated Luau fixtures exercise the existing WarningUI, its queue, callback registration, expiry, dismissals and authorization-gate isolation. The account and pairing suites exercise existing spoof rejection, expired confirmation, one-time claims, exclusions and migrated-account status in isolation. These tests do not verify that the notice has appeared on a real device or been privately delivered to an eligible participant.

## Standalone mobile tester

Use [LegacyMigrationNoticeTester.lua](../sandbox/LegacyMigrationNoticeTester.lua) from this branch. Run the single file as a LocalScript in an owner-authorized QA container such as StarterPlayer → StarterPlayerScripts, or in an authorized client QA host with the same supported PlayerGui and TweenService APIs. The single-script LocalScript path is an optional test harness for the universal project. Open it as Roblox UserId `8728964745`. The local ID only controls visibility of synthetic fixtures. No Loader, SetUp, Rejoiner or backend setup is needed.

1. Confirm **TESTER PREVIEW** appears. Tap **Show Account Upgrade** and check the original WarningUI panel, copy and buttons. Scroll the message if the phone layout clips the text.
2. Tap **Remind Me Later**. Tap **Show Account Upgrade** again and confirm the popup stays closed. Re-running the tester in the same client also leaves its one preview panel in place.
3. Tap **Reset Preview Session**, then **Simulate an existing policy warning**. While it is showing, tap **Show Account Upgrade** above the warning, preferably in portrait. The policy preview stays on top until you dismiss it. The Account Upgrade notice then appears once.
4. Tap **Upgrade My Account**. Check that the local simulated migration interface appears and no browser or account screen opens.
5. Reset before each scenario. Select **Simulate a non-participant**, **Simulate an excluded test account**, or **Simulate an already migrated account**, then tap **Show Account Upgrade**. Each must stay closed and show its synthetic status. Select **Simulate an eligible legacy participant** and confirm the notice can appear without a minimum time or rank.
6. Record device and outcome separately from automated QA. The standalone fixture does not contact any service, assert real eligibility, send a notice or verify ownership.

The standalone file vendors the local WarningUI renderer and queue to avoid loading another module at runtime. Tests compare shared styling, queue logic and notice copy to the Loader source and exercise the controls in a mocked Luau client. The standalone mount uses PlayerGui, screen safe insets, touch-compatible button events, and a scrollable message area. The Loader's WarningUI rendering remains unchanged.
