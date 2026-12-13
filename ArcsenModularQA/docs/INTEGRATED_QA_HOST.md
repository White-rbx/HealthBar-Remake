# Integrated QA category: authorized native ExperienceSettings host

## One-time prerequisite
An owner-controlled Roblox test experience must already supply a supported native original Arcsen root (GuiObject), its Settings scroller (descendant of that root), and a **separate, empty** QA GuiObject under the local PlayerGui. The Settings scroller must use a vertical UIListLayout and automatic canvas sizing (or host-managed content bounds). The QA host must be under a ScreenGui explicitly marked PrivateQAApproved=true (Boolean), ProviderMode=Fixture (String or absent). The original interface is not remounted/replaced.

The public legacy loadstring/Arcsen.lua was audited as visual/behavioral reference but is not a supported native host by itself. It contains paths dependent on executor-only APIs. No legacy production branch or runtime was changed. Installing the QA category into that exact legacy execution environment is not performed or supported. Integrate only in the owner's own native experience with explicit references; no public-game injection, remote source execution or privileged APIs.

## Private identity (one-time server setup)
Under ServerScriptService in your private QA experience, install the reviewed ModuleScript PrivateQAIdentity.lua and create a **private** ModuleScript PrivateQAConfig returning an allowlist table with the authorized numeric tester UserId as a key and true as its value. The public example is empty (deny all). Do not commit the populated file or copy it into client source, ReplicatedStorage, the Lua bundle, RBXMX or logs. Install the reviewed PrivateQABootstrap.example.lua as a **server Script** under the same parent. Do not publish it to production. The server uses the actual Player from Players, not client-supplied username or claimed ID. It sets the boolean ArcsenPrivateQAAuthorized attribute. Identity.start returns a server authorization object whose isAuthorized(player) checks the actual Player and server allowlist; replaceAllowlist({}) revokes active grants and propagates UI revocation. Stop/destroy the authority to clear grants. An unknown/absent attribute denies presentation.

The attribute is **only a client presentation gate**. Local clients are not a trusted security boundary; protected server operations must use the server-side authorization object independently. This integrated QA interface is fixture-only and exposes no protected backend operations, live provider, credentials, file, storage, media or network adapters. Existing independent live-provider relay approval checks remain unchanged and are not called by this interface.

## Install/update the single file
The generated root Arcsen_QA.lua is reviewed, static source. Place its contents in one ModuleScript named Arcsen_QA in your authorized experience, not in an executor. A host-owned LocalScript requires the ModuleScript by instance (not by URL). Keep the host's original root, settings and QA host references explicitly supplied by its own initialization code. Example below assumes those references already exist in the host.

```luau
local Bundle = require(script.Parent.Arcsen_QA)
local integration, code = Bundle.mountIntegratedQA(originalRoot, {
    authorized = true,
    settingsParent = originalSettings,
    qaParent = ownedEmptyQAFrame,
    qaTopBar = optionalDedicatedQATopBarButton, -- omit if not provided
    sourceCommit = script:GetAttribute("ReviewedSourceCommit"),
    uiScale = 1,
    palette = {
        background = Color3.fromRGB(0,0,0),
        panel = Color3.fromRGB(64,64,64),
        text = Color3.fromRGB(255,255,255)
    }
})
if not integration then warn("Arcsen QA: "..tostring(code));return end
script.Destroying:Connect(function() integration:endSession() end)
```

Set ReviewedSourceCommit (String) in the host to the **full verified commit SHA** of the installed file. The binary's own commit cannot be embedded in itself without changing its hash; the UI reports the host-provided source pin, or "Not supplied by host". The pin is not an authentication claim or remote verification.

The QA category is hidden if authorization is unknown/false. Authorized users expand QA, enable QA Mode (off by default), then Open Arcsen QA. The adapter uses mountExperienceSettings() with a newly isolated fixture session and keeps original root visibility/navigation/draft intact. Use QA's Close or its Settings > Return to Original Arcsen button. Close preserves isolated QA state. Disable hides QA and blocks its TopBar until re-enabled. Reset requires two deliberate actions and affects only the QA session. Cancel Reset leaves it intact. Revocation destroys QA data/GUI, disables mode and hides category. host logout/endSession is idempotent. Keep original TopBar separate from optional QA TopBar (never share its owner or ancestry).

Theme and UIScale: host-owned callbacks invoke integration:setTheme(palette) and integration:setScale(value). Palette has native Color3 entries only (background/panel/text/user/assistant); user-selected Dark/Light/Custom theme remains authoritative inside QA. Relative scale .5–1.25, do not double count ancestor scale. The category inherits the original host's UIScale. Host must disconnect its own subscriptions on logout/destroy. No UI auto-discovery.

For each reviewed update, replace **one** ModuleScript with commit-pinned source (end prior session first), update ReviewedSourceCommit, restart the private test session. No individual app modules or repeated RBXMX imports needed. Raw is a source distribution only. Optional RBXMX is preserved for independent recovery; it uses its existing explicit host-approval fixture launcher, not the integrated tester category. No credentials required.
