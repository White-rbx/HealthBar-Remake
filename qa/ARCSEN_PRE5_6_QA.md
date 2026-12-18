# Arcsen Pre.5.6 — Character interaction and UX polish

Candidate: UIs 7.3.52-rc.1.3-pre.5.6
Source: 5c1d724d30f6d765703fd3e557aa372a8cd900a7
Source blob: 99568b0e37d96efc2005bc31574e681a89e0c970
QA branch: arcsen-chat-settings-qa
Baseline: 7f4e58d92079f4f1b5d0d714f3fc56249a9249db (Pre.5.5)

## Findings and implementation
- Previous live Welcome and Pet called only showIdle. Stock Idle is a single frame; Lucide runtime did not rotate. Welcome was a Frame, and Click/Hold registry actions had no native input binding.
- Welcome now uses an ImageButton with two native ImageLabel buffers. Touch/mouse click is one-shot; hold starts at 350ms, loops until release/cancel; a hidden ancestor disables playback and clears gesture state. Default static Idle alternates with one Alt Idle cycle after five seconds. Custom multi-frame Idle retains its configured rate/loop. Lucide rotates when animation is enabled.
- One visual controller per live surface; pending images are allowed to load before advancing (bounded wait), and current native frame is retained during buffer swaps. The Roblox preload worker and explicit bounded retry are preserved; no claim that an unavailable or unauthorized asset can be loaded.
- All 56 original asset IDs, 60 references and 16 registered actions retained. All actions are selectable in the Custom animation preview. Only Idle/Alt Idle, Mascot Click/Hold and Lucide rotation have live automatic/gesture bindings in this change; other actions remain explicit preview options.
- The editor is directly inside Custom Mascot/Pet, with animation selector, frame grid, compact Play/Reset, Set/Move/Remove, Apply/Reset action controls, Packs and Advanced Asset Loading. Each character retains its own session override and packs. No extra filesystem persistence.
- History Filter/Sort/Reset share identical X Size, with 3-pixel gaps. Existing choices and cycling behavior retained.
- Targeted Sibling ZIndex cleanup (82 to 69 explicit assignments); no blanket reset. Overlay, popup and intentional sibling/drawing layers retained. No changes to loader, HTTP/provider, attachment transport, or Topbar.

## Executed QA
Extracted source run in Lua 5.4 with Luau compound assignments adapted and native APIs mocked. Not a native full Luau compile or Android runtime execution.

| Test | Assertions PASS |
|---|---:|
| Registry, frame operations, custom mode, isolated packs, preload and asset status | 487 |
| Native image buffer simulated lifecycle | 59 |
| Actual Personalization callback with mocked native UI, compact tools and automatic preview | 88 |
| Actual playback controller: native input/visibility stubs, hold/release/cancel, custom FPS, Lucide and pending frames | 54 |
| Actual History control formula | 35 |
| Repeated prior Pet / Welcome layout mock | 24 |
| Total | 747 |

Pinned GitHub source re-fetched and content compared exactly with submitted source.

## Pending authorized Android UAT
- Welcome Mascot ImageButton: single tap, hold and release, tap outside/close cancellation.
- Stock Idle -> Alt Idle -> Idle; Pet alternate idle; Lucide rotation. Test Animation Off.
- Custom action select, actual preview animation, FPS/loop, frame insert/reorder/remove, Apply and Reset. Pack isolation and variant switching.
- Reference logo and real owner-supplied Image Asset IDs render; native IsLoaded and statuses agree; no unintended flicker.
- History Filter, Sort and Reset equal width on phone and across UI scales.
- Verify layering of popup, loading, and notification controls.
- Prior image-load, attachment thumbnail, HTTP 0 and response lag reports remain open until physical acceptance.
