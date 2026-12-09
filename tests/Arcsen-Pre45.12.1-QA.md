# Pre.45.12.1 — Composer and HTTP transport

The owner observed long input disappear on Android in Pre.45.12. The existing composer treated TextService's estimate as the height of the editable field. Native TextBox wrapping can omit lines that exceed the object's height, so the displayed bounds alone cannot establish that all text fits. The hotfix lets the original TextBox grow vertically for multiline input, reconciles the native and measured heights at a matching width, and grows the internal canvas. When the native fit check fails after layout settles, up to three lines of extra headroom are allowed. The existing 30% chat expansion limit still applies. The editable source, native selection, attachment placement and floating keyboard logic are preserved. [Roblox TextBox](https://create.roblox.com/docs/reference/engine/classes/TextBox)

**Adjust Input Text Size** in Chat Settings accepts integers from 12 to 32 and restores the original 22. It updates the input immediately, saves the value with chat preferences, and leaves message bubbles alone.

The old HTTP busy error reflected a two-slot transport cap. Its message did not reveal whether callers were still waiting. The owner incident cannot establish why the slots stayed occupied. Physical admission now derives from live slot records. A returned result, worker error, launch failure or preparation failure releases its reservation. Timeouts and cancellation detach the local waiter. The underlying HTTP call retains its slot until it returns. A same-chat manual retry is held while that prior detached call is outstanding. Busy diagnostics include aggregate slot counts and elapsed time without request content. Saturated calls do not charge attachment quota or HTTP attempts before admission.

The Core Prompt remains 10,573 UTF-8 bytes. Luau compilation and the 659 regression checks plus 21 hotfix checks passed using deterministic or mocked runs. The added checks exercise long mixed input, size persistence and reflow, native extents, deletion, caps, pending/late responses, saturated admission, cancellation, and recovery after completion.

## Real Mobile UAT

1. Enter short Thai and English text, then paste long Thai, emoji, Latin text and multiple paragraphs. Scroll within the input and back to the caret. Delete the text in several steps and check the placeholder.
2. Repeat with Auto Resize on and off and with the keyboard docked and floating. Change input size to 12 and 32 while editing, restore 22, then reopen Arcsen and check persistence. Verify native long-press selection and the My Input preview.
3. On an authorized test connection, cancel a slow request and Retry before and after it returns. Confirm that only the second Retry can send, the first shows an actionable message, and the late response does not appear.
4. Check reading position, bottom-follow and Ghosting Debug Mode with a mounted Native response. Repeat on PC with mouse selection and window resizing.

Device glyph rendering and the original busy incident remain unverified on this build.
