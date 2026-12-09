# Arcsen Pre.44.3 reliability QA

Development branch `arcsen-chat-settings-qa`. Baseline `b9655518bddd09509007ec0010c70853e1a2d8fd`. Settings show **Beta Features (Pre.44.3)**.

## Findings and changes

| Finding | Change |
|---|---|
| The baseline matched a few exact 3D phrases. The calculator and solar-system requests could reach the Native route, leaving the viewport schema out of the prompt. Prompt building also inferred 3D independently of routing. | The production router resolves explicit or natural spatial creation, excludes informational and coding requests, and handles follow-ups from the latest relevant local scene or saved request intent. The same request-scoped intent drives schema injection, validation and manual Retry. |
| Invented viewport markers had no handler, so a response such as the reported Castle output could show the control text and fabricated JSON. | The Core Prompt names the supported capabilities and wire protocol. It directs Native scene controls to `scene3d.native` and motion tracks to `scene3d.motions`. A literal-aware scanner rejects unsupported output markers and suppresses invalid payloads. Quoted examples, fenced code and discussions remain text. |
| The baseline's “Unsupported UI action: .” could result from an absent or empty discriminator, including a nested array in an action slot. The original provider response is unavailable. | The validator distinguishes missing, non-string and unsupported action types and names the handler and array path. Nested arrays, types and work budgets are checked. The original paper-glider obstacle fixture uses the production event interpreter and exercises the requested game mechanics. |
| In established chats an invalid Generation could be committed as an assistant reply. A failed committing run also failed to set the user Retry flag. | The output contract is checked before assistant messages, draft promotion or variant capture. A failure leaves the original user turn available for manual Retry and preserves any accepted variants. The original model and sampling options are saved without credentials. Current permissions apply, and credentials cannot be sent to a different provider through Retry. |
| Clearing and remounting the chat while AutomaticCanvasSize was active exposed transient sizes and could clamp CanvasPosition mid-update. The old row wrapper could also leave the previous root mounted when a pending row was replaced at the same index. | CurrentChat now uses measured UIListLayout size and defers canvas changes during reconstruction. Mount owners are checked before insertion and after yields; replaced or failed roots are removed. Variant Retry preparation avoids an unnecessary chat rebuild. These are verified code paths. The historical Roblox visual symptom remains unresolved pending on-device reproduction. |

Both previously accepted Pre.44.2 3D scenarios remain owner-reported passes. Pre.44.3 preserves explicit lazy open, one active viewport, local scene state, budgets and cleanup. Scene scripting remains disabled. The synthetic routing and runtime checks cannot establish what a live provider will generate or how the GPU will draw the viewport.

## Prompt budget

| Section | Pre.44.2 UTF-8 bytes | Pre.44.3 UTF-8 bytes |
|---|---:|---:|
| Core capability prompt | 10,521 | 11,788 |
| Regular Generative UI guide | 18,479 | 18,711 |
| Scene guide, with Native disabled | 4,248 | 4,248 |
| Scene guide, with Native enabled | 8,705 | 9,292 |

Core adds 1,267 bytes, roughly 317 tokens using the project's bytes/4 heuristic. Native-enabled scene documentation adds 587 bytes, roughly 147 tokens. Scene turns omit the incompatible general tool policy appendix, so the table does not represent total request size. No classification inference or automatic resend was added. All seven complete scene examples pass the production extractor and validator, including a 1–10 stud cube with six-face area, volume, palette selection and two-way camera FOV.

## Test results

| Executed suite | Passing assertions |
|---|---:|
| Legacy Native, Math, and Generative regressions | 156 |
| Workspace Pre.34–Pre.39 | 57 |
| Workspace Pre.40–Pre.42 | 29 |
| Generative action and original obstacle gameplay simulation | 36 |
| Viewport, prompt routing, output validation, Retry and scroll simulation | 112 |
| **Total** | **390** |

Luau compilation and `git diff --check` passed. The scene/scroll harness includes grouped lines for three route checks and seven legacy scroll checks, with both groups expanded in the total. The prior 325 total appears to include one extra count. The same available baseline suites were rerun, with additional assertions for this change. Production Luau was exercised with mocked Roblox GUI signals, geometry and provider input. No live provider or real-device tests were run here.

The current viewport and Workspace suites can be run with `python tests/run-arcsen-pre44.py /path/to/luau`, `python tests/run-arcsen-pre43.py /path/to/luau`, and `python tests/run-arcsen-workspace-pre40-42.py /path/to/luau`.

## Owner Mobile UAT

1. Turn on **Beta Features (Pre.44.3) → Ghosting Debug Mode** before reproducing. Rapidly scroll a long reply, open and close a scene, switch chats and variants, then tap **Ghosting Diagnostics → Copy**. The last 100 local records use session aliases, and include viewport/canvas/layout sizes, scroll ownership, pending message mounts, stale rejections and duplicate-root counts. Turn the mode off after capture. Clipboard availability depends on the client.
2. Ask `นายลองสร้าง Castle ได้ไหม` in a fresh chat and after discussing 3D. Verify an **Open Castle 3D model** launcher and a working viewport.
3. Resend the exact **3D cube geometry calculator** prompt from the Pre.44.2 UAT. Test side length 2 for surface area 24 and volume 8, then change the camera FOV and press Reset View.
4. Resend the exact **interactive 3D solar system** prompt from the Pre.44.2 UAT. Verify motion tracks, playback toggle, camera interaction, and cleanup when closing/switching chats.
5. Ask for an original touch-controlled paper glider obstacle game using Generative UI. Check start, jump, collision, score, game over and restart. If generation fails, try Retry in both a draft and an established conversation. Prior history and accepted variants should stay accessible.
