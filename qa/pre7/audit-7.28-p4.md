# Arcsen Pre.7.28-p4 · QA

Parent ffa73e9c6db62e0a6ae5efac39038aa01c20660b. Single-file runtime. No Loader or main changes.

- Missing-picture repair now preserves prose around a damaged named slot. Respect the configured recovery ceiling and stop early on repeated validation failures, cancellation, access loss or failed transport. The art guide documents numeric strokeWidth from 1 through 24.
- Chat style, colors, recovery and error detail use tap-to-expand help with drag guards. Check Search at layer 1, narrow Command input and the attachment overlay together on device.
- ArcsenSettings.json groups chat, appearance, Native rendering, personalization, audio and optional submitted API preferences. Local file access is required. Existing chat and audio formats remain available for compatibility. Model persistence now requires opt-in. Keys are excluded. Turning saving off rewrites both copies. Check any storage warning before closing because a failed write can leave an older copy. The backup mirrors the current saved preferences, not a version history.

## Local verification

Luau compilation passed. Existing suite reported 1,961 checks, including original offline and mock GUI checks. Run qa/pre7/test_release28_patch4.py from the repository root with Python 3 and Luau on PATH. Extra fixtures passed for named slot position, remaining attempts, early stops, seven stroke cases, 8,712 layout combinations and settings (in-memory storage, debounce, fallback, opt-out, read-only and future schema). Reused fixture suites are counted once.

## Pending

Test live multi-picture replies, provider errors and token use. Android should verify tap vs scroll, wrapped labels, keyboard and focus, layer order, actual local JSON round trips, restart after refusing or revoking API persistence, corrupt primary recovery and history reload. Retest the nine p3 cases. No release approval inferred.
