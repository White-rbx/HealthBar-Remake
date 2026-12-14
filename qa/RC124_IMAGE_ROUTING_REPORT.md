# RC.1.2.4 continued stabilization — QA2.2 (not Pre.1)
Date: 2026-12-14, Asia/Bangkok. Baseline: 902bc2040f5f9bc348e54f0aeb092a014412fad5.
Authoritative original Arcsen.lua remains unchanged in architecture; modified actual local image-request logic directly. The restricted native QA candidate is QA2.2. No QA2 Android acceptance is asserted.

## Reproduced source defects
* Isolated the exact old query normalization/truncation, stopping before URL construction. "Find a photo of X " + 100 Thai ก characters produced a 180-byte string with invalid UTF-8 (utf8.len nil). No network called. New original production helper produces a valid bounded query.
* The original GetResponseRouteCore("Show me a sunset photo") selected Native in the existing test double. The wrapper now selects Standard with a local limitation for a newly eligible/misrouted retrieval request. No newly classified intent enables a legacy transport.
* Exact candidate URL is not relevance evidence: selected returned title "Car at sunset" for "mountain sunset" could pass the previous exact membership check. New bounded subject-title metadata check rejects it. This is not visual understanding.

## Targeted implementation
- IsImageCorrection: one shared correction allowlist.
- BuildImageQueryIntent: preserve subject case/proper names, strip only known request framing at edges, support Thai/English direct requests, reuse original Workspace.clean/redact/prefix for bounded valid UTF-8 and fail closed on sensitive input. Preserve available requested type and drawing exclusion in metadata; no fabricated subject, translated terms, additional queries or new endpoints.
- ImageTitleRelevance / FilterRetrievedImageSources: require conservative complete meaningful token match (English) or literal non-ASCII subject match in available title metadata, while respecting drawing exclusions. Unknown language/metadata is not silently accepted as relevant. Exact URL membership, deduplication, five-candidate cap and existing attribution preserved.
- PerformImageSearch: uses the production query planner and request-owned metadata without modifying the existing transport, endpoints, authorization or request budget. No actual external requests executed in this work.
- ClassifyImageIntent / ResolveImageRequest: separate retrieval, procedural illustration, analysis, explanation and bounded contextual corrections. Resolve only a directly related earlier explicit image subject in the same chat, max 12 prior messages; a different user topic stops the scan. No cross-chat memory or automatic retrieval.
- ShouldSearchImages: local text state (not shared loc.API scratch), existing positive trigger conditions preserved; stricter for illustration, analysis, explanation, correction and text-only requests.
- GetResponseRouteCore / GetResponseRoute: retain existing original routing; correct a misrouted explicit retrieval/correction with a local limitation before request construction or inference. Existing eligible Standard search route remains unchanged. Retry cannot restore an old Native route for this explicit retrieval.
- GenerateResponse / existing fixture build: reuse the same data-only intent and query resolution; unavailable response or subject request, never remote media or generated substitute. QA2.2 native authorization unchanged. Build contains only reviewed pure planning functions, not legacy transport. No new GUI instances per reply beyond the existing message renderer.

## Newly executed verification (not historical reused counts)
- 22 PASS focused image grounding/query/intent/context checks (previous 10 retained, 12 new).
- 449 PASS Pre.44 production excerpt + simulated GUI runner (previous 445 retained, 4 new actual production route checks).
- 36 PASS Pre.43 regression runner.
- 156 PASS recovered Pre.27–33 actual production excerpt harness; added current pure image helpers to recovered scratch runner so production routing is actually exercised; separately compiled.
- QA2.2 verify.sh: 24/24 native API-double tests, 12/12 historical excerpts, 7/7 Luau compilation (source/candidate/wrappers). One new end-to-end fixture covers direct Thai request, related correction, unrelated barrier, independent chat, no Native substitute. No real Roblox or Android test performed.
- Existing historical suite results for unchanged settings/attachments/Workspace and BF-02 remain at 902bc20 evidence, not counted as rerun. All counts separate; some overlap.
- Git diff validation and core prompt SHA verified. Complete source compiles. No provider calls or network lookups in tests.

## Scope and gate
New seven Pre-version groups recorded for all 35 original features, all 176 grouped requirements and nine categories. Pre.1 = four Core UI & Settings features /14 requirements. Registry source requirement descriptions, original IDs and artwork references preserved; development_group and development_version columns added, no implementation claim for #01–04. This stabilization is not a completed Pre.1 or another Mega Update feature.
Remaining acceptance gate: RC.1.2.4 actual local thumbnail compatibility on Android in an authorized supported asset host (no privileged adapter restoration), BF-01 observed attachment credential warning not reproduced with synthetic safe inputs (do not weaken detection), real retrieved image content/quality and actual illustration renderer device acceptance, live BF-02 behavior unverified. Query/title matches cannot verify the pixels or semantic synonyms; cross-language metadata with no literal match is withheld. Runtime image retrieval/renderer remains unavailable in the restricted native QA2.2 distribution. Do not declare RC.1.2.4 complete until supported acceptance requirements are satisfied or owner explicitly resolves unsupported adapters. Feature Freeze and public release locks remain active. No Pre.1 branding/nested settings/limits/Think Harder features started, and no Pre.2 work.

## Grouped Android QA2.2
Use the existing authorized native host. Verify QA_READY, TopBar, navigation, Welcome, settings and My Input, keyboard/UIScale, independent history and drafts, revocation cleanup.
- QA:ping -> original PONG.
- Show me a sunset photo -> explicit Local Fixture offline limitation, not an illustration.
- ขอรูปแมว -> same limitation.
- ขออีกรูป immediately after the previous request -> same offline limitation (related topic).
- QA:ping then ขออีกรูป, or a fresh chat with เอารูปจริง -> asks to specify subject and reports offline limitation, no cross-chat retrieval.
- Draw a sunset using shapes -> ordinary QA fixture; actual Native renderer still deferred.
No AI inference, generated artwork, actual image download or remote result should occur in this fixture. Actual device acceptance still PENDING.

Rollback reference: 902bc2040f5f9bc348e54f0aeb092a014412fad5; keep history intact on private QA branch. No public refs or accounts changed.

## Source integrity and resource scope
- Arcsen.lua: 1,927,201 → 1,938,351 bytes (+11150); SHA256 6ddf2da25896947f34c6f00e07b8a3a66764c88d53c871208f40253a953177cf.
- Arcsen_QA.lua: 174,470 → 184,013 bytes (+9543); SHA256 0a98f88ef609d1dc260e74b7d334919f8287620ae66e9784eb82b4170926f7d0.
- Core Prompt: 12863 UTF-8 bytes, SHA256 3a25aefa91e3914f270d8ea94f52fd82894988b5880bd5c9f67cd1a9464079e2, byte-identical to baseline.
- 180-byte query, bounded input/metadata, 5 candidates and 12 prior messages maximum. Existing geometry/event budgets unchanged; no new GUI elements or live calls; no physical performance claim.
