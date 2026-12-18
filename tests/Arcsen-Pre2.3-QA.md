# Arcsen Pre.2.3 — QA checkpoint (18 December 2026)

- Source checkpoint: `ce10ab909f0ae88a25857b724656daf49255fbbe`
- Source blob: `5b7b106e9ab04df11e08a0e678af63e46d257733`
- Branch: `arcsen-chat-settings-qa`
- Version: UIs 7.3.52-rc.1.3-pre.2.3

## Implemented scope
- One visible New Look Response setting for the enhanced user and AI message appearance.
- Existing NewAIResponse values migrate to NewLookResponse; compatibility alias synchronized. Default remains off, matching the existing setting.
- New Look user message group uses a background transparency of 0.85 and the configured user message color. The AI presentation and HereChat behavior remain unchanged.
- Preserve text alignment, raw message copy and existing RichText formatting; mixed RichText/inline icon rendering remains pending.
- User inline icons are rendered in plain messages only with New Look enabled. Legacy appearance uses the existing text projection.

## Verification
45/45 extracted source-logic assertions passed using Lua 5.4 (not a full Luau compile or Roblox runtime). Covered preference migration, canonical precedence, compatibility alias, setting toggles, role isolation, user icon gating, raw source preservation, and exclusion of user-authored native descriptors. GitHub readback matched the uploaded source exactly. Physical Android UI, layout, and asset-load acceptance are pending.

Pre.1 HTTP and attachment-thumbnail defects remain deferred; no transport, loader, authorization, or asset-loading changes were made.

## Deferred product notes
- Proposed local `/cal`: an in-chat calculator, using bounded mathematical interpretation rather than executable input, with no AI provider requests; not implemented yet.
- Feature #16 Multimedia: when that milestone is authorized, consider `/music` as in-chat local controls, preserving legacy command compatibility. Search, preview, permitted download-and-play, metadata/description, source, artist, attribution and license details should come from an approved audio provider. Missing descriptions must be shown honestly. Provider selection, download rights, supported local audio, and real playback are unverified; no nonstandard asset API integration has been implemented.
- The above notes do not add a new numbered feature or mark any deferred capability complete.
