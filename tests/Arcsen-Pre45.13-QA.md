# Pre.45.13 — Native colors

Native panel leaves now include color-swatch, gradient-swatch and color-picker. A picker accepts HEX or comma-separated RGB and exposes explicit Copy HEX / Copy RGB actions. When clipboard writing is unavailable, the value is displayed for manual copying. Color state is local to a panel and can drive swatches and existing rectangular illustration fills. Table cells accept a strict color object with readable HEX. Interactive table search, sort and filter operate on that HEX.

The Native guide covers the accepted fields and a complete color panel. The Core Prompt adds selection guidance. Appearance and clipboard controls need Mobile and PC UAT. Validate color contrast in narrow table cells and confirm invalid input keeps the prior value.

The production Native parser, validator and mocked renderer were run against the full example. Added tests cover input conversion, shared state, invalid channels, invalid gradient stops, table color cells, clipboard fallback and routing.
