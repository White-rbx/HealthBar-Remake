# RC.1.2.4 executable supported acceptance — QA2.3
Date: 2026-12-14 (Asia/Bangkok). Baseline d1bcb30f362c49147ad480b180b6b6d525c0fc79.
Feature Freeze active; no Pre.1 or general QA3/Pre.2 activation. No real Android execution occurred.

## Why this change
QA2.2 had plain-text fixtures only. Physical illustration UAT could not exercise the source-level stabilization because no production renderer was mounted in the authorized host. The minimum additional supported behavior is fixed, explicitly requested acceptance fixtures passed through the existing Native panel validator/renderer and the original chat send/draw/scroll ownership. This reuses the production renderer, including local interactive state, rather than creating a second renderer or supporting arbitrary response descriptors.

## Supported implementation
- Original Arcsen.lua: existing art.render uses existing LayoutUnits.width to convert screen pixels into logical UIScale units; pre-existing geometry caps unchanged. RenderNativeResponse interactive panel set/canAct/inView accept an optional restrictive view-authorization predicate, used only in fixture path. No new grants.
- Fixed RC124IllustrationFixture / RC124AcceptanceReply (11663 / 11702), original GenerateResponse (25777), original DrawMessageCore (20778) and meg message layout. Validated fixed descriptors (7391) mount existing RenderNativeResponse (9708) within the original owned assistant message. Invalid descriptor uses existing schema diagnostic. Fixture keys only; ordinary pasted descriptors and unknown commands remain text-only, New AI Response is not globally enabled. No Native Math engine, general Native/Generative response parser or live inference included.
- Original data-only AttachmentFiles.checkData reused via exact reviewed projection, fixed benign and synthetic-denial fixture only; no local file picker, reads, attachment transfer, arbitrary credential test input or weakening of detection. Original Workspace.redact retained instead of QA identity stub.
- Original per-chat sessionContinuity and image query/title/selection checks invoked on local or fixed synthetic data. These are not provider acceptance.
- Authorized startup adapter: reproduced delayed approved hierarchy failure in simulated host. One shared <=2 second retry window only for pending identity or missing correctly approved host children. Existing wrong-type/incompatible objects, nonempty host, failed ownership/approval, denied grant are not accepted. Revocation while pending fails closed. No new identity system or grant-writing. This is simulated evidence, not a reported physical Android defect.
- Existing QA build remains the single-file source projection: includes actual pure native schema + panel renderer/fallback dependencies with unsupported clipboard binding omitted, no network/privileged adapters. The code-size increase is from retaining production dependencies; only fixed validated RC124 panel fixtures are reachable, no general QA3 capability. Source distribution remains only the authorized LocalScript.

## Acceptance matrix — source vs platform vs physical
| Requirement | Supported source / executable fixture | Physical acceptance / limitation |
|---|---|---|
| Native initialization | Existing authorization; bounded hierarchy readiness | QA2.3 Android PENDING |
| Lazy Image by Layout | QA:illustration through actual validator/renderer | PENDING: open/close/scale, visual inspection of fixed composition |
| Multiple / interactive illustration | QA:illustration-multi, QA:illustration-reactive | PENDING: independent open/close, shape increments, Reset and current mounted state |
| Illustration-only animation | QA:illustration-animation | PENDING: play while closed, open, pause on Close, reopen; no other consumer |
| Invalid illustration and lifecycle | QA:illustration-invalid and authorized revocation | PENDING: safe text diagnostic, no geometry, cleanup |
| BF-01 attachment credential warning | QA:attachment-safety actual checkData, fixed synthetic benign/denied cases | PENDING synthetic UI diagnostic; original physical file-warning false-positive NOT established |
| Actual local image thumbnails / expanded local preview | No supported native local-file access adapter; not a QA2.3 test | BLOCKED/platform: requires sanctioned local file selection/preview host capability or separate owner-approved asset-based alternative. A Roblox asset thumbnail is not proof of local-file thumbnail compatibility. No privileged API restored. |
| Image intent and metadata grounding | QA2.2 existing offline prompts, QA:image-grounding fixed returned metadata | PENDING offline fixture; actual retrieved-image relevance/visual content BLOCKED while live retrieval unavailable. |
| BF-02 conversational continuity | QA:continuity current session signal and existing source context logic | PENDING local signal; actual live model greeting/retry behavior BLOCKED while provider unavailable. |
| Live generated illustration aesthetic quality | Original guide and validated fixed composition | BLOCKED without authorized provider and appropriate actual output; fixed artwork is not evidence of model-generated output quality. |

Do not require the owner to report PASS for unavailable capabilities in this candidate. Record them BLOCKED separately, preserving their original requirements. Minimum next acceptance is the executable grouped native tests plus owner-approved resolution/authorized supported integration of remaining platform-bound tests. Pre.1 is still gated by original applicable stabilization acceptance; no false blanket RC.1.2.4 completion.

## Actual verification
- QA2.3 native API-double 34/34 PASS (10 new vs 24). Covers original 24, production fixture lazy Open/Close with instance count reuse, UIScale, reactive state and stale callback, multiple fixtures, invalid descriptor fallback, synthetic checks, revocation cleanup, delayed authorized hierarchy, deny/revocation before readiness, illustration-only animation timer and arbitrary user descriptor rejection.
- Before readiness fix the new delayed hierarchy test failed with QA_NATIVE_HIERARCHY_REQUIRED. After bounded wait it passes, and denial still fails closed.
- 12 existing historical excerpts / 7/7 compilation from qa/verify.sh. Actual original complete source and generated candidate, plus wrappers, compiled.
- 449 PASS Pre.44 production/simulated GUI renderer regression; 156 PASS recovered Pre.27–33 production excerpt suite with current routing helpers. Re-run justified by renderer/view changes; no unnecessary re-runs of unchanged image grounding/continuity/other settings suites.
- Source-invariant CF: actual Core Prompt unchanged; source diff/manifest and projection static checks pass. No claim physical UAT, visible artwork taste, device FPS or live model behavior.
- Registry retains 35 features, 176 requirement IDs/text, nine categories, seven Pre groups and artwork registry. F18-02..04 updated only as partial RC124 fixture evidence, not Pre.2 completion.

## Focused Android UAT — use existing authorized native LocalScript host
Do not use a privileged runtime or change authorization on the client. Existing Thai setup in qa/INITIAL_QA_UAT_TH.md remains applicable; candidate version QA2.3. If the approved host cannot install or start the LocalScript, record BLOCKED or the exact startup code.
1. QA_READY, TopBar / Welcome / settings / My Input and keyboard / scrolling.
2. QA:ping -> exact [Local Fixture] PONG.
3. QA:illustration -> titled Open Mountain sunset Image by Layout button, no geometry before Open. Open shows the fixed original native shapes; Close releases them. Test repeated Open/Close and UIScale/rotation with narrow display.
4. QA:illustration-multi -> two independent toggles; open either/both; close either; no unrelated state changes.
5. QA:illustration-reactive -> open Resizable block, tap rectangle (increments width), close/reopen (current mounted panel value preserved), Reset; the separate statistic can still consume shared state while art closed.
6. QA:illustration-animation -> turn Animate on while closed, then open and see animation; Close pauses illustration-only work, reopen resumes current state. History redraw intentionally rebuilds a collapsed view (no persistent panel-state acceptance claimed).
7. QA:illustration-invalid -> bounded Schema Validation diagnostic, no illustration geometry and surrounding text preserved.
8. QA:attachment-safety -> benign PASS; synthetic credential denial PASS; no file/transfer. Not real device attachment access.
9. QA:continuity -> new in fresh chat; existing in same chat after earlier reply; no cross-chat lookup.
10. QA:image-grounding -> PASS on fixed metadata only, no remote image. Normal internet-photo requests still report offline limitation.
11. Switch chats / close-reopen TopBar, then have existing authorized host revoke access in a populated/open fixture; owned GUI stops and cleans up.
Record per item PASS/FAIL/PENDING/BLOCKED. Actual provider, filesystem, external media and absent adapters must stay separate from this native candidate verdict.

Rollback reference: d1bcb30f362c49147ad480b180b6b6d525c0fc79 (compare/check out prior source for private testing; do not rewrite branch history or touch protected refs). No release, merge, deploy, account or provider changes.

## Size and integrity
- Arcsen.lua: 1,938,351 → 1,945,235 bytes (+6884); SHA256 8e04b69076007b143a60e3f4c63c14713ea0b7b9e7b9ae174783000776898321.
- Arcsen_QA.lua: 184,013 → 421,401 bytes (+237388); SHA256 e17f6d8e2e82dc3f93c263b91a4fa4663842ad324d38f0369ea76b907a7f2a65.
- Core Prompt: 12863 UTF-8 bytes, identical SHA256 3a25aefa91e3914f270d8ea94f52fd82894988b5880bd5c9f67cd1a9464079e2.
- Original 48 shapes / 220 geometry units per illustration / 440 aggregate caps preserved. Collapsed art creates no geometry; active root/connection ownership bounded. No physical performance measurement.
