# Arcsen Pre.45.20 — Intelligent Settings QA

Baseline: [UIs 7.3.52-pre.45.19](https://github.com/White-rbx/HealthBar-Remake/commit/a5857b9b5edf4319ff17e7b3b10e27271e163997).

## Settings inventory

| Measure | Result |
|---|---:|
| Settings categories reviewed | 15 |
| Option builder sites reviewed | 73 |
| Fixed Settings option rows with trusted icons | 93 |
| Searchable fixed option rows | 94 |
| Searchable categories | 15 |
| Rendering subsections and their options | 7 subsections, 29 options |

The counts distinguish source call sites and instantiated rows. The fixed icon count expands the existing Personalization, Chat Settings and Rendering helpers. Dynamically populated command and ArcScriptCenter rows receive semantic icons in addition to the 93 fixed rows. Commands are searchable when loaded. ArcScriptCenter is searchable by category with explicit opening required. Signed policy and account workflows keep their original access paths. The hand-built Custom Instructions form adds one searchable entry without an o() row icon. Change Logs is searchable by category and has no o() options.

## Behavior and compatibility

- The original o() return fields and callbacks remain available. The optional final icon name resolves through the existing trusted Lucide table. Settings also get icons from the local semantic mapping. Unknown names leave the existing geometry intact. Explicit On/Off state uses readable captions and separate visual symbols. Settings-sized selectors get a neutral chevron and bounded placement.
- Search matches partial words, case-insensitively for ASCII, with every entered term required. Thai and other scripts can be matched literally. The field stays above the Settings list. Category matches expose its eligible options. Option matches retain their ancestor and relevant subsection heading. No-results and Clear operate locally. The row index reads authored captions and aliases. API key values, query history, messages, receipts and case details are excluded.
- Clear restores normal expansion without recreating Instances. It restores the prior Settings scroll position within current canvas bounds after layout settles. All scrolling changes are scoped to Settings. Expanding an account section may trigger its established network behavior when deliberately opened by the user. A search result by itself does not open it.
- Ranking uses accepted interaction counts for opted-in changes, descending, with the agreed default order on ties. New ordering takes effect on reopening. Data persists in SettingsUsage.json via the existing local Workspace serializer using only stable category IDs and bounded counts. Installation and refresh, queries, expansions and rejected or duplicate operations do not count. Read-only displays, credential entry and actions without a reliable success signal are excluded.
- Rendering fields and permissions retain their previous semantics. Existing Custom values remain reachable and retained while another quality is selected. Icons and Settings search do not change the Native schema, Core Prompt, recovery limits, HTTP handling or benchmark safeguards.

## Verification

| Suite | Checks passed |
|---|---:|
| Legacy Native, Math and Generative | 156 |
| Workspace Pre.34–Pre.39 | 57 |
| Workspace, Welcome, Editor and Composer | 131 |
| Generative actions and obstacle simulation | 36 |
| Viewport, rendering, routing, transport, recovery and scroll | 391 |
| Pre.45.20 Settings mocks | 46 |
| **Total** | **817** |

Whole-file Luau compilation and git whitespace checks passed. Core Prompt **11,863 → 11,863 UTF-8 bytes**, verified byte for byte. Tests exercise production search and row helpers with mocked Roblox signals and geometry, including the real Intelligent and Native UI Settings builder. Mobile and PC UAT remain pending.

## Mobile and PC UAT

| Area | Verify on real clients |
|---|---|
| Layout and icons | Open all 15 categories. Check compact icons, captions, button alignment, state cues, combined inputs and dropdown alignment. On Android test portrait, landscape and split-screen where supported. On PC resize to a narrow window. |
| Search | Try “render”, “input size”, “Intelligent and Native UI”, a command caption and an unmatched string. Verify expansion, row counts, relevant headings, unavailable rows, and Clear. Enter a Settings value, filter and clear, and confirm the value remains. |
| Keyboard and focus | Open and close the native keyboard on Search Settings. Test a floating Android keyboard and native text selection. Confirm Search Settings stays independent of Search Chats and the chat composer. |
| Selectors and restoration | Scroll with a dropdown open, switch queries, clear search, and compare expansion and scroll position with the original view. Confirm a filtered owner loses its dropdown. Open ArcScriptCenter manually and verify existing Feedback or Appeal visibility rules. |
| Ranking | Make an accepted change and retry the identical value. Confirm order stays fixed in the current visit and updates after reopening. Restart with local persistence and confirm the ranking is retained. |
| Rendering and scroll | Switch Custom → High → Custom, verify values and benchmark controls, then test recovery settings. Use Ghosting Debug Mode while revisiting a long chat to check for a regression. |

The 46 Settings checks do not emulate real font rendering, native mobile focus, compositor timing, split-screen IME placement or Ghosting on device. Settings order falls back to session-local counts if the host lacks local write support.
