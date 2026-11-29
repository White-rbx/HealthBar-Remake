# ArcScriptCenter account release readiness in STAGING

The protected website and Gateway passed automated regression and live boundary checks. The owner completed authenticated HTTPS acceptance on Android. The physical Roblox account flow remains pending.

## Accepted by the owner

On 29 November 2026, the owner reported **23/23 PASS** across [ExperienceSettingsLogin 1.0 Mobile UI](asc-eslogin-tester-id-preview.md#owner-mobile-uat) and [Edge v17 Trusted Devices](asc-eslogin-trusted-devices-staging.md#owner-uat). Carry those results forward for the unchanged implementations. Earlier [Edge v13 website preview checks](asc-v13-uat-arcsen-account-card.md) and [Stage 6 Android Passkey checks](asc-eslogin-stage6-android-passkey-20261126.md) apply to their recorded builds and test scopes.

The owner also ran `node sandbox/asc-account/gateway-owner-uat.mjs` on Android in Termux with Node.js **v26.3.1**, using active STAGING Edge v17 and Gateway v7. The owner reported both terminal success lines:

> PASS: browser-approved pairing, authenticated HTTPS session and private owner progress.
>
> PASS: temporary Loader session revoked.

The helper prints the first line after checking the scoped session and authenticated heartbeat, including owner progress. It prints the second after logout and confirmation that the revoked session is rejected with HTTP 401. This completes live backend pairing acceptance independent of Roblox.

### Offline Account Fixture

Owner reported **8/8 PASS** on 29 November 2026 for the simulated fixture. The mock verified event displayed sample data, appearance updated, and Restricted Mode showed correctly. Expiry cleared private fields, revocation locked Loader and Rejoiner, pending deletion hid account data, and cancellation kept the old session locked. A fresh mock event displayed sample data again. This is isolated UI fixture evidence. The separate Android Termux results cover live HTTPS.

## Automated QA

| Suite | Result and scope |
| --- | --- |
| Luau and Loader | **53/53**. ESLogin 1.0 initialization, pairing button and server expiry countdown, duplicate handling, cancellation, missing transport, Loader and Rejoiner guards, Restricted Mode, session loss, and Arcsen account panel and chat regressions. The Roblox services are mocked. |
| Account and Gateway | **47/47**. Isolated workerd, D1, Passkeys and browser flows with disposable accounts. These cover session revocation, sign-out-all, recovery code rotation, account recovery, Trusted Devices, deletion scheduling/cancellation and the permanent purge, profile review, sharing, and reporting. |
| Browser profiles | Mobile and desktop Chromium exercised the actual website with virtual Passkeys. Cloudflare Access, physical Android and PC behavior, and Google Password Manager sync require separate owner acceptance. |
| Touch fixture | A separate Chromium test exercises the offline rehearsal, including appearance updates, Restricted Mode, deletion cancellation, data clearing and zero network requests. |

The local runtime suites used the same Edge and Gateway bundles as the [v17 CI artifact](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46247032396/artifacts/15304541833). See [consolidated v17 CI](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46247032396) and [offline v17 CI](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46247032342).

## Live STAGING verification

| Resource | Verified result |
| --- | --- |
| ESLogin Edge | v17 at 100%, version `16e50e50-965c-4e77-a75e-0d4a4e49adae`. |
| Pairing Gateway | v7 at 100%, version `682e232e-dcd4-402b-ba6e-9605aa7be73c`. Only `pair/start`, `pair/poll`, `session`, `heartbeat`, and `logout`. |
| HTTP boundaries | 18/18 existing anonymous boundary checks. The two Trusted Devices routes challenge anonymous Edge requests through Access and return 404 on the Gateway. |
| Pairing without approval | The [Node.js helper](../sandbox/asc-account/gateway-owner-uat.mjs) verifies that a pairing has a live server expiry and stays pending without issuing a session. The `--expect-expiry` check leaves the code unapproved and expects HTTP 410 after the server deadline. |
| Pairing with approval | Owner Android Termux PASS, including browser approval, session verification, heartbeat, scoped owner progress, logout and revoked-session rejection. |
| Isolated D1 | `quick_check=ok`, zero foreign-key violations, and six Trusted Devices triggers present. The acceptance checks required no new migration. |

Both activity recording flags are absent. Owner progress can be read from the existing authenticated Gateway heartbeat. Usage Time Collection stays disabled until the authorized experience can establish trustworthy activity provenance. The v16 Edge rollback and existing Access, Turnstile, and D1 safeguards remain in place. No Production resources were changed.

## Existing entrypoints

| Entry | Supported QA setup |
| --- | --- |
| `ESLogin.lua` | Standalone LocalScript for tester ID `8728964745` in an owner-authorized Roblox QA experience. Get Pairing Code gives UI-only feedback. This uses PlayerGui and requires no bridge or HTTP. |
| `ASCAccountLoaderPreview.lua` | The Client Sandbox runs the original UI using an authorized host that provides reviewed modules, a supported `requestHTTPS` adapter, and the capabilities expected by Loader, Rejoiner and Arcsen. It fails closed without the transport and needs no mandatory ServerScriptService. |
| `ASCAccountStudioQA.client.lua` | Optional [Studio adapter](asc-native-account-qa.md) for an owner-controlled experience with compatible Loader/Arcsen entry points. |
| `gateway-owner-uat.mjs` | Supported Node.js HTTPS test. Uses no Roblox runtime or Access credential transfer. |

The Sandbox host must supply a reviewed local module loader and an HTTPS transport with TLS validation and redirect rejection. Loader secrets stay in memory. An optional permitted website opener can hand off to the protected site. Standard Roblox LocalScript testing has been verified only for the UI-only preview. The remaining live Sandbox run requires an authorized runtime that supports this transport and the existing downstream UI APIs. The Studio adapter can be tested independently when an authorized experience and its compatible integrations are available.

## Offline mobile rehearsal

The [single-file browser fixture](../sandbox/asc-account/account-uat-fixture.html) has synthetic sample data and local controls. It requires no Roblox login, HTTP transport, bridge, or credentials. On Android, in Termux, serve the fixture from your existing repository checkout and open it in the phone's browser:

```sh
cd sandbox/asc-account
node -e 'require("node:http").createServer((_, res) => {
  res.setHeader("Content-Type", "text/html; charset=utf-8");
  res.end(require("node:fs").readFileSync("account-uat-fixture.html"));
}).listen(8787, "127.0.0.1")'
```

Open `http://127.0.0.1:8787/account-uat-fixture.html`. You can also download the file and open it locally in a browser that supports local HTML. Tap **Apply mock verified event**, **Apply mock appearance update**, and **Apply mock Restricted Mode**. Try expiry, revocation, pending deletion and cancellation. The sample appearance and progress should clear, and Loader and Rejoiner should show locked. Apply another mock verified event to check reopening. This documents the expected state transitions. The actual Roblox layout, in-game controls, agreement with the live session, and physical input acceptance are separate checks.

## Final owner UAT checklist

Use disposable STAGING accounts for destructive actions. Keep the completed mobile preview, Trusted Devices and Android HTTPS pairing results.

1. **Mobile Roblox account flow.** In the supported host, open ESLogin. Check a fresh pairing code, countdown, X cancellation, expiration and a fresh retry. Verify Loader opens only after approval and verification, Rejoiner stays in the existing flow, and Restricted Mode still applies.
2. **Mobile Arcsen.** Check Avatar, Nickname, Banner, Account Status, Usage Time, Daily Streak and Achievements. Change appearance in MyAccount and refresh the verified profile. Exercise AI Chat, HereChat, chat tabs and settings. Revoke the Loader session or sign out from MyAccount. Confirm Loader locks and private Arcsen data clears on the next verification. Check the same after pending deletion on a disposable account, then cancel deletion and confirm a fresh pairing is required.
3. **PC Roblox account flow.** On a supported host, run the outstanding account flow with mouse input and window resizing. The standalone tester can already be used for PC readability and mouse checks.
4. **Live Android and desktop account lifecycle.** Confirm Google Password Manager where available, phone-assisted desktop sign-in and a separate backup Passkey. Verify recovery code regeneration, recovery with a disposable account, individual session revocation and sign-out-all. Schedule and cancel deletion on a disposable account, then confirm previous sessions and trust stay revoked. Automated isolated D1 and workerd tests cover permanent deletion without shortening a live account deadline.
5. **Live Profile Review and Account Leaderboard.** An Access-approved QA moderator and a second account are required. The current STAGING moderator allowlist is unset. Submit a revision, review it with fresh Passkey verification, explicitly share it and check View Profile. Verify Show Achievements and Join Leaderboard independently, then report or withdraw the share and verify removal. Private and unapproved revisions stay inaccessible. Native shared profiles and reporting remain on the protected website until supported privacy checks and text filtering are available.

[Legacy migration](asc-legacy-migration-staging.md) is a Public Release blocker pending the approved identity provider, historical Leaderboard reconciliation and cutoff. Account-based timed sanctions still require separate reconciliation.
