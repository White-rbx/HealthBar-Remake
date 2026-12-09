# Arcsen UIs 7.3.52-pre.45.12 QA

Baseline [Pre.45.11 on the Arcsen QA branch](https://github.com/White-rbx/HealthBar-Remake/commit/14d16c4ccb46e075327bc000e606abdae92304a6).

## Findings and fixes

| Owner observation on Pre.45.11 | Confirmed in source or reproduced in the harness | Pre.45.12 behavior |
|---|---|---|
| My Input closed when interacting elsewhere | A full-chat transparent button intercepted outside touches. The More menu, message menu, and render and reset paths also closed the editor directly. | My Input is a bounded sibling of ChatFrame and ChatInput. The panel stays mounted during composer and chat changes. More and My Input share the available width when both are visible. Edit, Close and Arcsen shutdown release the panel. |
| Native selection changes went unnoticed | Cursor and anchor listeners explicitly stopped updating the cache when My Input opened. | The same TextBox reports cursor and anchor changes while the panel is open. A deferred read coalesces the two signals. Actions retain the last valid range through focus loss, use the existing formatting model and attempt to restore native focus and selection. |
| Input text looked off-center | The TextBox was always top-aligned. Centering depended on a measured text height, border inset and a separate position offset. | Empty and single-line input use native vertical centering across the base 50 px viewport. Wrapped and explicit multiline input use top alignment and 7 px top and bottom padding. The outer composer provides the border. |
| Long input could disappear | The ScrollingFrame canvas width was set to zero while the child used a scale-relative width. A scroll offset could survive a reduction in canvas extent while overflow remained active. The geometry and stale-offset cases are reproducible. | Text measurement, fixed TextBox width and internal canvas width use the same toolbar-adjusted geometry. Matching TextBounds can increase the required content height. The input scroll stays within the new extent, and a focused caret can request the minimum scroll needed to remain in view. |
| Floating Android keyboard reduced too much usable chat | The former formula applied the whole distance below the IME top whenever the keyboard intersected the chat horizontally, regardless of its footprint. | A screen-wide keyboard near the bottom reserves the overlapping bottom area. A floating keyboard only lifts the composer when it intersects the natural composer band. That lift is capped at 30% of chat height, and the layout adds no inset if the keyboard starts below the existing chat viewport. |

The long-text findings verify layout defects in source and the stale-scroll case in the mock. The Android/GPU rendering symptom itself has not been reproduced in this environment. Automatic wrapping and IME composition can report bounds on different frames. Prefix measurement approximates caret position. Actual glyph visibility, selection handles, restoration and the keyboard's reported rectangle need device verification. An unusually tall floating keyboard can still cover some controls when capped lift cannot clear it. Moving the floating keyboard remains a device workaround.

Welcome and its two labels, the Edit control, and My Input and its rendered children use ZIndex 1. Welcome is a sibling of the chat scroller inside ChatFrame. My Input mounts after ChatFrame and ChatInput, with no fullscreen editor overlay. The app's ScreenGui ordering policy is unchanged. Actual compositing and hit testing remain UAT items. [Roblox ZIndexBehavior](https://create.roblox.com/docs/reference/engine/enums/ZIndexBehavior)

## Editor and preview

- Controls appear as **Send · Edit · More**. Edit is 40 × 40 px with a 4 px inset border and an 18 × 18 px centered, noninteractive pencil icon.
- The scrollable panel contains left-aligned Copy and Paste, Formatting, Headings and ChatBox Preview. A separate right-hand symbol marks active, inactive, mixed or unavailable styles. Bold, Italic and Underline combine, and each affected paragraph keeps one heading level.
- The 78 px passive ChatBox Preview uses the existing sent-message presentation builder, user message color, border and escaped formatted text. It shows Aa for empty input and marks long Unicode-safe excerpts. Neither the preview nor toolbar activity creates History or calls a provider. Clipboard reads occur only on explicit Paste.
- Cursor and anchor offsets are bytes. Selected ranges expand to complete graphemes when the runtime exposes grapheme iteration. A valid collapsed selection while focused clears the previous selection. If an IME rejects focus or selection restoration, the formatting remains applied and the range can be selected again natively. Chat context resets replace temporary ranges and selection. [Roblox TextBox](https://create.roblox.com/docs/reference/engine/classes/TextBox#CursorPosition)

## Layout ownership

ComposerLayout retains sole ownership of ChatFrame, CurrentChat, attachment strip and composer geometry. The horizontal strip stays at the top. The additional height remains capped at 30% of the stable viewport after subtracting the base composer, gap and attachment offset. Auto Resize Off keeps the 50 px height where space permits and allows internal scrolling. [Roblox TextService](https://create.roblox.com/docs/reference/engine/classes/TextService#GetTextSize) and [keyboard rectangle](https://create.roblox.com/docs/reference/engine/classes/UserInputService#OnScreenKeyboardPosition)

The new clamp only writes to the input scroller. Conversation position and bottom-follow stay with the existing Chat Scroll Controller, and composer resizes do not remount messages, Native UI or 3D scenes. Ghosting Debug Mode remains available. Historical Ghosting is still unverified on a real device.

## Automated QA

| Suite | Passing checks |
|---|---:|
| Legacy Native, Math and Generative QA | 156 |
| Workspace Pre.34–Pre.39 | 57 |
| Workspace, Welcome, Editor and Composer | 124 |
| Generative actions and obstacle simulation | 36 |
| Viewport, Native, prompt, diagnostics, transport and scroll | 286 |
| **Total** | **659** |

All 621 baseline checks were rerun with 38 additional checks for the new behavior. Runtime coverage uses mocked Roblox properties, input, signals, layout metrics and rendering interfaces. Whole-file Luau compilation, static ownership review and git whitespace checks passed. Live provider generation, real Mobile UAT and real PC UAT were not run.

Core Prompt is **10,573 UTF-8 bytes** in both builds, with SHA-256 fb8c1d1edc6cb8fb4f9f48f24d4173b694ff8a6783f12ceef6e99880cb769462. The byte-for-byte comparison passed. There is no added prompt or token overhead.

## Mobile UAT

1. Open Arcsen and verify Welcome is centered over the chat and does not intercept input. Verify Send · Edit · More order, the smaller pencil icon and readability of My Input rows.
2. With My Input open, long-press to select Thai, combining marks, emoji and English across lines. Move both handles, collapse the selection, then test formatting, Copy, Paste and native Paste fallback. Verify selection indicators, native highlight after toolbar use, and the live preview. Test switching heading levels and mixed formatting.
3. Type and paste long text and confirm text stays visible at the expansion cap, while editing a shorter message and while the caret returns to the first line. Test attachment counts from zero to three and Auto Resize Off.
4. On Android, move a floating keyboard over the center, one side and the composer. Dock and hide it. Test with and without platform resizing, including the Vivo Y28 if available. Verify input, controls and page height while the panel stays mounted.
5. Open More, interact with History and message menus, and open a 3D model while reading older messages. Resize the composer and verify those mounts and the reading position. Separately check bottom-follow and capture any Ghosting repro with Ghosting Debug Mode.
6. Check explicit Close, Edit toggle, New Chat, History, edit/cancel, Send, and closing/reopening Arcsen. Verify Welcome and no persisted unsent draft.

## PC UAT

1. Use mouse selection and Shift+Arrow forward and backward with My Input open. Test keyboard and mouse activation, paste, caret tracking, and selection restoration after clicking a formatting row.
2. Resize narrow and wide with long input and three attachments. Verify More and My Input can both be used. Scroll inside input while reading an older conversation, then verify bottom-follow independently.
3. Verify preview styling against a sent bubble with a custom User Message Color. Edit and cancel, reopen History and exercise variants, bookmarks, branching, and manual Retry.
