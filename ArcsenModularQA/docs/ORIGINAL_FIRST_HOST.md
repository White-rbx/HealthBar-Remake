# Original-first connected native initializer
No existing Arcsen UI is required to mount the primary application. It constructs the supported native original-first shell and binds Mega Update modules directly.

## Single file: native LocalScript
Use reviewed root Arcsen_QA.lua as the source of a LocalScript inside an explicitly approved private test ScreenGui under your own native experience's StarterGui/PlayerGui. ScreenGui: PrivateQAApproved=true (Boolean), ProviderMode=Fixture (String or absent). It owns an empty Frame Host, GuiButton OpenQA, optional TextLabel QAStatus. LocalScript initializes blank original Welcome by default, no sample chats/projects, Mascot/Pet disabled. SeedFixtures=true explicitly opts into the older synthetic fixture workflow. RBXMX optional.

## Connected host integration
Use one reviewed file as ModuleScript Arcsen_QA in supported native experience and call from host-owned LocalScript:

```luau
local Bundle = require(script.Parent.Arcsen_QA)
local controller, code = Bundle.initializeOriginal(ownedHost, {
    authorized = true,
    topBar = ownedOptionalTopBar,
    uiScale = 1,
    openOnMount = true
})
if not controller then warn("Arcsen: "..tostring(code)); return end
script.Destroying:Connect(function() controller:endSession() end)
```

Host supplies explicit owned instances; no discovery or injection. Use controller:open(), :close(), :setTheme(palette), :setScale(value), :capabilities(), :endSession(). Mount once; no duplicate root. Optionally pass qaParent (separate empty approved GuiObject), qaTopBar (separate button) and sourceCommit (full pinned SHA) to connect tester-gated QA category to original Settings during initialization. Server-only private tester authorization template remains required for visibility; actual tester enrollment and protected backend operations not performed. See INTEGRATED_QA_HOST.md for private server contract. No credentials in client.

Original-first path is Local Fixture only; existing separate approved provider pathways unchanged and disabled unless authorized; no silent fallback. Raw URLs are static source distribution, not runtime execution endpoints. For updates stop prior session, replace one reviewed source and restart. If Android cannot edit native LocalScripts/ModuleScripts, use authorized private experience configured through supported Studio host; official Roblox Android can play resulting private experience. No unsupported privilege or executor required.
