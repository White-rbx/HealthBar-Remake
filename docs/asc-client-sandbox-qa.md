# ArcScriptCenter account release readiness in STAGING

The protected website and Gateway passed automated regression and live boundary checks. Authenticated HTTPS acceptance and the physical Roblox account flow are tracked separately in the checklist below.

## Accepted by the owner

On 29 November 2026, the owner reported **23/23 PASS** across [ExperienceSettingsLogin 1.0 Mobile UI](asc-eslogin-tester-id-preview.md#owner-mobile-uat) and [Edge v17 Trusted Devices](asc-eslogin-trusted-devices-staging.md#owner-uat). Carry those results forward for the unchanged implementations. Earlier [Edge v13 website preview checks](asc-v13-uat-arcsen-account-card.md) and [Stage 6 Android Passkey checks](asc-eslogin-stage6-android-passkey-20261126.md) apply to their recorded builds and test scopes.

## Automated QA

| Suite | Result and scope |
| --- | --- |
| Luau and Loader | **53/53**. ESLogin 1.0 initialization, pairing button and server expiry countdown, duplicate handling, cancellation, missing transport, Loader and Rejoiner guards, Restricted Mode, session loss, and Arcsen account panel and chat regressions. The Roblox services are mocked. |
| Account and Gateway | **47/47**. Isolated workerd, D1, Passkeys and browser flows with disposable accounts. These cover session revocation, sign-out-all, recovery code rotation, account recovery, Trusted Devices, deletion scheduling/cancellation and the permanent purge, profile review, sharing, and reporting. |
| Browser profiles | Mobile and desktop Chromium exercised the actual website with virtual Passkeys. Cloudflare Access, physical Android and PC behavior, and Google Password Manager sync require separate owner acceptance. |

The local runtime suites used the same Edge and Gateway bundles as the [v17 CI artifact](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46247032396/artifacts/15304541833). See [consolidated v17 CI](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46247032396) and [offline v17 CI](https://github.com/White-rbx/HealthBar-Remake/actions/runs/46247032342).

## Live STAGING verification

| Resource | Verified result |
| --- | --- |
| ESLogin Edge | v17 at 100%, version `16e50e50-965c-4e77-a75e-0d4a4e49adae`. |
| Pairing Gateway | v7 at 100%, version `682e232e-dcd4-402b-ba6e-9605aa7be73c`. Only `pair/start`, `pair/poll`, `session`, `heartbeat`, and `logout`. |
| HTTP boundaries | 18/18 existing anonymous boundary checks. The two Trusted Devices routes challenge anonymous Edge requests through Access and return 404 on the Gateway. |
| Pairing without approval | The [Node.js helper](../sandbox/asc-account/gateway-owner-uat.mjs) verifies that a pairing has a live server expiry and stays pending without issuing a session. The `--expect-expiry` check leaves the code unapproved and expects HTTP 410 after the server deadline. |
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

## Final owner UAT checklist

Use disposable STAGING accounts for destructive actions. Record each result under its own environment. Keep the 23 accepted cases complete unless the relevant feature changes.

1. **Live HTTPS independent of Roblox.** Run `node sandbox/asc-account/gateway-owner-uat.mjs`. Open the protected MyAccount page in the Access-approved browser, sign in with a Passkey, and explicitly approve only the code printed by your own terminal before its expiry. The helper verifies the scoped session and owner progress, signs it out, and checks the revoked session is rejected. The owner has already accepted the fresh-Passkey requirement for remembered browsers.
2. **Mobile Roblox account flow.** When the supported host is available, check a fresh pairing code, countdown, X cancellation, expiration and a fresh retry. Verify Loader opens only after approval and verification, Rejoiner stays in the existing flow, and Restricted Mode still applies. Verify Arcsen shows Avatar, Nickname, Banner, Account Status, Usage Time, Daily Streak and Achievements. Check MyAccount, AI Chat, HereChat, chat tabs and settings. From MyAccount revoke the Loader session, sign out of all devices, or schedule deletion on a disposable account. Confirm Loader locks, private Arcsen data clears, and cancellation of deletion requires fresh pairing.
3. **PC Roblox account flow.** On a supported host, run the account flow using mouse input. Check window resize and reopening, Rejoiner, status changes, session loss and Arcsen. If the host is unavailable, the standalone tester still supports PC readability and mouse checks.
4. **Live Android and desktop account lifecycle.** Confirm Google Password Manager where available, phone-assisted desktop sign-in and a separate backup Passkey. Verify recovery code regeneration, recovery with a disposable account, individual session revocation and sign-out-all. Schedule and cancel deletion on a disposable account, then confirm previous sessions and trust stay revoked. Automated isolated D1 and workerd tests cover permanent deletion without shortening a live account deadline.
5. **Live Profile Review and Account Leaderboard.** An Access-approved QA moderator and a second account are required. Submit a revision, review it with fresh Passkey verification, explicitly share it and check View Profile. Verify Show Achievements and Join Leaderboard independently, then report or withdraw the share and verify removal. Private and unapproved revisions stay inaccessible. Native shared profiles and reporting remain on the protected website until supported privacy checks and text filtering are available.

Historical account linking, account-based timed sanctions, and Public Release are separate from this STAGING account acceptance.
