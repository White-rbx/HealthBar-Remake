# Pre.6 Completion — Asset identifier details

Checkpoint: standalone native UI source, not an integrated Arcsen.lua candidate.

| Selected type | Asset ID | Texture ID |
| --- | --- | --- |
| Audio | Yes | No |
| Decal | Yes | Only independently verified metadata; otherwise unavailable |
| Image (standalone image asset) | Yes | No inferred texture ID |
| Video | Yes | No |
| Font / Fonts / FontFamily | Yes | No |

The owning authorized project supplies the selected metadata record. IDs are formatted as decimal strings without unsafe floating-point conversion. The component does not request assets, resolve texture IDs, infer IDs, or use any external clipboard interface. Copy opens a read-only TextBox containing the selected identifier and a manual-copy instruction. No automatic clipboard-success message is displayed. The TextBox content and previous row callbacks are cleared when selection changes or is destroyed.

## Verification

```sh
texlua qa/pre6/test_asset_ids.lua qa/pre6/AssetIdDetails.lua
```

131/131 offline assertions passed (model, identifier validation, mocked native UI, selection/focus transitions, disabled missing texture action, stale selection cleanup, lifecycle). Native device interaction, touch selection and the actual OS clipboard are not verified by these tests.

The source is isolated under qa/pre6; Arcsen.lua, Loader, transport and production branches are unchanged. No executor-specific clipboard capability is included. Integration into an authorized native application and Android UAT remain pending. No API compatibility or Pre.6 release acceptance is claimed.

Reference: [Roblox TextBox](https://create.roblox.com/docs/reference/engine/classes/TextBox).
