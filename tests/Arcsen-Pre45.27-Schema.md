# Arcsen Pre.45.27 response schema

The wire format is unchanged. Assistant prose may contain Markdown and LaTeX. A Native component uses one JSON object between `[[ARCSEN_NATIVE]]` and `[[/ARCSEN_NATIVE]]`. Generative UI and Native 3D use the existing `[[ARCSEN_UI:{…}]]` envelope and permission checks. The state marker stays before the response. Rendering a preview grants no execution permission.

## Native Math

Inline delimiters are `$…$` and `\(…\)`. Use `$$…$$` or `\[…\]` for display math. Keep LaTeX in prose, outside UI JSON except in fields already documented for math. Each expression is limited to 1,600 UTF-8 bytes, 224 tokens, 16 levels, and 48 matrix cells. A message-level pass considers up to 20 expressions within its 24,000-byte scan limit. The existing glyph paint budget still applies.

| Area | Supported syntax |
| --- | --- |
| Existing structures | Fractions, roots, grouped sub/superscripts, `\left…\right`, sum/product, integral families, limits, log/trig, Greek letters, named and escaped symbols |
| Extended symbols | `\aleph`, `\beth`, `\hbar`, `\ell`, `\emptyset`, `\varnothing`, `\propto`, `\perp`, `\parallel`, `\cong`, `\simeq`, `\prec`, `\succ`, `\preceq`, `\succeq`, `\supset`, `\supseteq`, `\not\equiv`, `\nexists` |
| Styles | `\mathrm`, `\mathbf`, `\mathit`, `\mathsf`, `\mathtt`, `\textbf`, `\textit`, `\textrm`, `\boldsymbol`, `\mathbb`, `\mathcal`, `\mathscr`, `\mathfrak`. Script alphabets rely on available Unicode font coverage. |
| Accents | `\hat`, `\widehat`, `\bar`, `\overline`, `\underline`, `\vec`, `\overrightarrow`, `\tilde`, `\widetilde`, `\dot`, `\ddot` |
| Annotations | `\underbrace`, `\overbrace`, `\overset`, `\underset`, `\boxed`, `\binom`, `\cancel` |
| Environments | `matrix`, `pmatrix`, `bmatrix`, `Bmatrix`, `vmatrix`, `Vmatrix`, `cases`, `aligned`, `align`, `align*` |

Examples passed to the production parser and box measurer include `\aleph_0` and `\mathbb{R}\setminus\mathbb{Q}`. The [math fixtures](arcsen-pre4521-math.luau) contain the long contour-integral example, matrices, cases, nested styles and bad commands. An unsupported expression retains its source. Adjacent valid expressions retain their rendering. Custom macros and packages are outside this subset.

## Markdown

Use ATX headings (one to six `#` markers), paragraph breaks, ordered and unordered lists, up to four indentation levels, one-line quote prefixes, thematic separators, and task boxes. Inline support includes bold, italic, combined emphasis, strike, literal inline code, Markdown escapes and links rendered as readable captions with HTTP(S) URLs. URLs in Markdown links are display text. HTML is escaped.

Use matching backtick or tilde fences of at least three characters. A longer fence can enclose a shorter fence. A short language ID such as `luau`, `python`, or `text` is optional. The optional title suffix is `{title="Example"}`. Fence bodies retain tabs, CRLF/LF and the newline before a closing fence for copying.

The parser implements a bounded subset of CommonMark. Reference links, Setext headings, Markdown tables, nested document containers and full delimiter pairing are outside the implemented subset. Use Native tables for structured tables. Formatting across an inline math boundary can fall back to plain prose. Unclosed fences are displayed as literal content for the remainder of the response. Legacy assistant RichText replies retain their existing rendering behavior. Turning Markdown off restores source text and keeps enabled independent renderers available.

## Code and Content Preview

The Native capability registry recognizes `code-block` as a top-level Native object. The Native envelope accepts up to 12 blocks, 16,384 bytes per JSON object and 64 nesting levels. Both fences and Native objects mount `ContentPreview`.

| Field | Requirement |
| --- | --- |
| `type` | Exactly `"code-block"` |
| `title` | Required, 1–100 UTF-8 bytes, nonblank, single line |
| `content` | Required, 0–12,000 UTF-8 bytes before JSON encoding, preserving whitespace and newlines. Only tabs and line breaks are accepted as controls. |
| `language` | Optional, 1–32 ASCII identifier bytes, allowing letters, digits, underscore, plus, hash, dot and hyphen. Unknown values have a readable fallback. |
| `highlight` | Optional boolean. `false` forces plain rendering for that descriptor. User preview settings can also turn highlighting off. |

```text
[[ARCSEN_NATIVE]]{"type":"code-block","title":"Example","language":"luau","content":"print(\"Hello, World!\")","highlight":true}[[/ARCSEN_NATIVE]]
[[ARCSEN_NATIVE]]{"type":"code-block","title":"Development Plan","language":"text","content":"1. Inspect\n2. Implement\n3. Test","highlight":false}[[/ARCSEN_NATIVE]]
```

Both examples pass the production extractor, validator and mocked renderer. They are registered in `NativeCapabilityExamples.preview`. Content that demonstrates Arcsen marker strings belongs in fences because the Native envelope rejects nested marker syntax.

| Capability | Behavior |
| --- | --- |
| Settings | Highlight on, line numbers off, wrap off, copy on, language on, collapse long content on, preferred height 300 px |
| Heights | 150, 200, 300, 400 px and Unlimited. Unlimited has a 768 px hard viewport ceiling. |
| Pages | One mounted page of up to 2,400 bytes and 48 logical lines. Low quality or constrained GUI budgets use 1,200 bytes and 24 lines. A long line may span pages without changing copied content. |
| Manual language | The block's language control accepts aliases such as `js`, `luau`, `text` and `auto`. The override is local to the mounted block. |
| Copy | Exact original body, independent of page, theme, wrapping or numbering. The device's text selection is available when direct clipboard access fails. |
| Permissions | Fences work with Native Markdown enabled. Native descriptors require New AI Response. Display never runs code, interprets content markers, or changes application permissions. |

## Syntax registry

Detection combines declared metadata, filename extension, bounded structural signals and confidence margins. A manual override takes priority. Declared `text` and Plain Text mode preserve literals. AI Specified mode uses recognized metadata. Auto Detect confirms or supersedes a hint when stronger source evidence exists, and otherwise uses recognized metadata or falls back to plain text. Reports and ambiguous snippets such as `print("Hello")` may stay plain.

| Coverage | Grammars |
| --- | --- |
| Priority fixtures for automatic detection | HTML, CSS, JavaScript, TypeScript, Lua, Luau, Python, Rust, C, C++, JSON, SQL, YAML, shell, PowerShell |
| Other declared grammars | C#, Java, Go, Kotlin, Swift, PHP, Ruby, XML, YAML, TOML, INI, shell, PowerShell, Markdown, LaTeX and plain text |
| Embedded lexical coverage | HTML switches to CSS in `style` elements and JavaScript in `script` elements. Quotes, multiline blocks, Lua long brackets, C-family directives, Rust raw strings/macros/lifetimes and syntax escapes have targeted rules. |
| Boundaries | Lexical highlighting only. Template interpolation, full language-specific quoting/interpolation, arbitrary nested script/style syntax and every configuration dialect are outside the scope. |
| Themes | Arcsen Default, VS Code Dark, VS Code Light, Monokai, Dracula, GitHub Dark. |
| Budgets | 3,200-byte detection sample, 65,536-byte lexical input ceiling, 8,192 spans per tokenization, one mount-local token cache. Preview RichText is escaped and oversized markup falls back to plaintext styling. |

## Diagnostic data

`GenerationTrace` retains a bounded local history and session-only structured Retry metadata. Display options are Simple, Standard and Developer. The JSON inspector displays confirmed one-based byte and Unicode code-point positions relative to the descriptor, not screen columns. The excerpt uses structural punctuation and masked values on the failing line. It intentionally redacts keys, strings, numbers and unquoted invalid text. Missing fields stay absent. Automatic recovery uses the same production validator and the user's existing one-to-five-attempt preference. Network, permission and unsupported execution failures remain outside JSON recovery.

API references used for this implementation include the [CommonMark specification](https://spec.commonmark.org/), [KaTeX command reference](https://katex.org/docs/supported), and Roblox documentation for [RichText](https://create.roblox.com/docs/ui/rich-text), [TextService](https://create.roblox.com/docs/reference/engine/classes/TextService), and [scrolling frames](https://create.roblox.com/docs/ui/scrolling-frames).

## Stabilization amendments (Pre.45.28)

- With Native Markdown enabled, mixed assistant replies may use Markdown headings and fences even when an older RichText or syntax flag is present. Paired bold, italic and strike tags and line-break tags in ordinary prose are normalized conservatively. Protected literal source and legacy RichText-only rendering remain available. Surrounding emphasis can span inline math atoms.
- Put supported fence titles on the opening line as `python {title="quadratic_plot.py"}` or use title-only metadata for detection. A title-like body line stays in the displayed and copied source. Untagged fences are valid. Preview text uses a 16–21 logical pixel monospace range before scaling.
- A stationary Native 3D terrain uses the existing `scene3d.graph.kind:"surface"` plus `camera.mode:"orbit"` and requested interaction flags. Camera input never requires object motions. The mountain and three-slider quadratic definitions are both complete production-validated examples.
- Structured diagnostics can include a safe exact unknown-field path, plus original failure, recovery failure and attempts. Unsupported math preserves source with a local diagnostic; it never requests JSON recovery.
