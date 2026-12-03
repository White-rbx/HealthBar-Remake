# Arcsen Pre.45.12.1–Pre.45.19 QA and delivery notes

Base [Pre.45.12 120269d](https://github.com/White-rbx/HealthBar-Remake/commit/120269d6afd6b33bd7170066694db096d5edcb41). See the [implementation tracker](Arcsen-Pre45.19-Tracker.md) for milestone QA. The branch is arcsen-chat-settings-qa.

## Automatic JSON recovery

**Intelligent and Native UI → Check JSON Structure After Failed Response** defaults to Disabled. Local parsing and validation run in every mode. **Loop: 1** to **Loop: 5** authorizes that many extra provider calls for a failed visual response. These calls consume tokens. Correction uses the original route and provider, a bounded redacted copy of the current request, the selected guide and a bounded client diagnostic. Prior failed descriptor bodies, conversation history and attachments are excluded from the correction call.

Deterministic local repair retains the existing trailing-comma and unambiguous envelope handling. Corrections require a single complete declarative envelope and pass production validation again. Recovery stops at the limit, on a repeated error path and code without progress, on network or provider failure, on an ambiguous multi-component Native result, or on cancellation. Unknown protocols, executable behavior and safety or permission failures are excluded. A late HTTP return cannot commit a reply after cancellation. Successful correction preserves safe original prose where it can be separated from the failed block. The result follows the existing one-message acceptance and History workflow. Scientific, function and 3D plot recovery requires a readable original dataset and verifies that the replacement preserves its data, expressions and parameters. If these cannot be verified, manual Retry remains available.

## Prompt size

All sizes are UTF-8 bytes. Token equivalents use bytes divided by four as a rough comparison. Native guide selection and data examples are route-dependent.

| Section | Pre.45.12 | Pre.45.19 |
|---|---:|---:|
| Core Prompt | 10,573 | 11,863 |
| Core Prompt rough token estimate | 2,644 | 2,966 |
| Native compact guide | 1,893 | 1,893 |
| Native full reference | 8,618 | 10,911 |
| Generative UI guide | 18,710 | 18,765 |
| Scene guide without Native controls | 6,124 | 7,325 |
| Scene guide with Native controls | 14,182 | 15,383 |
| Mocked illustration turn system prompt | 18,745 | 20,042 |

The Core Prompt grows by 1,290 bytes. The additions teach colors, graph and function selection, scene-local graphs, educational scientific plots and permission-neutral recovery. Detailed fields are supplied in the route-specific Native and scene guides. Accepted configurations are documented in the [schema reference](Arcsen-Pre45.19-Schema.md). Complete examples in the guide and fixture files are checked using production code.

## Automated verification

| Suite | Passing checks |
|---|---:|
| Legacy Native, Math and Generative QA | 156 |
| Workspace Pre.34–Pre.39 | 57 |
| Workspace, Welcome, Editor and Composer | 131 |
| Generative actions and obstacle simulation | 36 |
| Viewport, Native rendering, routing, transport, recovery and scroll | 391 |
| **Total** | **771** |

Whole-file Luau compilation, whitespace checks, deterministic fixtures, production parser and validator checks, and mocked Roblox rendering/lifecycle assertions passed. The suite uses mock network calls and fake callback intervals. Live provider generation, Roblox device UAT and controlled performance measurement remain pending.

## Mobile UAT

1. Verify long text stays readable while typing, pasting mixed Thai and emoji, deleting lines, changing input size, attaching files and moving the floating keyboard. Verify native selection and the My Input preview.
2. Try RGB and HEX, Copy fallback, gradients and color table cells. Resize math graphs. Verify a rational or tangent gap, a reactive coefficient, the endothermic and exothermic examples, and a catalyst update.
3. Open a 3D surface. Check that it loads after tapping Open, responds to orbit and zoom, updates parameters locally, and closes cleanly. Reopen and verify Reset View.
4. Compare Auto, Low and Custom. Run the benchmark under consistent conditions, record each callback estimate and actual responsiveness, and stop it mid-workload. Verify preset import/export and persistence.
5. With authorized provider access and a suitable test budget, enable one repair attempt and use a controlled malformed-JSON fixture. Test success, duplicate diagnostic stopping, manual Stop Recovery, a late response, and default Disabled behavior. Check History for a single accepted response and repeat using a failed first message.
6. Check reading position and bottom-follow with long chat, mounted Native content and attachment changes. Capture any recurrent Ghosting with the existing diagnostics.

## PC UAT

1. Verify long multiline input, native backward selection, overlapping and clipped ranges, TextSize persistence and clipboard use.
2. Resize graphs and compare selected data points with the source. Test mouse rotation, zoom and parameter changes in a 3D plot.
3. Switch quality, import a valid preset, reject invalid ranges, test cancellation, and measure the same workload as Mobile. Exercise History, variants, branch and manual Retry around a recovery attempt.

The owner reported 9/10 checks on Pre.45.12, including one passing Ghosting check and a failure for long input text. Those device results apply to that build. Long input glyph visibility, native IME behavior and historical Ghosting remain open for verification on Pre.45.19.
