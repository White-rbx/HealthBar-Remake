# Authorized ExperienceSettings host integration (Private QA)
This is an additive interface to the generated bundle; no changes to live-provider approval flow or legacy ExperienceSettings loader. The owner of a native Roblox experience supplies the instances in its own local PlayerGui. No executor API or automatic GUI discovery.

## Integration contract
For an authorized **ModuleScript** holding the generated Lua (or the existing bundle entry point as a ModuleScript), a LocalScript in your own test experience can call:

```luau
local Bundle = require(script.Parent.Arcsen_Private_QA)
-- Explicit local references provided by your own host; same PlayerGui.
local controller, code = Bundle.mountExperienceSettings(ownedEmptyHost, {
    authorized = true,
    topBar = ownedTopBarButton, -- optional GuiButton outside ownedEmptyHost
    palette = {
        background = Color3.fromRGB(0,0,0),
        panel = Color3.fromRGB(64,64,64),
        text = Color3.fromRGB(255,255,255)
    },
    uiScale = 1, -- relative multiplier (.5–1.25), do not count ancestor scale twice
    openOnMount = false
})
```

The host Frame must be empty, a GuiObject under local PlayerGui, and its ancestor ScreenGui must have Boolean PrivateQAApproved=true and ProviderMode absent or Fixture. The supplied optional TopBar button must be under the same local PlayerGui, neither the host itself nor an ancestor/descendant of it, unleased and without an existing ArcsenUnreadBadge. No other source or provider options accepted. If controller is nil, handle the fixed diagnostic without retrying with elevated access.

- `controller:open()`, `controller:close()`, `controller:isOpen()`: preserve fixture session/chat state while hidden.
- `controller:setTheme(palette)`: only validated native Color3 values in background/panel/text/user/assistant; nil returns to default. Updates existing Host theme; user-selected Dark/Light/Custom theme is not overridden.
- `controller:setScale(value)`: app-owned root UIScale, finite .5–1.25; unchanged value no-op; responsive bounds retained.
- `controller:capabilities()`: active, providerMode=Fixture, optional topBar, theme, uiScale, sessionLifecycle; network/storage/media/clipboard false. Inactive returns active=false.
- `controller:endSession()` / `controller:destroy()`: idempotent; use on host logout/end. Approval revocation, selecting Live, GUI detachment/destruction and app root destruction end session automatically. Host-owned TopBar released, original image restored if still owned by adapter, badge removed.
- The owner may connect its own theme/scale/session signals to these methods, and must disconnect its own signals when its host is destroyed. No new global hooks, network or provider credentials.

The ExperienceSettings-specific adapter is **fixture-only**. Existing explicitly approved Live path remains unchanged, no live calls performed. This is not a route to bypass provider eligibility.

The existing single-file LocalScript/RBXMX launcher still works unchanged and needs no ModuleScript setup. It remains the primary Android QA artifact.
