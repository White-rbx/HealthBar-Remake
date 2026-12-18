# Arcsen Pre.5.5 — Custom Mascot / Pet

Candidate: UIs 7.3.52-rc.1.3-pre.5.5
Source: 7f4e58d92079f4f1b5d0d714f3fc56249a9249db
Source blob: f8688b0883870907e770a26c5524fb7b5d6a6312
QA branch: arcsen-chat-settings-qa
Baseline: 47a79f3179d8d58d347122a5f6ec7d6b2b323028 (Pre.5.4)

## Scope

- Mascot Variant and Pet Variant each offer Fursuit, Lucide icon + Rotation, and Custom.
- Conditional nested Custom Mascot and Custom Pet menus are separate. Editor construction is deferred until first Custom selection; previously created menus hide without losing their session data. Nested Settings availability gates the hidden menus from search results.
- Independent action selectors (9 Mascot, 7 Pet), frame grids, previews, and three named pack slots per character. Custom without overrides falls back to the original registered image frames. Restore Default clears only that character's overrides without leaving Custom.
- Asset Loading provides a reference-logo check and bounded retry; per-frame thumbnails/status remain in Animation Editor.
- Base choice affects live in-memory preferences; existing Save controls base preference persistence. Custom overrides, mode, and packs are session-only. No new persistence, transport, host, or loader integration. No changes to Topbar, provider, or attachment code.

## Executed QA (source extraction / mocked native APIs)

| Test | Assertions PASS |
|---|---:|
| Registry, frame operations, custom mode, isolated packs, preload and asset status | 487 |
| Native image buffer simulated lifecycle | 58 |
| Actual Personalization callback with mocked controls/visibility and image APIs | 84 |
| Repeated prior Pet / Welcome layout mock | 24 |
| Total | 653 |

Candidate source re-fetched at the pinned commit and byte-for-byte compared with submitted UTF-8 source. Existing SettingsIndex and application code outside the targeted sections retained. Tests are not a full native Luau compile or Android execution.

## Android UAT (all pending)

- [ ] Both variant dropdowns display the three options.
- [ ] Select Mascot Custom: only its own submenu appears; no overrides required.
- [ ] Select Pet Custom: both are independently visible; only seven Pet actions available.
- [ ] Open Animation Editor: frame grid, image/selection and preview work.
- [ ] Edit/apply a frame, return to a base variant, then return to Custom; values remain.
- [ ] Search settings with Custom unavailable; hidden categories are not exposed.
- [ ] Save a Mascot pack and Pet pack in the same slot; loading/restoring one does not affect the other.
- [ ] Restore Default in one Custom submenu leaves Custom selected and restores original image frames.
- [ ] Asset Loading shows reference icon (102724716852923) and real status; retry is bounded.
- [ ] Images, animation, layout, scrolling and responsiveness verified on the authorized Android client.
- [ ] Save base variants, then restart: base settings persist by the existing mechanism; Custom session data is intentionally not persisted.

Prior image-load/attachment thumbnail, HTTP 0 and response performance findings remain separate runtime acceptance items. No release sign-off claimed.
