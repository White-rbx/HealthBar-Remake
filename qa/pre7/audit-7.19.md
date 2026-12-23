# Pre.7.19 QA prompt and Explorer audit

Application baseline: aec917357617fe32be1ae99f1ab38290a8cfa0f4.

## Historical comparison

The GitHub blobs at these checkpoints were read. Counts are JavaScript UTF-16 code units inside the Lua long-string literals (not measured model tokens).

| Commit | CorePrompt | NativeResponsePrompt | NativeResponseFullPrompt | VisualRoutingGuide |
| --- | ---: | ---: | ---: | ---: |
| 825b7ad2dbebd0ee17bf06c2ff32d20b9737a753 | 12848 | — | — | — |
| 1e7adbc79ad82a1ea1fe05c95b2db65314623718 | 9591 | 2360 | 10992 | 3365 |
| db5513ce24c54293d0f8f594744b0f4ef2dc7680 | 9591 | 2360 | 10992 | 3365 |
| fad4202f90ee743f10a5c02969fd68d124477b22 | 9591 | 2360 | 10992 | 3374 |
| aec9173 (baseline) | 9591 | 2360 | 10992 | 3374 |

The older capability description was separated from the core. The baseline still had the native schema, but generic drawing could reach Standard mode, ordinary 2D drawing of a spatial subject could be routed to 3D, and the session's nativeLayout flag incorrectly depended on Chat UI Generator permission. A later display-turn instruction could also be read as banning local image drawing. Some disabled capabilities still received the corresponding schema. These are concrete source-level contradictions; they do not establish that a particular live model became less capable.

## Changes

- Provide a short current capability inventory independent of personality. Keep ordinary requests free of the full Native schema.
- Route explicit supported drawing requests, common Thai and English wording, color pickers and composition requests to relevant guides. Keep ordinary questions and explicit text-only requests as prose. Respect explicit Generative UI restrictions.
- Retain focused Native schema references and examples, and avoid compact markup for compound visual requests. Do not send the matching schema for an explicitly disabled illustration, plot, graph or script-disabled request.
- Keep drawing and remote image search separate. Correct nativeLayout in the session snapshot and qualify the display-turn instruction. Repair eligible legacy Standard retry routes when fresh intent identifies a supported Native capability.
- Keep the Literally Friend presentation separate from capability and permission selection; preserve transparent AI identity and the existing core security rules.
- Remove the Explorer search field and in-panel world toggle. The separate session opt-in is now under Native Permissions, defaults off and is revoked with Inspector or session reset. Continue using the existing host tags, class/service restrictions, local review rules, read-only generated UI scope and Roblox icon registry. No expanded instance or property privileges.

## Offline verification

- Compile Arcsen.lua using luau-compile.
- Run all qa/pre7/test*.py with the Luau CLI.
- Run qa/pre7/test.lua and test_view.lua with the associated NativeWebEvidence modules. The legacy dofile paths are adapted to local fixture loading for CLI use; view fixtures share mocked Roblox constructors.
- 685 counted checks passed (including 160 new routing, prompt assembly and capability checks). The independent Playground and Explorer permission scope fixtures also passed.
- No live provider call, real Roblox GUI, or Android interaction took place.

## Pending live acceptance

Test with the same supported model, config, user message, permission state and empty chat on baseline and candidate. Compare format selection, complete valid descriptor, visual fidelity, interaction, recovery attempts and actual input/output token counts. Repeat for Default and Literally Friend.

| Prompt | Expected |
| --- | --- |
| Draw a fox / วาดรูปสุนัขจิ้งจอก | Actual Image by Layout artwork, not a remote image or caption |
| Draw yourself | Original Arcsen illustration with only permitted reference context |
| Draw a house | 2D drawing |
| Create a 3D house | Scene descriptor when permitted |
| Make a calculator | Working local state and formulas |
| Create a color picker | Native palette controls |
| Show a pie chart | Correct chart type |
| Create a dashboard with a bar chart | Complete layout and chart, no compact-only table |
| Try again | Retain appropriate prior visual context when session memory allows |
| Hello / How to draw a fox? | Ordinary prose |
| Draw a fox with Illustrations off | Explain relevant setting, no descriptor |

Android Explorer: verify no Filter or Tagged Objects control, settings opt-in/off, no unauthorized objects, both view sizes, single/double tap, long-press path copy, icons, approval and denial.
