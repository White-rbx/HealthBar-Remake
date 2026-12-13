# Arcsen — Direct Original Native Source Upgrade
Continuation from 0877f63b561d27c154327ebf7ac9309724f0635c; Feature Freeze active.

The previous checkpoint reconstructed a constructor in a modular implementation. This continuation uses the actual reviewed original native source statements directly. The original full Git blob was read and SHA-256 verified: loadstring/Arcsen.lua, 191d5cf25445318a9adf8cbbbc88de31f8820eaf; blob 6d524df9d85a601eb5e77170fa274f50ada1b56f; SHA-256 928f409b78445b76d0b795e125ae50c0dd650251eb593ae15c779385d37d4cce. The legacy file is reference material and was not executed.

## Direct source and integration
Actual original statements (not reconstructed v:make tables) form the native application constructor. Reused original code includes gpt, f1, f2, bar, topic, vers, set, new, scr, inf2, chat, c_fr, c_scr, c_input, c_box, c_b_send, c_b_more, c_options, Welcome and Settings. Original addset, addchat and MessageOut / Name construction statements are also retained. The existing validated request, state, consent, settings, rendering, keyboard and lifecycle services operate on the actual resulting Instances. No new service or dependency is added.

| Original spans | Canonical code | Limited adaptations |
|---|---|---|
| L750–869 / L894–995 | UI/Layout.mountOriginalNative | Explicit owned slot; native direct construction, checked cleanup, current QA version, safe text, scroll viewport and tested responsive geometry. Original settings/click handlers that depend on legacy global policy state are not copied. |
| L21644–21669 | Same constructor | Actual Welcome construction; plain-text personalized data rather than untrusted RichText. |
| L2313–2332 | Same constructor | Original SettingsPage / Settings construction; current responsive header retained. |
| L2999–3009 / L3051–3060 | UI/SettingsView.addset | Actual category and Inside construction; existing larger supported tap header, validated settings tree and search/expansion. |
| L14070–14099 / L14120–14132 / L14141–14154 | History/HistoryView.addchat | Actual tab, title, More, Options; stable ChatID, bounded rows and original controls wired to safe select, rename, pin and confirmed delete actions. |
| L1440–1458 | UI/View.renderMessages | Actual MessageOut and Name; validated Mega Update text/math/structured message body and plain-text role names. |

Exact source spans and retained line pairs are in architecture.json, originalSourceUpgrade. All 330/339 nonblank, noncomment source lines in those selected spans match the original (whitespace normalized); the remaining 9 are intentional supported-host or safe-rendering substitutions. This is not a percentage of behavioral equivalence, nor a claim that all original legacy functions were retained. The full original file has tightly coupled restricted host, policy, remote execution, file/network and other unsupported functions. Wholesale executable reuse would conflict with preserved security and authorized native hosting. The complete legacy file and its signed UI policy lifecycle remain unchanged; no legacy grant or access is provided. In particular, the direct source subset is not the complete original monolith: the existing validated Mega Update services supply the functional request lifecycle, memory review, settings, rendering, permissions and cleanup. Original legacy data APIs / context menu variants and privileged interactions are not imported. No new host capabilities or external providers.

## Distribution
The primary native application constructor is placed once at the head of the generated single file, before the existing static internal service registry. The same source is used in modular verification; no separate ModuleScripts are needed for installation. Only four native UI application modules are modified (Layout, View, SettingsView, HistoryView); other 72 module bodies and all 193 dependency edges remain unchanged. No separate build of the application architecture, no new milestone.
Install the reviewed complete Arcsen_QA.lua as a LocalScript directly under the approved native ExperienceSettings ScreenGui; see NATIVE_ENTRY_HOST.md. Existing automatic initialization and tester gate are unchanged. No require() or remote source execution is needed. Default Local Fixture only. Do not change the loadstring branch or production host. Physical Android acceptance remains pending.
