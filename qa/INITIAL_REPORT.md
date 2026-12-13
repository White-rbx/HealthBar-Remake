# Initial RC.1.2.3 Native Integration — Feature Freeze
## Verified source
- Starting commit: 825b7ad2dbebd0ee17bf06c2ff32d20b9737a753
- Original Arcsen.lua Git blob: 6d524df9d85a601eb5e77170fa274f50ada1b56f (1,915,664 bytes).
- Original file has 33,668 LF characters / 33,669 logical lines; unchanged.
- Original Core Prompt: 12,863 UTF-8 bytes, SHA-256 3a25aefa91e3914f270d8ea94f52fd82894988b5880bd5c9f67cd1a9464079e2, unchanged and inactive in fixture mode.
- Previous reference: arcsen-modular-qa e81f9cff3276e9cc6711076d8fcc438f4fa2ddc8, unchanged.
- Production baseline: loadstring 191d5cf25445318a9adf8cbbbc88de31f8820eaf, unchanged.

## What this cycle is
A supported, bounded initial native LocalScript candidate derived directly from the pinned original application's source ranges and functions. It is not the previous modular bundle. The full original Arcsen.lua is retained unmodified on the new branch; the build recipe reproducibly derives Arcsen_QA.lua from it. The candidate has no runtime ModuleScript requirements, no exported bundle, no executor or protected GUI dependency, no external transport and no account integration. The actual legacy source includes unsupported runtime and network dependencies, so it cannot simply be executed in an authorized native LocalScript host. The original source remains the historical baseline; the QA candidate is a deliberately narrower native projection, not full Mega Update or full original workflow parity.

| Original source lines | Function / existing workflow | Initial adaptation |
|---|---|---|
| 231–348 | Corner, ListLayout, Stroke, Gradient | Retained original helper definitions |
| 511–546 | loc, tweenStyle, Tween | Owned tween cleanup and replacement |
| 550–555 | Original ExperienceSettings startup | Explicit PlayerGui-owned authorized ScreenGui hierarchy, independent identity and host diagnostics, bounded wait |
| 750–1018 | Window, header, history, settings navigation, composer | Original constructors and callback; create owned corner, native canvas sizing |
| 1389–1503 | meg / MessageOut local presentation path | Original message construction, plain escaped content or validated local RichText, no external content processing |
| 2313–3086 | Settings page, icon registry, SettingsIndex, addset | Original category/search behavior; no persistent usage writer; unintegrated controls labeled deferred |
| 3704–3926, 3943–3952 | RichText escaping, InputFormatting, Workspace.clean | Retained supported functions |
| 4904–4922 | LayoutUnits | Retained UIScale calculation |
| 14067–14345 | addchat | Original local history tab and options; session-only records; remove command-mode dependency and unbounded tween waits |
| 20918–21334 | ComposerEditor / My Input | Original position, preview, formatting and selection; clipboard adapter replaced with native fallback |
| 21336–21581 | ComposerLayout | Original measurement, keyboard inset and adaptive layout |
| 21583–21841 | Welcome | Original local Welcome library, selection, rendering and lifecycle; no external data |
| QA source bindings | Original API and Workspace slots | Local Fixture only; bounded per-session messages/drafts; TopBar, cleanup and host checks |

The initial candidate preserves original layout geometry, branding, direct functions, UI hierarchy and basic local workflows where supported. The original Core Prompt is not used to generate fixture replies and is not copied into the fixture candidate. Source range selection and exact adaptations are in qa/build_initial.py; the two build-time glue files are not runtime dependencies.

## Executed verification
- Original source and candidate compilation plus native test wrappers: PASS (7 checks).
- Initial native API test-double checks: 19/19 PASS.
- Selected applicable RC.1.2.3 historical assertions: 12/12 PASS, exact excerpts of arcsen-pre4511-layout.luau and arcsen-pre457-welcome.luau.
- Historical RC.1.2.3 full suite: 1,058 reported PASS in original tests/Arcsen-RC1.2.3-QA.md; not rerun in full against the new candidate.
- Separate prior Mega Update checkpoint: reran 377/377 PASS in unchanged direct-release-tests; not assertions of candidate parity.
- Original artwork registry on prior checkpoint verified in previous_registry.log; candidate does not activate Mascot/Pet in this initial cycle.
- Actual Android / RustStudio / official Roblox UAT: pending. No actual provider requests, media transfers, historical memory transfer or external infrastructure changes.

## Limitations and next boundary
Full history persistence, saved responses, Intelligent UI, native Math/3D, educational simulations, attachments, Mascot/Pet and memory review are not connected to this initial candidate. Their original source and prior verified QA artifacts remain untouched. No unsupported runtime features were restored. Theme inheritance and touch/keyboard/UIScale geometry still require actual mobile verification. This is a bounded initial candidate, not a release-ready implementation. Do not begin another feature integration before the initial Android UAT.

## Rollback
The original baseline and both earlier QA branches are untouched. Remove the new LocalScript from the approved private QA host to stop testing this candidate, or restore the previously accepted authorized QA source at e81f9cff3276e9cc6711076d8fcc438f4fa2ddc8. The original source remains pinned at 825b7ad2dbebd0ee17bf06c2ff32d20b9737a753; no production branch merge or deployment.
