# Arcsen Pre.7.13 — source audit

Anchors refer to [Pre.7.12 Arcsen.lua](https://github.com/White-rbx/HealthBar-Remake/blob/1e7adbc79ad82a1ea1fe05c95b2db65314623718/Arcsen.lua). This review compares the 35 feature descriptions and recovered details supplied by the owner. The full 176 individual groups were not available as acceptance cases. “Found” identifies code, “Partial” means narrower coverage or unverified details, and “Gap” means no matching control or implementation was identified in this candidate. None imply device acceptance.

| # | Feature | Evidence and limits |
|---|---|---|
|01|Branding|Partial. ArcsenLogo at 870. Cyan styling and open/close icon parity need device comparison.|
|02|Nested settings|Found. Category tree, usage sorting and search at 3493, 3673, 3828 and 4038.|
|03|Configurable limits|Found. No matching user limit settings identified. Fixed attachment caps remain at 28699–28700 and inline images at 17954.|
|04|Think Harder|Found. One-turn selection, quota and instructions at 4830–5078. Verify composer reset on touch.|
|05|Sandbox|Found. SandboxLevel, guarded execution and separate controls at 4599, 14903 and 15503.|
|06|URL Connection|Partial. Supported public URLs and local bookmarks at 4904–4942, composer preparation at 36312.|
|07|Dynamic authorization|Partial. One-use second Send within 15 seconds at 4845 and 29090. This applies to Gemini URL Context. No general-purpose URL grant.|
|08|Connection Manager|Partial. Session bookmarks can be removed at 36300 or cleared at 36121. Bookmarks do not authorize retrieval.|
|09|Open Explorer|Partial. Read-only snapshot of registered Arcsen surfaces at 32951, 36014.|
|10|Engine API Registry|Partial. Curated Frame, TextLabel and ImageLabel metadata at 32955. Full engine coverage absent.|
|11|Instance icons|Partial. Registry icons and OwnedClassIcon at 36024. Verify image loading.|
|12|Native UI Explorer|Partial. UI context at 22798 and owned surface inspector at 36014. Arbitrary generated tree parity unverified.|
|13|Allow Cam|Partial. See legacy findings below.|
|14|Cross-Sandbox permissions|Partial. Chat Lua scope and invalidation at 15864 and 25391. No complete cross-sandbox grant manager identified.|
|15|Allow Download File|Found. Policy at 15955, marker parsing and preview at 17960–18004. Delivery pending.|
|16|Multimedia|Partial. Image collector at 17948, playlist and audio player with PlaybackLoudness history at 35618–35940. Video playback unverified.|
|17|Danger Zone|Gap for the recovered mode. See below.|
|18|Image by Layout|Found. Shape rendering and resizing at 8398–8560.|
|19|Native 3D|Found. Scene validation, native bridge and camera logic at 20024–21114. Touch and motion unverified.|
|20|No Lazy Render|Gap. Rendering settings at 37112 expose component switches. No matching immediate-render toggle found.|
|21|JSON reliability|Found. Panel validation at 9172–9416, recovery limit at 37172.|
|22|Targeted recovery|Partial. UIRecovery.run and prepare at 27112 and 27182 guard single-component recovery and reject ambiguous multiple candidates.|
|23|Mascot and Pet|Found. Registry 1506–1532 has 56 unique images, 60 references, 9 mascot and 7 pet actions. Regular 3 FPS, click/hold 10 FPS, static idle. Visual defaults pending.|
|24|Animation editor|Found. Frame slots and editing controls around 32123–32161. Touch reorder and preview pending.|
|25|Animation packs|Found. savePack at 1638, slot controls at 32282. Verify round trip on device.|
|26|Notifications|Found. Topbar 9999 and tab 99 thresholds at 650 and 16567.|
|27|History|Partial. Filters and separate pinned/normal pages at 5842, +10 at 16357. No confirmed 150-message retention option or height/text limit controls.|
|28|Medical learning|Gap. No dedicated synthetic ECG model identified among Learning Lab models at 33041.|
|29|Drawing|Partial. Shape-based illustration renderer at 8398–8560. No separate freehand workflow verified.|
|30|Native web and URL Context|Partial. Gemini query path at 4943, 17827 and 27808, Tavily when configured. No live provider verification.|
|31|Instructor|Found as personality guidance at 5609. No learner outcomes tested.|
|32|Message rendering|Partial. Direction resolution at 1470, inline images at 18005, math and Markdown at 37114. Mixed-script device layout pending.|
|33|Educational physics|Found. Pendulum, spring and wave models at 33041, controls at 35314.|
|34|Saved projects|Partial. In-memory Learning Lab records with import/export at 33050–33143. General UI project persistence unverified.|
|35|Cross-chat memory|Found. Session eligibility, intent, quote selection and access recheck at 6311, 6417, 6441 and 27754. Global summary separately filters at 31178.|

## Legacy and permissions

- The May history at 186–198 records /AllowCam with a viewport and automatic shutoff. CharacterObserve at 15122 returns structured observations under character-control permission. The current command module has no /AllowCam handler. This is not proof of full restoration.
- Line 188 records the Globalchat to Herechat rename. The bridge at 30833–31084 dispatches to ArcsenCommand-Module.lua. Both QA and the runtime loadstring branch had module blob 63b58913222ffc452f4729d2ce2b9d4c34eb2149 at inspection. Lines 456–480 implement ON, OFF and STATUS. The runtime reference remains mutable. No change to that branch or module. Retired OpenChat records are skipped at 29202 and 29363, and the bridge rejects an OpenChat-enabled cached module at 30838.
- Local Reset at 36076 requires enabling reset and confirming an individual action within ten seconds. This provides no evidence of two presses to enable the recovered elevated mode or a blue-to-red theme transition. Independent file, sUNC and Chat Lua controls exist at 15746, 15582 and 15864. No combined switch, unlimited attachments, loop toggle or unrestricted Native access was added. Existing protections including guarded Lua and file limits remain. Protection of CoreGui.ExperienceSettings across all modes is unverified.
- All eight Native settings headings occur at 37112, 37119, 37124, 37138, 37154, 37224, 37279 and 37353. These cover Rendering, Visual Effects, Performance, Customize, Reliability, Code & Content Preview, Preset Management and Benchmark. Heading presence alone does not establish functional parity.
- User Safety is separate from the 35. No dedicated acknowledgement flow verified. This patch does not grant permissions from acknowledgement.

## Verification and outstanding checks

Run Python 3 qa/pre7/test_stability.py and qa/pre7/test_recovery.py with Luau on PATH. The suites passed 27 and 62 checks, including invalidation, query isolation, edited quotes, image parsing and disposable panel values. The independent Lua 5.4 fixtures test.lua and test_view.lua passed 93 and 114 checks with NativeWebEvidence.lua and NativeWebEvidenceView.lua supplied as arguments. These fixtures do not exercise live providers. Luau compilation passed for Arcsen, the command module and four fixture files.

The two changed search and history instruction strings together decreased from 1,761 to 802 UTF-8 bytes when both are included. This excludes dynamic JSON and does not measure billed tokens.

Pending live QA includes Gemini model support, sources, revoked access and retry behavior. Pending Android QA includes switching tabs between confirmation taps, sending again after reset, loaded images with distinct query parameters, edited recall, conditional color panels, HereChat lifecycle and existing touch controls. No production release.
