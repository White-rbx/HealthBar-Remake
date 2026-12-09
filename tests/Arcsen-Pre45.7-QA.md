# Arcsen Pre.45 through Pre.45.7 QA

Development branch `arcsen-chat-settings-qa`, based on `0d9224c87e3bf7d683cee0cee2af06a40a1875db`. The build identifies itself as **UIs 7.3.52-pre.45.7**.

| Milestone | Result |
|---|---|
| Pre.45 | Extended the existing Native panel renderer with responsive composition, container visibility, overlay, sizing, styles and wrapping |
| Pre.45.1 | Added local vector-style primitives, fixed-cost polygon and ellipse fills, labels, asset-backed images, gradients, groups and responsive fitting |
| Pre.45.2 | Added geometry/style bindings, shape activation, panel-local animations, visibility suspension and paired cleanup |
| Pre.45.3 | Kept executable Native layout and scene behavior disabled. Existing reviewed Generative Hybrid behavior has its original ownership and permission path |
| Pre.45.4 | Reused the Native panel in scene bridges and added a responsive beside/stacked control dock |
| Pre.45.5 | Added scene-local camera modes, Mobile joysticks, focused PC movement, custom keys, bounded camera movement and input-mode switching |
| Pre.45.6 | Added world-anchored labels and interactive projections, plus fixed HUD placement. Genuine in-viewport surface rendering remains unavailable |
| Pre.45.7 | Implemented local, time-aware Welcome, ephemeral composition, first-reply History promotion and a preserved legacy-draft archive |

The [schema reference](Arcsen-Pre45.7-Schema.md) covers the supported wire fields and limits. The [example descriptors](Arcsen-Pre45.7-Examples.md) match the guides sent to the model.

## Core Prompt and routing

The compact Core Prompt describes available capabilities, the supported marker formats, how to choose a capability, and the expected descriptor checks. Existing identity, privacy, tool authority and per-action permission rules remain in place. Native art and animations select targeted references from the same request. Scene follow-ups use the latest saved scene and intent, then validate movement, placement, labels, or bindings when those were requested. Existing unknown-marker and literal handling remains active. Required Native layout turns validate the returned content before committing a reply, and display-only turns cannot launch other tool actions. Manual Retry keeps the original user turn.

The shared definitions live in `NativeSchema.layoutRegistry`, the Native illustration shape/property registry and the viewport class/property lists in `Scene3D`. Guide generation reads layout and primitive names and constraints from these definitions. The separate notes for animation, keybinds and projection are backed by production validation and tests. Markers and compatible legacy data shapes are unchanged.

### Prompt size

UTF-8 bytes from the production prompt builder with a fixed mock identity and empty memory/editor context. Tokens are estimated at four bytes per token. Real request size also includes conversation context and can include additional policy or runtime data. **Usage → Prompt Sections** records the actual assembled system bytes when a provider request is made.

| Section or test request | Pre.44.3 bytes | Pre.45.7 bytes | Final estimated tokens |
|---|---:|---:|---:|
| Core | 11,787 | 10,493 | 2,624 |
| Regular Generative UI guide | 18,710 | 18,710 | 4,678 |
| Base Native guide | 1,893 | 1,893 | 474 |
| Full legacy Native reference before dynamic additions | 8,617 | 8,618 | 2,155 |
| Scene guide with Native disabled | 4,248 | 6,020 | 1,505 |
| Scene guide with Native enabled | 9,292 | 13,776 | 3,444 |
| System prompt for a plain arithmetic question | 14,582 | 13,288 | 3,322 |
| System prompt for a responsive dashboard | 31,518 | 26,712 | 6,678 |
| System prompt for a sunset illustration | 14,581 | 18,664 | 4,666 |
| System prompt for an animated shape editor | 14,591 | 22,397 | 5,600 |
| System prompt for a free-camera room | 22,253 | 25,472 | 6,368 |
| System prompt for a projected monitor panel and world labels | 22,254 | 32,842 | 8,211 |

The seven new Native example JSON objects are 319–915 bytes. The eleven scene example JSON objects are 146–1,198 bytes. The legacy prompt's small byte differences relative to the Pre.44.3 report reflect measuring Lua string values after the long-string initial newline is removed.

## Performance and lifecycle

- Layout sizing observes GUI changes and repositions the existing controls. Native geometry is allocated once. Illustration work is capped with 220 geometry units per illustration and 440 across a response.
- Panels share one bounded animation scheduler each. Pause, off-screen placement, chat switches, variant switches and destruction suspend or cancel owned work. Scene projection responds to position, camera, size and scroll events. The one-active-scene limit and mount cancellation remain in effect.
- The viewport, camera, world and scene input handlers exist only after Open. Idle camera movement disconnects its heartbeat, and scrolling out of view suspends scene motion. Closing or revoking access releases camera input and cancels projected layout work.
- The Welcome screen is outside the measured chat canvas. Ghosting Debug Mode remains available. Mocked tests verify render ownership and canvas measurement. Historical Ghosting on Roblox devices remains pending reproduction and verification.

## Sandbox and platform findings

The existing Hybrid interpreter requires a live Generative root and reviewed aliases. Its permission snapshot, operation/event limits and cleanup are scoped to that tree. Reusing its authorization alone would not establish a Native layout/scene component authority or enforce those lifetimes. The general Lua runner also has broader permission modes. Native panels and scenes therefore reject executable fields before mount and use declarative actions for supported behaviors.

Creator Hub documents that ViewportFrame does not render nested GuiObjects and that only Workspace's current camera has viewport dimensions updated automatically. Projection uses the viewport's actual size and its own camera FOV. EditableImage allocation is device-budget-dependent, so the illustration renderer uses bounded GuiObjects. Its fills and its projected UI have known visual limits. [ViewportFrame](https://create.roblox.com/docs/reference/engine/classes/ViewportFrame) · [Camera](https://create.roblox.com/docs/reference/engine/classes/Camera) · [AssetService](https://create.roblox.com/docs/reference/engine/classes/AssetService)

Legacy drafts are moved out of the conversation map in memory. On the next successful History save, the original records are retained under `LegacyDrafts` in the same local chat file. The History list indicates archived drafts. Startup and New Chat leave the composer empty. Already submitted background generations can still enter History after an accepted first response. Failed first turns remain manually retryable in the active session.

## Verification

| Suite or verification layer | Result |
|---|---:|
| Legacy Native, Math and Generative regressions | 156 assertions |
| Workspace Pre.34–Pre.39 | 57 assertions |
| Workspace Pre.40–Pre.42 and Welcome | 36 assertions |
| Generative actions and original obstacle simulation | 36 assertions |
| Viewport, composition, art, animation, sandbox, camera, spatial, prompt and scroll | 206 assertions |
| **Total** | **491 assertions** |
| Static diff checks and whole-file Luau compiler | Passed |
| New Native and scene example render tests | 7 Native and 11 scene examples passed in the mocked runtime |
| Live provider generation | Pending |
| Real Mobile UAT | Pending |
| Real PC UAT | Pending |

Run the tracked suites with the Luau CLI.

```sh
python tests/run-arcsen-pre44.py /path/to/luau
python tests/run-arcsen-pre43.py /path/to/luau
python tests/run-arcsen-workspace-pre40-42.py /path/to/luau
luau-compile Arcsen.lua
```

The historical Pre.31–39 harnesses were also run against the final source from the previous QA workspace.

## Mobile UAT

1. Open Arcsen and check the device-time greeting, nickname and composer. Type and attach an unsent item, close and reopen, then verify the input is empty and History still opens.
2. Submit a new turn successfully and confirm it creates one titled History entry. Simulate a provider error and test manual Retry. Reopen a prior conversation containing variants, bookmarks or a branch.
3. Enable **Beta Features (Pre.45.7) → New AI Response**. Try the dashboard, sunset and shape editor prompts in Thai and English. Check narrow layouts, touch controls, recalculation, animation pause and scroll-away behavior.
4. Open a lazy model and try drag, pinch, both joysticks, vertical movement, boost and Reset View. Use Auto, Mobile and PC, including an external keyboard if available.
5. Open the projected monitor panel and label examples. Check readability, local occlusion, tap targets, camera interaction and close/reopen behavior. Switch chats and variants during scene use.
6. Reproduce the historical Ghosting steps with **Ghosting Debug Mode** enabled. Copy the diagnostics if the issue appears.

## PC UAT

1. Open a free-camera model. Select PC, use Focus Camera, and test WASD, mouse drag, wheel, vertical controls, boost, Reset View and custom keys.
2. Hold a camera movement key while releasing focus, switching mode, closing the scene, typing, or switching windows. Verify the viewport stops and normal Roblox controls recover.
3. Resize the chat across its responsive breakpoints. Test scene controls beside and below the viewport, projected and HUD buttons, and static/top-down/first-person camera feasibility.
4. Open History and exercise the Welcome, success, failure and Retry lifecycle with mouse and keyboard. Confirm the camera and movement never modify the live Roblox player.
