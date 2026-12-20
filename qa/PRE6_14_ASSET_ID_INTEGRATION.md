# Arcsen Pre.6.14 — Asset Details ID manual copy

Source: `78f30a2f2123e85821e183ce9e7435f2c15d0392`; base blob `cb9a2f7453f1dfd3f531d7bcf9dfa96e95ad2ad3` (Pre.6.13). Candidate blob `4bf56fac8699713e50c6a7caf3a7a6f3f2c7f418`. Readback matched the committed source exactly.

Changes are confined to AssetBrowserPage, the version label, and changelog. No transport, loader, clipboard service, API-search, media permission, or playback changes. Existing audio metadata-only restrictions (Use/Save/Favorite) remain intact.

- Existing Audio and Image detail pages: Copy Asset ID opens a read-only TextBox, with manual OS copy instructions, not an asserted clipboard write.
- The view model distinguishes Decal from Image and supports Video/Font identifier records. Decal texture display requires an independently verified explicit texture ID. Existing discovery supports Audio and Image only; Decal/Video/Fonts discovery and verified texture resolution remain pending. No additional asset API calls.
- Manual-copy state is cleared on selection changes, close, diagnostics, permissions refresh, and disposal.
- Native GUI/device touch selection, long ID readability, and actual clipboard interaction: pending UAT.

Verification using the exact modified AssetBrowserPage excerpt within the existing mocked native UI harness:

| Suite | Passed |
| --- | ---: |
| Dedicated browser page including identifier tests | 479 |
| Library UI | 259 |
| Native tools UI | 129 |
| General UI | 314 |
| Total assertions from passing suites | 1181 |

The separate legacy Browser test stops at its assertion that a 50-item fixture produces eight normalized results. Both the unchanged Pre.6.13 baseline and the candidate produce 40 and fail that same assertion. This is a pre-existing stale test expectation, not a newly discovered candidate regression; that suite is not counted as passing. Full Luau application compilation, genuine Android rendering, live provider and API acceptance were not executed.

No release acceptance claimed.
