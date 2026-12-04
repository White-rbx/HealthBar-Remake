# Arcsen Pre.45.21–Pre.45.27 QA

Baseline `de33d5772bf5b6dfec9639468edb13a9f292d1ce` / UIs 7.3.52-pre.45.20. The verified baseline was **817** checks. Build under test is **UIs 7.3.52-pre.45.27** on the QA branch.

## Milestones

| Milestone | Implementation and evidence | UAT status |
| --- | --- | --- |
| Pre.45.21 | Advanced Native Math in the existing parser and box painter. Production parser/measurement fixtures cover expanded symbols, mathematical alphabets, nested accents, multiline equations, matrices, and literal fallback. | Device glyph availability and layout pending |
| Pre.45.22 | Markdown display projection with bounded blocks, emphasis, nested lists, protected content and opt-out. Literal LaTeX fallback and Thai/Unicode source covered. | Device typography, wrapping and history display pending |
| Pre.45.23 | Shared response projection into the existing `meg()` renderer. Literal marker protection preserves byte offsets and production bubble parsing. Existing completed-response animation handles reveal. | Device animation and scroll stability pending |
| Pre.45.24 | Prompt and route distinguish a camera orbit from object motions, including Thai. Scene validator supplies motion field paths. Eight HTTP status classes are sanitized and separate from JSON recovery. | Live provider and real scene behavior pending |
| Pre.45.25 | Existing generation traces supply safe JSON syntax, expandable details, Retry and copy. UTF-8 byte/column distinction and redaction tested. Bounded authorized recovery still validates results. | Device interaction and scroll behavior pending |
| Pre.45.26 | One content preview for Native descriptors and Markdown fences. Both advertised descriptors exercised through extraction, validation and mocked mounting. Page navigation and exact clipboard payload tested. | Mobile selection fallback and PC clipboard/input pending |
| Pre.45.27 | Shared offline syntax registry replaces the assistant's Lua-only highlighting path. Coverage includes 27 language/content groups, six themes, Settings search and persistence path. Fifteen fixture profiles pass auto detection, including YAML, shell and PowerShell. | Device theme contrast and mixed-language rendering pending |

## Regression totals

| Suite | Baseline | Passing at Pre.45.27 |
| --- | ---: | ---: |
| Legacy Native, Math and Generative | 156 | 156 |
| Workspace Pre.34–Pre.39 | 57 | 57 |
| Workspace, Welcome, Editor and Composer | 131 | 131 |
| Generative actions and obstacle simulation | 36 | 36 |
| Viewport, rendering, routing, transport, recovery and scroll | 391 | 434 |
| Settings mocks | 46 | 50 |
| **Total** | **817** | **864** |

The runner counts named checks, expanding grouped PASS entries by the stated number of checks. This yields **47 additional checks**. Compilation passed with `luau-compile Arcsen.lua`. `git diff --check` passed. Regression suites execute production excerpts through the Luau CLI and a Roblox UI mock. Provider responses were synthetic. Live provider generation, Mobile UAT and PC UAT are pending.

Primary regression commands are `python tests/run-arcsen-pre44.py /path/to/luau`, `python tests/run-arcsen-pre43.py /path/to/luau`, `python tests/run-arcsen-workspace-pre40-42.py /path/to/luau` and `python tests/run-arcsen-pre4520.py /path/to/luau`. The two unchanged historical runners for the 156- and 57-check suites were rerun against this source from the pre.45.20 QA workspace. New assertions are in `tests/arcsen-pre4521-math.luau` through `tests/arcsen-pre4527-syntax.luau`, plus `arcsen-pre4527-prompt.luau` and the Settings mock.

## Prompt and descriptor sizes

UTF-8 byte counts refer to evaluated source string values. Mock prompt harness totals include its existing initial Core newline and fixed synthetic runtime identity. Approximate tokens use `ceil(bytes / 4)` for an English/code-heavy estimate. Real tokenizer and provider bills depend on content and model.

| Section or assembled request | Baseline bytes | Pre.45.27 bytes |
| --- | ---: | ---: |
| Core Prompt | 11,863 | 12,721 |
| Short Native guide | 1,893 | 2,175 |
| Full Native guide, before dynamic selection | 10,911 | 10,911 |
| Generative guide | 18,765 | 18,765 |
| Hybrid guide | 2,243 | 2,243 |
| Scene guide, Native controls off | 7,325 | 7,535 |
| Scene guide, Native controls on | 15,383 | 15,593 |
| Comparable Native fixture (assembled) | 20,042 | 21,206 |
| Comparable Standard fixture (assembled) | 12,953 | 13,835 |
| Titled preview request with compact guide | — | 16,312 |
| Orbit scene request (assembled) | — | 29,519 |

The Core grows by 858 bytes (about 215 estimated tokens). It adds Markdown and fenced previews, exact language and math guidance, camera versus motion, and validation feedback. Titled previews use a short route guide and two examples. The two example descriptors are 111 and 130 JSON bytes (146 and 165 bytes including marker delimiters). Live request sections such as memory, attachments and contextual history are not included in these representative sizes.

## Performance and safety

- The existing renderer records roots for Performance Monitor. Markdown bounds segment count against the effective GUI budget. Preview page size reacts to constrained rendering quality and only one page has GUI objects. Lexing starts on expansion and is cached per mount. Resizing uses text measurement on width or source changes. Preview interactions need no continuous frame processing.
- Math uses the existing caches and paint limits. Fenced previews preserve source through Copy and examples with literal markup. The same Native schema and marker extractor govern fresh replies and History reconstruction. Native 3D still opens lazily. Fenced JSON now always takes the literal preview path. An explicitly permitted UI request can still accept one entire bare JSON object through the existing validator.
- Markdown and preview content run without script execution. Literal action, download, image, message-break and icon markers cannot leave code spans or fences through the normal accepted-response path. The existing executable permissions and strict descriptor checks remain in force.
- JSON inspector excerpts preserve punctuation and redact all values, including keys and unquoted text. Diagnostic traces use bounded buffers and structured Retry data is session-only. A provider HTTP 503 describes the failed request and does not establish provider-wide outage.
- The existing app provider returns a completed response. `Each Text` and `Each Line` animate that accepted result. There is no new transport streaming. Live device performance numbers and an on-device Ghosting verdict remain pending.

## Mobile UAT

- [ ] Open Arcsen directly and open an existing history conversation. Render mixed Thai prose, headings, an indexed aleph, a matrix, and a titled HTML preview. Cycle Instant, Each Text and Each Line.
- [ ] Use a narrow window. Scroll an older reply while a preview opens and closes. Capture Ghosting Debug Mode if CanvasPosition jumps. Test wrap, page navigation and multiline copy with emoji, tabs and CRLF.
- [ ] Try direct clipboard and device text-selection fallback on the preview. Compare the pasted raw body byte-for-byte where the device supports it.
- [ ] Display `\mathbb{R}`, `\mathscr{F}`, `\mathfrak{R}`, nested accents, and the complex integral. Check font glyphs, fraction baselines and math-off source.
- [ ] Trigger synthetic malformed JSON with Thai before the failure. Compare the redacted technical detail with known byte and code-point positions. Manually Retry and verify existing variants/history.
- [ ] Verify the Welcome flow and preference persistence. Search Settings for Error Detail Level, Native Markdown Rendering, Syntax Theme and Language Detection. Restore Preview Defaults and check History and unrelated preferences.
- [ ] Open a stationary 3D orbit model. Check touch rotation, zoom, scene close/reopen and owner-local movement controls on a separate free-camera scene.

## PC UAT

- [ ] Repeat the mixed rendering flow in a wide and narrow window. Confirm long horizontal lines scroll independently when wrapping is off, and page navigation keeps the chat readable.
- [ ] Check all six syntax themes. Switch a detected HTML snippet to Plain Text, then to HTML. Confirm embedded CSS and JS and exact Ctrl+C/device clipboard text.
- [ ] Compare Simple, Standard and Developer errors, and verify Copy Diagnostics contains no fixture credentials. Run Disabled recovery, one authorized attempt, cancellation and manual Retry against synthetic responses.
- [ ] Test mouse orbit, wheel zoom, free-camera focus/Escape and Mobile/PC mode switching. Verify typing in chat and camera ownership remain separate.
- [ ] After switching chats, variants and settings, run the existing Performance Monitor and controlled Benchmark. Check scene/button lifecycle and capture Ghosting diagnostics if the scroll position jumps.

## Remaining scope

- **Partially implemented** — Markdown and all 27 syntax groups are intentionally bounded subsets. Full CommonMark, complete language parsing and deeply nested embedded syntax were outside the implemented subsets. Font support for special mathematical alphabets requires device verification.
- **Blocked for inspection** — A standalone `Editor.lua` was absent from the verified QA tree and returned 404 on the inspected branches. The existing Arcsen syntax vocabulary and chat formatting entry point were reused. Changes to an external Editor integration require that source.
- **Pending** — Mobile/PC UAT, live-provider generation, real Frame timing, real clipboard fallback, and on-device Ghosting verification. Earlier captured symptoms remain useful for UAT.

## Review commits

| Milestone | GitHub commit |
| --- | --- |
| Pre.45.21 | [2ed0b83](https://github.com/White-rbx/HealthBar-Remake/commit/2ed0b83b392d7bff5ee3103639b9db262bc6d754) |
| Pre.45.22 | [94fea61](https://github.com/White-rbx/HealthBar-Remake/commit/94fea6196d355bcdd9000441eabc1509ad39babf) |
| Pre.45.23 | [8ee5922](https://github.com/White-rbx/HealthBar-Remake/commit/8ee592262be4aa8fe4a86e248406146f4b31df86) |
| Pre.45.24 | [868e3a0](https://github.com/White-rbx/HealthBar-Remake/commit/868e3a0da86ef82ebb91fc52b754c33b163cb035) |
| Pre.45.25 | [d5e0306](https://github.com/White-rbx/HealthBar-Remake/commit/d5e030610ddae14a42cf241a84eb92f626b80b4c) |
| Pre.45.26 | [977c53d](https://github.com/White-rbx/HealthBar-Remake/commit/977c53d70e0e771dbdcc325ffdd361894cec8c1c) |
| Pre.45.27 | [61dd35b](https://github.com/White-rbx/HealthBar-Remake/commit/61dd35b0548890d520bb2b4d8c13bfbb0a340ec2) |
