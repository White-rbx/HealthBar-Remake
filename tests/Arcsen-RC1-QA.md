# Arcsen UIs 7.3.52-rc.1 QA

This is a Release Candidate on `arcsen-chat-settings-qa`. The owner approved preparing RC.1 and removing the Beta Features category. The verified starting point was [Pre.45.29 `be39221`](https://github.com/White-rbx/HealthBar-Remake/commit/be392215fb3c6730adeb38451736613642572fa6), with 895 passing checks, following [Pre.45.28 `84c2043`](https://github.com/White-rbx/HealthBar-Remake/commit/84c204313dc36cd92794dc3cfc60874ddfaff7cb). The feature freeze remains active.

## Acceptance tracker

| Item | Status | Evidence and scope |
| --- | --- | --- |
| RC.1 version and Beta category retirement | **IMPLEMENTED** | The shared Arcsen version badge is visible in the same window as Welcome. **Change Logs / Update** shows the Release Candidate channel and changelog. |
| Five diagnostic controls | **IMPLEMENTED · AUTOMATED QA PASS** | All five are individually searchable under **Intelligent and Native UI → Reliability**. Existing icons, callbacks, default OFF and session-only debug state are exercised. |
| Settings migration and History | **AUTOMATED QA PASS** | Old usage records drop the retired category counter while retaining valid counters for other categories. New diagnostic toggle usage counts toward Native Rendering. Saved preferences, Restore Rendering Defaults, Restore Preview Defaults and History are tested through Settings and save/load fixtures. |
| Stabilization and permission boundaries | **AUTOMATED QA PASS** | Existing request ownership, recovery, Native validation and sandbox fixtures passed. The Loader/Rejoiner and its minimum scale are outside the implementation diff. |
| Pre.45.29 Mobile UAT and live generation | **OWNER-REPORTED MOBILE UAT PASS** | Owner reported all tested scenarios passed. Device and live generation were not independently rerun in this environment. See the record below. |
| RC.1 Android acceptance | **RC.1 DEVICE SMOKE TEST PENDING** | The category relocation, version display and representative device scenarios await the checklist below. |
| PC platform coverage | **PC UAT PENDING** | No supporting PC UAT evidence is available. |
| Release gate | **OWNER ACCEPTANCE PENDING** | Stop at the RC.1 gate. Production merge, deployment and stable publication are outside this authorization. |

## Owner acceptance record

On 4 December 2026, the owner reported that all tested Pre.45.29 scenarios passed and approved RC.1 preparation and removal of the Beta Features category. This acceptance covers the previously tested areas listed in the owner's RC.1 brief.

- **Rendering and content:** Advanced Native Math, Native Markdown, automatic language detection, embedded syntax highlighting, arbitrary content previews, unified response rendering, Native 3D mountain, and advanced error diagnostics.
- **Mobile layout and interaction:** UIScale layout, Ghosting Instance regression, long input visibility, floating keyboard and split-screen, and clipboard fidelity.
- **Compatibility and lifecycle:** History and Settings persistence, Beta compatibility, resource cleanup, and live-provider generation.

This is an aggregate owner report about Pre.45.29. No independent screenshots, per-case measurements, provider logs, or PC results are recorded here. Passing the reported Ghosting scenario establishes acceptance for that test scope. The diagnostic trace remains available for future incidents. The earlier investigation is in the [stabilization issue tracker](Arcsen-Stabilization-Issues.md).

## Independent regression

| Suite | Pre.45.29 | RC.1 |
| --- | ---: | ---: |
| Legacy Native, Math and Generative | 156 | 156 |
| Workspace Pre.34–39 | 57 | 57 |
| Workspace, Welcome, Editor and Composer | 132 | 132 |
| Generative actions and obstacle simulation | 36 | 36 |
| Viewport, response rendering, routing, transport, recovery and scroll | 464 | 466 |
| Settings and persistence | 50 | 68 |
| **Total** | **895** | **915** |

Whole-file `luau-compile Arcsen.lua` and `git diff --check` passed. Counts use the same grouped PASS convention as the baseline. The four repository runners and both historical runners from the QA workspace were rerun. The viewport suite exercised all eight Native UI/Markdown/Math combinations. The Settings suite exercised the production category and row builders, bounded/redacted trace exports, and production save/load entry points with simulated storage.

The version transition exposed a pre-release-only diagnostic guard. RC.1 retains the detailed and Simple Native error paths. The review also found that older saved scene requests discarded four stationary mountain and camera flags. RC.1 preserves those fields and reuses inferred intent for flags missing from older History, with current permissions and the existing validators still in charge.

**Measured Core Prompt:** 12,683 UTF-8 bytes before and 12,683 after. Core, Native, Generative, Hybrid and Scene instructions remain unchanged. Rendering settings, schema gates and defaults are unchanged, including New AI Response OFF. Generation diagnostics retain their 24-record buffer and 48-line descriptor structure limit. Ghosting retains its 100-record scroll trace. No provider requests were made for this regression.

## RC.1 owner smoke test

Use the QA build with existing History. One new provider response is sufficient for item 6 if an equivalent response is unavailable.

1. Open Arcsen to Welcome. Confirm `UIs 7.3.52-rc.1`. Check that **Change Logs / Update** identifies it as a Release Candidate.
2. Confirm **Beta Features** is absent in the category list and returns zero results in Search Settings.
3. Search **Generation Debug Mode**. Confirm it opens under **Intelligent and Native UI → Reliability** and starts OFF.
4. Search **Ghosting Diagnostics**. Confirm it opens in the same subsection. Briefly enable **Ghosting Debug Mode** and verify the export identifies RC.1, then turn it off.
5. Reopen an existing chat and verify History and the prior Settings values. If testing Restore Defaults, use a known preview preference so its reset is easy to verify.
6. Open or generate one response with a Markdown heading, inline math and a fenced Code Preview. Check exact code copy.
7. Open a stored interactive Native UI. Move a control and Reset.
8. Open and close a stored Native 3D model. Check orbit, zoom and Reset View where the scene enables them.
9. Change UIScale through supported values, including 1 and 0.5. Check chat, composer and sidebar positioning.
10. Read an older message, return to the bottom, then paste long Thai or mixed-language input. Check scroll position, selection and composer visibility.

The RC.1 on-device smoke, PC UAT and independent live-provider testing remain unverified. Editor 2.24 has a separate highlighter and remains outside this candidate's scope.
