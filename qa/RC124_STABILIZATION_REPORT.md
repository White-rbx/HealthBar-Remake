# RC.1.2.4 stabilization — approved partial development group
14 December 2026 (Asia/Bangkok). Feature Freeze active; QA2 physical Android UAT remains pending.
Starting commit 2a0d75a2d8026dbd183a1d70b103425f33209891; original RC.1.2.3 reference 825b7ad.
Source Arcsen.lua remains authoritative. QA2.1 is a restricted private native fixture candidate based on RC.1.2.3, not a release or Pre.1.

## Implemented supported stabilization
1. Lazy Image by Layout: original interactivePanel branch retains validated descriptor; native geometry is constructed only by Open through existing NativeIllustration.render; Close destroys temporary geometry and disconnects its callbacks. Open revalidates existing aggregate limits; local panel state remains owned by existing panel. Mount ownership check rejects stale callbacks. Illustration-only animation tracks stop while closed; shared tracks retain existing semantics. Open/Close uses original control helpers, unchanged wire schema; compact art.guide adds 131-byte composition/lazy guidance.
2. Retrieved-image grounding: removed unconditional first result fallback from GenerateResponseCore. FilterRetrievedImageSources accepts exact HTTPS markers from at most the existing five returned candidates, deduplicates across messages, removes invented or modified image URLs and source page markers. No additional query, endpoint, download, network or permission mechanisms. Source metadata only for selected returned items; absent selection gets readable fallback. ShouldSearchImages restricts existing search triggers for explicit illustration, tutorial and no-retrieval requests. This is NOT a new search adapter or full intent routing/semantic relevance fix.
3. BF-02 continuity: Workspace.sessionContinuity inspects the current ChatID target prefix before existing context-budget trimming; bounded 200 prior message scan. First turn/new, complete preceding turn/existing, incomplete or unknown/uncertain. Workspace.context returns this data-only signal; existing GenerateResponseCore appends a compact session continuity hint. Retry uses the original index; no Global Memory or cross-chat retrieval. No live greeting test claimed.
4. Authorized offline QA2.1: existing GenerateResponse native fixture path uses the extracted original restrictive intention check to return an explicit local-unavailable message for image retrieval, does not substitute generated art and never invokes the legacy worker. QA build includes only that pure check; no privileged API or live provider is added. Existing authorization and UI hierarchy preserved. New Android candidate retains plain text QA2 coverage; full Native/Math rendering is NOT connected (QA3 still gated).

## New results
- Existing regression demonstrated before fix: Pre.45 composition test failed against unmodified source because collapsed Image by Layout instantiated NativeIllustration geometry.
- 445 PASS in existing Pre.44 source/simulated GUI runner, including 3 new RC124 lifecycle cases; existing 442 checks retained.
- 36 Pre.43, 68 Pre.45.20, 99 RC.1.2 Attachment, 148 Pre.40–42 workspace (five runners total 796 PASS assertions; overlapping categories).
- 10 focused retrieved-image grounding / restrictive intent checks; 8 BF02 continuity checks; original production functions with synthetic data, no requests.
- Recovered Pre.27–33: 156 PASS; original function excerpts with fixture JSON decoder and simulated GUI. Not physical UAT.
- QA2.1: 23/23 native mock tests; 12/12 historical excerpt checks; 7/7 compilation in qa/verify.sh; recovered excerpt harness separately compiled. No Roblox runtime, real Android or live provider calls. The new fixture checks image retrieval denial, no art substitution, Thai/English handling, no duplicate chat and original QA:ping.
- Original source and QA candidate compilation PASS. Git diff check PASS. Core Prompt invariant: existing attachment runner verifies 12,863 UTF-8 bytes, SHA256 3a25aefa91e3914f270d8ea94f52fd82894988b5880bd5c9f67cd1a9464079e2.

## Registry / scope
35 features /176 exact grouped requirements /9 categories preserved. Updated cumulative MEGA_UPDATE_FEATURE_REGISTRY.csv from the recovered original registry (exact original requirement IDs/text confirmed). #01–04 remain gated, no feature completion claimed. F18-02–04 recorded as partial supporting stabilization only, not Pre.18; original 16 animation actions /60 frame references /56 image IDs /one selected SFX remain untouched as captured in the prior recovered Appendix A/B. No artwork, sound, accounts, permissions or credentials changed.

## Outstanding mandatory gate
RC.1.2.4 is NOT accepted/completed. The remaining issues include automatic local thumbnail compatibility (prior owner failure; privileged adapter not supported in authorized host; requires a supported asset selection/preview host and device verification), actual internet image retrieval relevance and distinct response routing (live retrieval and legacy transport unavailable/disabled; no substitute art or fabricated URLs), actual illustration visual quality and native runtime lifecycle acceptance (QA2.1 lacks full Native renderer), and BF-01 attachment credential detection (owner observation not a reproduced false positive; do not weaken detection, must verify synthetic controls and authorized host). BF-02 live provider behavior unverified. The original RC.1.2.4 gate and owner authorization remain outstanding. Pre.1 Branding, Pre.2 Nested Settings, Pre.3 configurable UI limits, Pre.4 Think Harder were not started; no version-only milestone commits.
Minimum supported next action: physical UAT of QA2.1 in an authorized native experience; use supported host for attachment/illustration acceptance, confirm applicable RC.1.2.4 acceptance or explicitly record unavailable adapters with owner-approved resolution; no executor or provider activation. Actual public release remains locked.

## Grouped QA2.1 Android checks
* Existing authorized host must show QA_READY. TopBar, Welcome and navigation, My Input keyboard/UIScale, settings/search, draft/history independence and revocation cleanup.
* QA:ping → exact [Local Fixture] PONG.
* Show me a photo of a mountain sunset from the internet → explicit Local Fixture image retrieval unavailable; no image search or generated illustration.
* ช่วยส่งรูปภาพแมว → same offline denial.
* Draw and show an illustration using shapes → normal offline fixture message; no geometry because full Native renderer is not active in QA2.1.
* Confirm single history tab per chat, no extra replies, and owned UI cleanup after revocation.
* Full Native lazy illustration, real local thumbnails, actual retrieved-image quality and live greeting UAT: pending appropriate authorized host/integration, not passed in QA2.1.

Rollback: checkout verified 2a0d75a QA2 checkpoint for source comparison/private testing; do not reset branch history or touch public branches. Candidate is direct LocalScript in existing authorized test experience; never run full legacy Arcsen.lua as a native QA distribution.

## Size and integrity
- Arcsen.lua: 1,919,837 → 1,927,201 bytes (+7364); SHA256 `c040a8eb3e3bc8be11123c8582462d0ab53dc6d65dfce7d0b98964506b3a00da`.
- Arcsen_QA.lua: 170,533 → 174,470 bytes (+3937); SHA256 `f1bdc9a070ad8332ca9427ee6c543f76ff7a307ca09375856f4fcbea02b7cc70`.
- Geometry caps remain 48 shapes / 220 units per illustration / 440 aggregate; closed illustrations allocate no geometry. No device FPS or memory measurements.
