# Pre.45.28 Major Stabilization

The feature freeze applies throughout the cycle. See the [consolidated issue tracker](Arcsen-Stabilization-Issues.md) for evidence, unknowns, and device release blockers.

- **Automated QA pass** — 884 checks, including all 864 baseline checks and 20 additional checks. Whole-file Luau compilation and `git diff --check` passed.
- **Executed suites** — Native/Math/Generative legacy (156), Workspace Pre.34–39 (57), Workspace/Welcome/Composer (132), Generative and obstacle simulation (36), Viewport/Native/routing/recovery/text/scroll (453), Settings (50).
- **Fixture provenance** — The updated prompts, descriptors and known failures were exercised in Luau with the existing Roblox mocks. Recovery used local fixtures, not additional provider requests. Real device input, glyph selection, clipping and layout acceleration were not measured.
- **Release blocker** — The UIScale defect is fixed at the demonstrated screen-to-layout conversion boundary. Its Android symptom and historical Ghosting diagnosis still require real device validation. Core Prompt and schema examples are attached to the reviewable QA history.

## Prompt audit

Counts are UTF-8 bytes. Representative request totals use the existing deterministic prompt harness with synthetic identity and no conversation history. Its Core value includes an extra initial newline; the exact evaluated Core count is listed separately.

| Section | Pre.45.27 | Pre.45.28 |
| --- | ---: | ---: |
| Core Prompt | 12,721 | 12,683 |
| Short Native guide | 2,175 | 2,175 |
| Full Native guide | 10,911 | 11,092 |
| Generative guide | 18,765 | 18,765 |
| Hybrid guide | 2,243 | 2,243 |
| Scene guide without Native bridge | 7,535 | 8,003 |
| Scene guide with Native bridge | 15,593 | 16,061 |
| Standard math request assembled | 15,850 | 15,812 |
| Native illustration request assembled | 21,242 | 21,204 |
| Titled preview request assembled | 16,312 | 16,274 |
| Orbit scene request assembled | 29,519 | 29,949 |

The Core is 38 bytes smaller. The Native guide clarifies closed graph fields and state references. The scene guide adds a validated stationary wireframe example. The separate Recovery path asks for the replacement marker only. Model token counts are not inferred from these measurements.
