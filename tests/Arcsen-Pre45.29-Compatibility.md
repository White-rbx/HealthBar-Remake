# Pre.45.29 Full Regression and Compatibility

Build `UIs 7.3.52-pre.45.29`. This is the feature-frozen QA build for owner validation. See the [issue tracker](Arcsen-Stabilization-Issues.md), [Pre.45.28 findings and prompt measurements](Arcsen-Pre45.28-QA.md), and [schema and examples](Arcsen-Pre45.27-Schema.md).

## Executed evidence

| Suite | Baseline | Pre.45.28 | Pre.45.29 |
| --- | ---: | ---: | ---: |
| Legacy Native, Math and Generative | 156 | 156 | 156 |
| Workspace Pre.34–39 | 57 | 57 | 57 |
| Workspace, Welcome, Editor and Composer | 131 | 132 | 132 |
| Generative actions and obstacle simulation | 36 | 36 | 36 |
| Viewport, response rendering, routing, transport, recovery and scroll | 434 | 453 | 464 |
| Settings | 50 | 50 | 50 |
| **Total** | **864** | **884** | **895** |

**Automated QA PASS.** The table counts named checks and expands explicitly grouped totals. Whole-file `luau-compile Arcsen.lua` and `git diff --check` also passed independently.

**Roblox mock PASS for exercised flows.** Executed production-parser, validation and GUI excerpts cover the eight combinations below. The new bounded session fixture mounted and removed 30 mixed responses and checked owned roots, input subscriptions and retained source across theme changes. Existing suites cover history and workspace preferences, variants, retry and request cancellation, local state and permissions, lazy cameras and scene lifecycle. They are not a substitute for a 30–60-minute Roblox device session.

**Mobile UAT PENDING. PC UAT PENDING. Live provider PENDING.** No Roblox runtime or owner-authorized provider was available in the test environment. No device PASS is recorded. The earlier observed display failures do not establish the exact provider output or Unicode code points.

## Compatibility matrix

Each row was tested by reconstructing the same stored response after normalizing preferences twice. The source included prose, a heading, inline math, a fenced HTML example and a validated Native preview descriptor. The Native renderer availability setting is **Intelligent UI (New AI Response)**. It is independent of chat UI execution permission.

| New AI Response | Markdown | Math | Automated result |
| --- | --- | --- | --- |
| Off | Off | Off | PASS · legacy source view and readable fallback |
| On | Off | Off | PASS · Native enabled, Markdown/math source preserved |
| Off | On | Off | PASS · headings and fences, Native fallback and math source |
| On | On | Off | PASS · Markdown and Native with literal math |
| Off | Off | On | PASS · Math with Markdown source and Native fallback |
| On | Off | On | PASS · Native and Math with Markdown source |
| Off | On | On | PASS · Markdown and Math with Native fallback |
| On | On | On | PASS · sequence, copy source, combined projection |

Other exercised switches include language/theme mode, read-only permissions, Default migration, bounded Recovery off/1–5, rendering quality, scene ownership and cancellation. Apparent equivalents such as Generate UI permission, scene rendering, and New AI Response retain separate gates. The wider device matrix includes Settings UI, split-screen, caret, theme and scrolled history across reopen, Retry and branch creation.

## Eight Mobile UAT reproductions

Run from the QA branch on Android. Start with Generation Debug Mode and Ghosting Debug Mode off, then enable the relevant capture mode if a symptom recurs. Record Arcsen version, device, scale, settings, model and outcome. Capture only sanitized excerpts and confirmed diagnostics.

| # | Request or fixture | What to check on device |
| --- | --- | --- |
| 1 | Demonstrate aleph-null, blackboard bold sets, vectors, accents, nested fractions, a 3×3 matrix, piecewise, an underbrace, a contour integral and a multiline aligned equation. | Surrounding headings, all glyphs and baselines, exact LaTeX source on Copy. If a square appears, copy the affected source and record the Unicode code point if available. |
| 2 | Create a Markdown formatting demonstration. Do not use Generative UI. Include H1–H6, emphasis, strikethrough, nested lists, blockquotes, dividers, code and Thai. | No descriptor or recovery requirement, literal code stays in the appropriate rendering region. |
| 3 | Generate six separate untagged fences with HTML, CSS, JavaScript, Luau, Rust and C++ examples. | Preview mount for each block, appropriate detection and plain fallback on ambiguity. |
| 4 | Generate one HTML file with internal CSS and JavaScript, titled `index.html`. | Header, embedded grammars, horizontal scroll and exact copy. |
| 5 | Create previews titled Development Report, AI Prompt and Directory Structure. Include Thai and Unicode. | Titles, independent expansion, multiple pages and real clipboard/selection. |
| 6 | Create an interactive quadratic lesson with Markdown headings, LaTeX, Native graph of `y=ax²+bx+c`, three sliders, Python preview and conclusion. | Order, emphasis around math, slider updates and reset, title metadata absent from source when correctly declared. |
| 7 | Make a stationary Native 3D wireframe mountain with orbit camera, zoom and Reset View. | Open button, lazy mount, rotation and zoom, Reset View, clean close and no object motion. |
| 8 | Use a controlled unsupported LaTeX command followed by a valid quadratic expression. Inspect synthetic malformed JSON locally. | Original source, valid neighboring math, actionable diagnostic, redacted error positions and original failure retained after invalid Recovery. |

### Android stability

1. Use the Loader's existing setting to change scale `1 → 0.5 → 0.75 → 1 → 1.5 → 1` where supported. Compare chat viewport, sidebar and composer. Repeat while the chat follows the bottom, and while reading an older message.
2. Use long Thai/English/emoji input, long-press selection, an attachment, and the floating keyboard. Test split-screen only when the device supports it. Check full text, selection, copy, viewport alignment and that nothing is submitted automatically.
3. Repeat the scene/preview open-close, Retry, branch, and History switch sequences at least three times. Inspect Ghosting diagnostics if the canvas moves unexpectedly. Run the existing bounded Performance Monitor during a normal session. Record instance cleanup, focus and approximate time, and stop the benchmark if it becomes disruptive.

### PC stability

1. Repeat narrow and wide resize, scroll-anchor and scale tests. Try mouse wheel, horizontal preview scroll, exact copy and changing all six syntax themes.
2. Use the native camera with mouse/touch mode switch, keyboard movement and Escape. Verify text fields keep typing ownership.
3. Check an old RichText-only conversation, all three diagnostic modes, Saved Responses, Retry, branch, export and Settings default restoration. Use the same synthetic content for parity.
4. Use owner-authorized provider configuration for the representative device scenarios only. Record model, scenario, validation result, recovery count and usage without credentials.

## RC eligibility and Beta graduation

**Release blocker.** RC.1 requires owner approval, satisfactory real-device scale/Ghosting and composer tests, confirmed clipboard fidelity, and real generation evidence. Those conditions are pending. Passing the automated suite permits QA staging and device acceptance work.

The registered **Beta Features** section currently contains two session tools and their actions. The product controls for response rendering already live in **Intelligent and Native UI**. The acceptance proposal retains their current default and storage behavior.

| Existing control | Default and dependency | Proposed permanent home after approval | Evidence |
| --- | --- | --- | --- |
| Generation Debug Mode, Capture Next Failed Descriptor Structure, Copy Generation Diagnostics | Mode off and session-only. Capture and diagnostic export use the local redacted trace. | Intelligent and Native UI → Reliability | Mock redaction and recovery PASS. Mobile diagnostic UI, PC clipboard and live preview pending. |
| Ghosting Debug Mode, Ghosting Diagnostics | Mode off and session-only. Reads the bounded scroll trace. | Keep in Beta until the Ghosting gate clears. Review for Chat Settings or Reliability afterward. | Mock owner lifecycle PASS. Historical device symptom unresolved. |
| New AI Response, Native Markdown/Math, preview and visual controls | New AI Response off. Markdown and Math on. Native components, scene permission, and format availability keep their independent constraints. | Retain Intelligent and Native UI and existing settings keys. | All eight rendering combinations pass automated QA. Device and provider acceptance pending. |

No eligibility finding changes defaults or releases a capability. The owner approval gate remains in place.
