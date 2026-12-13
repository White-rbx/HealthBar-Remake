# Private QA startup diagnostics — direct LocalScript
Continuation of a1a5f0e; Feature Freeze. This changes only startup diagnostics, tester gating and lifecycle wiring. Original source and integrated feature sections remain unchanged.

## Two independent gates
The server-side PrivateQAIdentity service checks the actual Roblox Player and the numeric UserId in a server-only allowlist. The public example config remains empty (deny everyone). A username, display name, diagnostic attribute or client assertion alone does not establish entitlement. The client reads the replicated server tester decision only as a local fixture/UI gate; any privileged server operation still checks the actual Player independently. Existing live-provider restrictions remain unchanged.

The native host check independently validates its approved ScreenGui, PlayerGui ancestry, supported named hierarchy, empty host slot and provider mode. No host attribute is set by the startup code. Identity PASS does not grant host authorization; host authorization does not grant tester access. Actual native host authorization requires an owner-controlled authorized Roblox experience.

## LocalScript status attributes
These attributes are diagnostics on the local Arcsen_QA LocalScript; **not credentials**.

| Attribute | Meaning |
|---|---|
| ArcsenQATesterStatus | QA_IDENTITY_VERIFIED, QA_TESTER_NOT_AUTHORIZED, QA_IDENTITY_USERID_INVALID, QA_IDENTITY_SERVER_UNAVAILABLE or other identity diagnostic |
| ArcsenQAHostStatus | QA_HOST_AUTHORIZED or precise host preflight rejection |
| ArcsenQAStartupState | Starting, Ready, Failed, Stopped |
| ArcsenQAStartupCode | QA_READY only after successful mount and lifecycle wiring; otherwise failure/revocation reason |

The optional QAStatus TextLabel receives the separate results and missing hierarchy detail; logs and local attributes are available if that label is absent. Missing UI controls are checked immediately with FindFirstChild, not indefinite waits. Pending identity replication has a maximum of ten 0.2-second waits. Explicit denial is immediate. Revocation destroys the active session, releases both the new and original startup connections and restores the borrowed host slot. No successful load message is emitted on failure.

## Owner-controlled private server configuration
In the private authorized experience, install the server-only PrivateQAIdentity ModuleScript and the PrivateQABootstrap.example.lua source as a server Script in ServerScriptService. The private PrivateQAConfig ModuleScript must return a map of authorized numeric UserIds to true. Use the separately delivered populated private config; never publish or place it in replicated storage. The public PrivateQAConfig.example.lua remains empty, and the single application file remains a LocalScript with no runtime module resolver or return. The server bootstrap checks missing configuration immediately and logs a fixed diagnostic (without disclosing the allowlist).

On Android, the authoring environment must actually support server Scripts, ServerScriptService, Players identity, replication and owner-approved native UI. If the tool only runs the client, the private identity service cannot be verified there; do not fake client approval. Ask an authorized collaborator to provision the private test experience if needed, then join with the approved Roblox account.

## Legacy loader message
The QA branch's legacy Loader.lua has a pre-existing unconditional success print after the Arcsen entry returns, and a generic success notification. Only the misleading messages are changed to neutral progress/readiness-unverified language; no loader mechanism is added or changed. The legacy loadstring branch is not modified or activated. In the supported native QA path, the direct LocalScript's diagnostic Ready signal is the initialization result. A script entry returning or a loader finishing is not proof that Arcsen initialized.

## Evidence boundary
The public report records the regression and synthetic server/native API-double tests only. The owner-specified identity and populated allowlist are kept private. Public account lookup confirms the numeric username mapping, not an authenticated session; actual Android login, server replication and native host UAT remain pending.
