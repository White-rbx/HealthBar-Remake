# Arcsen Pre.45.9–Pre.45.11 composer QA

**Build** UIs 7.3.52-pre.45.11 on `arcsen-chat-settings-qa`. Baseline `b7cb46e9c7245aeca3b9b80c8944f26b51af4202`.

| Milestone | Implementation |
|---|---|
| Pre.45.9 | Dynamic Welcome with 38 local greeting/subtitle pairs, time-aware pools, settings migration, and eight animation options |
| Pre.45.10 | Composer Edit toolbar, explicit clipboard actions, a local RichText preview, and validated formatting ranges |
| Pre.45.11 | Attachment-aware composer sizing, internal input overflow, and viewport resize integration with the existing Scroll Controller |

## Welcome

Morning, Afternoon, Evening and Night each have seven entries. Ten general entries supplement the current time period. The next session excludes both the previous greeting phrase and previous subtitle. Opening Arcsen or starting New Chat selects a greeting. Typing, resizing and attachment changes keep the choice for that session.

Personalization saves Dynamic Greeting Messages, Dynamic Subtitle Messages, Welcome Animation and Animation Style. The three switches default to On with Smooth Reveal selected. Older saved text equal to the previous default subtitle becomes dynamic. A distinct older subtitle or an explicitly saved override retains priority. Restore Default uses the existing draft-and-Save settings flow. The Welcome screen uses the personalized user nickname and falls back to Roblox DisplayName. Nicknames and subtitles are escaped before RichText display.

Available styles are Instant, Fade In, Each Text, Each Line, Bouncy, Gradient Sweep, Smooth Reveal and Random. They use the existing two labels, TweenService, and grapheme reveal or a gradient where applicable. Session ownership releases callbacks, tweens and gradients on exit, destruction or settings changes. The Welcome frame stays outside the chat canvas. [TextLabel](https://create.roblox.com/docs/reference/engine/classes/TextLabel#MaxVisibleGraphemes)

## Edit toolbar

The pencil button retains the existing 40 px control size. **My input** includes Copy, Paste, style toggles and a local preview. The editable content stays in the original native TextBox. The formatter stores up to 128 sorted, nonoverlapping UTF-8 byte ranges and joins adjacent ranges with equal style. Standard styles combine. Selecting a heading replaces the current heading level for the affected paragraph or paragraphs. A caret without a selection sets the style for subsequently typed text. Roblox selection offsets are handled in bytes and expanded to whole graphemes where the runtime supports grapheme iteration. [TextBox](https://create.roblox.com/docs/reference/engine/classes/TextBox#CursorPosition)

Copy uses the selection or the full source. Paste replaces the selection or inserts at the caret. Explicit clipboard buttons use available host functions. The Paste action returns focus to the input and indicates native Paste when clipboard reading is unavailable. Oversized or invalid UTF-8 clipboard input is rejected with the current composer preserved. Platform-specific keyboard and touch selection behavior remains a Mobile and PC UAT item.

The preview and sent bubble render escaped text plus allowlisted RichText formatting. User Message RichText must be enabled to apply toolbar styles. Copying a sent message follows Copy with RichText. Submitted messages save their ranges with the corresponding source, and edit/cancel and branch paths carry that source and its formatting. A saved source changed by secret redaction omits the original ranges because their offsets can be stale. Native Math retains its established typesetting path when formulas are present. Unsent composer state remains session-local.

Provider requests keep the same message structure. When the toolbar added styles, the existing message content field carries inline Markdown emphasis, underline tags and Markdown heading prefixes. Formatting range tables stay local. The **Core Prompt stays at 10,573 UTF-8 bytes**, byte-for-byte identical to Pre.45.8. Opening, resizing, copying, pasting and formatting do not start provider requests.

## Layout and scroll ownership

The controller owns composer geometry, top attachment strip, ChatFrame, CurrentChat and ChatOptions. Attachments remain horizontally scrollable at the top. The bottom composer retains a 50 px minimum where space permits. The chat viewport lies between them. The controller uses measured Chat container height and subtracts a keyboard overlap only when the keyboard intersects that area. The TextBox is mounted once into an internal ScrollingFrame. TextService measures wrapped text at the width left by Edit, Send and More. Explicit line breaks and automatic wrapping grow the composer. Very small viewports get nonnegative, clamped geometry. [TextService](https://create.roblox.com/docs/reference/engine/classes/TextService#GetTextSize) · [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService#OnScreenKeyboardPosition)

```text
original chat height = max(0, measured available window height − 50 − 5)
attachment offset = 105 when visible, clamped to the baseline in small windows
available chat height = original chat height − attachment offset
expansion = clamp(required text height − 50, 0, floor(available chat height × 0.30))
remaining chat height = available chat height − expansion
```

The controller applies the attachment offset once. The remaining viewport retains at least 70% of its attachment-adjusted baseline. Auto Resize Input defaults to On and persists in Chat Settings. When Off, the composer uses its base height and the input remains scrollable. **Restore Default Input Size** reenables Auto Resize. Geometry updates are coalesced and applied directly to keep caret movement responsive. The editor menu repositions when the composer moves. Overflow follows the caret using wrapped prefix measurements, so the exact caret position in complex IME and wrapping cases is a device UAT item.

Composer geometry does not update the chat canvas or rebuild mounted messages. The existing Scroll Controller handles bottom-follow and reading position during viewport changes. Native position clamping remains possible when the visible area grows beyond the previous scroll extent. Ghosting Debug Mode is still available. Historical Ghosting has not been verified as resolved on a real device.

## Verification

| Suite | Passing assertions |
|---|---:|
| Legacy Native, Math and Generative QA | 156 |
| Workspace Pre.34–Pre.39 | 57 |
| Workspace, Welcome, Editor, and Composer | 86 |
| Generative actions and obstacle simulation | 36 |
| Viewport, Native, prompt, diagnostics, transport, and scroll | 286 |
| **Total** | **621** |

The 568 baseline assertions were rerun with 53 new checks. Whole-file Luau compilation, `git diff --check`, and a byte-for-byte Core Prompt comparison passed. The deterministic and mocked tests exercise the production formatting model, settings serialization, input UI, layout controller and scroll behavior. Roblox Mobile and PC UAT remain pending.

## Mobile UAT

1. Open Arcsen repeatedly. Verify greeting variation and a custom subtitle. Try every animation style, then confirm typing, resizing and attachments leave the selected greeting stable.
2. Select Thai, English and emoji in both directions. Apply and remove Bold, Italic, Underline and the three heading levels. Test the preview, Copy selected text, Paste multiline text, and formatting after Send, Edit and Cancel.
3. Type one line, several lines and long wrapped text. Paste a long prompt, scroll within the input, move the caret and add and remove all three attachments. Confirm attachments stay at the top, the Send/More/Edit controls stay accessible and the keyboard leaves the composer reachable.
4. Disable and reenable Auto Resize Input. Close and reopen Arcsen to verify each saved setting. Use Restore Default Input Size.
5. Read older messages while expanding and shrinking the composer and changing attachments. Repeat with Native UI, illustrations and an open 3D scene. Check bottom-follow separately. Use Ghosting Debug Mode for abnormal scroll behavior.

## PC UAT

1. Use mouse and Shift+arrow selection, including reverse selection across Thai, emoji and multiple lines. Check toolbar focus, selection restoration, clipboard and native Ctrl/Command+V fallback as applicable.
2. Resize the window across narrow and wide chat widths with zero and three attachments. Test input overflow, More and Edit placement, and scroll while the chat is at the bottom and while reading earlier messages.
3. Send a formatted message, reopen it from History, edit and cancel, retry a failed turn, and verify copy settings and formatting in a branch.
