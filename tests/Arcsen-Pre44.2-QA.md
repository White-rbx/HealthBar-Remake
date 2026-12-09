# Arcsen 7.3.52-pre.44.2 development QA

Baseline `4a7795464fdf9d17d14878f703f812be9dc8931e` on `arcsen-chat-settings-qa`.

## Findings

The baseline wrote CurrentChat.CanvasPosition directly when paging and jumping to search results, and on six consecutive Heartbeats for automatic scrolling. The scroll option also contained a fallback direct write. These paths could overlap while AutomaticCanvasSize and UIListLayout were updating. Pre.43.2 already guarded render ownership and duplicate mounts. Pre.43.3 centralizes the current chat's position changes, waits for stable layout measurements, allows manual override, preserves X, and rejects stale view epochs. The historical mobile artifact still needs a Roblox reproduction to identify its complete cause.

The original Generative UI payloads are unavailable. Tests recreate the general failure classes with synthetic inputs. Direct property bindings require a string `state` in the binding object. `If` leaves require exactly one selector and a named comparison. Logical groups contain a dense condition array or a single `not` child. Inappropriate expression objects and unsupported keys receive actionable errors. The original 25×25 response-variant controls remain in place.

## Scene authoring

- Emit the regular state marker followed by one `[[ARCSEN_UI:…]]` marker containing `{title,scene3d}`. The viewport, world, and camera are client-owned. Scene objects have local IDs and are declared in parent-before-child order. Titles and Instance names are authored in JSON.
- Geometry includes Part, WedgePart and CornerWedgePart, with Model and Folder for grouping. The scene registry also accepts MeshPart shells, SpecialMesh, Attachment, Bone, Motor6D, Decal, Texture and AnimationController. MeshPart asset geometry and imported rig or model assets are unavailable. AnimationController does not load animation assets.
- Use six-number CFrame poses (position, then XYZ Euler angles in degrees), three-number vectors or RGB colors, and allowlisted Enum item strings. Shape, lighting, materials, pivot, scale, transparency, alignment, viewport size fraction, and camera framing are bounded. Roblox asset IDs are supported only for selected mesh and image properties. Arbitrary URLs and outside-scene references are rejected.
- The panel bridge reuses the existing Native interactive panel validator and renderer. New AI Response enables the Native panel inside a scene. Bindings support state-to-object, object-to-state, or both, with a single writer per physical property. Supported controls include Size, axis sizes and coordinates, palette colors, name choices, transparency, camera FOV, auto-rotation and animation playback. Native derived state is read-only. A choice state can select local parts by ID. Above, below and overlay layouts are supported.
- Camera controls support optional orbit, zoom, pan, reset and AutoFit. Declarative spin/orbit tracks share a visibility-gated clock. Only one scene is active. Static scenes have zero animation Heartbeats.
- UI Limit supports 48 nodes by default and 120 in Unlimited. Other bounds include 8 levels, 8 asset references, 4 motion tracks, 10 bridge bindings, and 60,000 bytes for scene JSON. Construction yields every 16 objects or property assignments. Live Instances and connections are released on close, view replacement, permission revocation, or interrupted mounting. Native panel values are maintained in memory for the owning message.
- Chat UI Generator is the permission authority. Scene code is rejected regardless of the existing Create Lua Script permission. Scene assets, clipping, touch hit-testing, placement, joint behavior and graphics remain subject to Roblox client support.

## Verification

| Suite | Passed |
|---|---:|
| Pre.31.1–Pre.33 Native, Generative and math regressions | 156 |
| Pre.34–Pre.39 Workspace regressions | 57 |
| Pre.40–Pre.42 Workspace simulated checks | 29 |
| Generative conditions, obstacle game and cleanup | 31 |
| Scene, prompt routing and scroll checks | 52 |
| Total | 325 |

Full-file Luau compilation and Git whitespace checks passed. The deterministic harness exercises extracted production Luau and simulates Roblox APIs. It verifies launcher-only mounting, the supported examples through the production wire extractor and descriptor validator, view isolation, touch orbit, part and camera updates, animation pause and cleanup, manual scroll handoff and interrupted setup. Provider responses, asset rendering, touch hit-testing and mobile visuals were not executed in a Roblox client.

The baseline Generative guide uses 17,907 bytes. Scene-specific requests substitute a 4,248-byte guide with Native controls disabled or an 8,705-byte guide when enabled. Regular responses retain existing routing and receive one short Core Prompt rule. These are UTF-8 byte counts, not provider token counts.

## Mobile UAT

1. Scroll through a long reply that streams or expands. Keep an older message visible while new content arrives. Switch chats during automatic scroll, then Retry and switch variants. Check that the 25×25 controls align and old content does not reappear.
2. Ask for a 3D cube with rotation locked. Verify the Open button appears first, the scene opens and closes as expected, and reopening makes no provider request.
3. Ask for an interactive 3D house with rotation, pinch-to-zoom, pan and Reset View. Verify each gesture, then close midway through a drag and confirm the chat scrolls normally.
4. Enable New AI Response and request a 3D cube geometry calculator. Check the slider, derived area and volume, and an overlaid panel at narrow width. Add a two-way FOV control and verify camera reset updates its displayed value.
5. Request an illustrative solar system with pause and play. Scroll the scene off-screen, open a second model, switch tabs, close Arcsen, and revoke Chat UI Generator while a model is open.
6. Request an original touch-controlled glider obstacle game. Test start, jump, scoring, collision and restart. Confirm an invalid descriptor gives an actionable diagnostic without a retry or cross-chat UI.
