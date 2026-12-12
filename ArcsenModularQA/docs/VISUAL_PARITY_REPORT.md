# Arcsen — Final Visual Parity comparison
Reference: White-rbx/HealthBar-Remake `loadstring/Arcsen.lua`, frozen blob 6d524df9d85a601eb5e77170fa274f50ada1b56f (reference branch commit 191d5cf25445318a9adf8cbbbc88de31f8820eaf).
Starting modular commit: e947af6f1f145fc92c14dd843e84d15381833b5c. Source-property comparison and native API-double tests, not screen pixel measurement.

| Area / original source lines | Implemented result | Deliberate difference |
|---|---|---|
| Window L750–780 | 0.8 × 0.8 landscape, alpha .2, 5px inset border, 8px corners, 30/70 columns | Portrait/mobile drawer 96% × 90%; centered anchored window rather than legacy animation that changes screen position. Scale caps keep window inside its host. |
| Header L785–846, 877–890 | 50px blue gradient 45°, sidebar 90°, original cyan title/branding, settings/new assets, blue version strip 15px, header icon strokes | Buttons centered within header for touch; QA identifier stays Clean QA • M9; glyph fallback if image unavailable. No legacy tween/policy injection. |
| History L848–860, 14067–14165, 14052–14060 | Gray-base gradient sidebar; white-translucent inset/stroked rows, 30px More, inactive .8/selected 1 scale on wide layouts | Narrow mode keeps scale 1 for touch, search/filter/pin/rename/consent controls and 3px scroll affordance retained; extra history controls require a taller top area. |
| Welcome L21645–21672 | Existing centered labels, 25/18 point, subtitle alpha .2, original mascot/pet registry | Keep verified deterministic greeting, no untrusted RichText or new welcome scheduler. |
| Composer L927–979 | 50px minimum, original gray 64, more gray 102, green action 128 with contrast glyph, inset borders, scaled 40px square controls | Preserve editable multiline, safe status/Cancel/Retry and keyboard-aware sizing; no unsupported slash commands copied. |
| My Input L981–995, 1113–1179, 21288–21324 | Gray inset 8px panel; bounded right aligned 300px wide on landscape; operations and preview retained | Portrait spans safe available width; 3px scrolling and separate full-width Memory Review remain. |
| Settings L2320–2332, 2997–3065, 13494, 28770, 29184, 29338 | Restore 5px inset container, category outlines and original category icons/blue-purple accent colors, original expansion labels | Existing validated nested tree/search/large touch controls and capability states remain. Project group uses existing folder asset (not an exact legacy category). No restricted legacy categories restored. |
| Messages L1435–1519 | Directional role accents, 90% content, 5px row spacing, 12px name, 3px inset/1px role-colored stroke on normal message body | Readable default 16px body (12–24 configurable), subtle contrast-aware fill; structured cards and math retain validated native geometry rather than legacy editable text. |
| Art/animation | Exact asset registry and existing animation lifecycle | Actual Roblox asset loading, subjective pixel parity and native animation timing still require device retest. |

Changed application modules: UI/View, UI/SettingsView, History/HistoryView, Chat/MessageView. All remaining 72 source/QA modules are byte-identical to e947af6. No provider, animation, schema, memory, persistence or core module changed. Native host integration is additive build glue, not a new application module.

Performance: original bounded 30-message page and stable history row reuse retained; scale writes idempotent; deferred visual resize now reschedules on view/page changes instead of dropping the new view's resize; role-color update changes existing stroke; settings header/tree stays stable. Closing destroys active visual scopes and animation jobs, so rendering is re-created on reopen where required to safely reinitialize native visuals. No FPS/Android memory claim.

Actual Android visual acceptance is PENDING. The source comparison establishes restored properties and explicit safety/mobile adaptations, not exact pixel-for-pixel equality.
