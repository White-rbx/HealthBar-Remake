# Arcsen Pre.7.3 QA review

Candidate `245eabf4b2c49a116c81b97ba14e536470ad586b`

This is a source inventory of 35 roadmap items. Line references identify related code only. The 176 requirements have not been individually accepted. Android, external providers and real media are pending.

## Candidate checks

- Luau compilation succeeded. The local Git blob matched the GitHub blob.
- 103 grouped mock UI assertions passed, including grouped results, paging, permission changes, a page of 50 missing endorsement flags, and preservation of drafts and attachments. Separate checks covered denied and malformed endorsement flags and preparing an AI draft. Playing state is a request, not evidence of audible playback.
- Simulated storage restored all five asset categories, favorites and playlist. Invalid versions and malformed data were protected. No actual Android file or Roblox JSON codec was tested.
- Web fixtures covered chat isolation, one-shot reset, URL allowlist and retrieval status, duplicate sources, HTTP 0, 429, quota, UTF-8 and action markers. No paid calls were made.

## Source inventory

Pre | ID | Area | Source | Scope or remaining check
---|---|---|---|---
1 | F1 | Branding | [L2136](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L2136) | Asset configured. Verify delivery.
1 | F2 | Nested settings | [L3754](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L3754) | Subcategory validation. Verify layout.
1 | F3 | Remove configurable limits | [L27798](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L27798) | Resource guard retained. Settings parity unverified.
1 | F4 | Think Harder | [L4863](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L4863) | Verify provider and retry behavior.
2 | F18 | Automatic illustration | [L7590](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L7590) | Renderer present. Automatic selection unverified.
2 | F19 | Native 3D | [L17492](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L17492) | Scene routing. Camera binding pending.
2 | F20 | No lazy rendering | [L6333](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L6333) | Related policy only. Full coverage unverified.
2 | F21 | Structured JSON | [L16587](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L16587) | Provider validation. Output schema parity pending.
2 | F22 | UI recovery | [L26073](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L26073) | Resolver present. Malformed-response UAT pending.
2 | F29 | Drawing | [L7768](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L7768) | Illustration canvas. Full drawing coverage unverified.
2 | F31 | Instructor | [L5327](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L5327) | Teaching instructions. Verify model adherence.
2 | F32 | Inline and user rendering | [L9942](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L9942) | Verify multiple icons with RichText.
3 | F26 | Notifications | [L15870](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L15870) | Test unread badge on Android.
3 | F27 | History limits | [L5768](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L5768) | Context budget present. Height and text limit parity unverified.
3 | F35 | Memory | [L30509](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L30509) | Authorization and blank panel retest pending.
4 | F23 | Mascot and Pet | [L1495](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L1495) | Verify animation, click, hold and sound.
4 | F24 | Custom frames | [L1598](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L1598) | Check frame order after reopening.
4 | F25 | Animation packs | [L30963](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L30963) | Verify selection and persistence.
5 | F28 | Medical simulations | Unconfirmed | Dedicated feature unconfirmed. Learning Lab physics does not cover this.
5 | F33 | 2D physics | [L32042](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L32042) | Pendulum, spring and wave. Verify controls and timing.
6 | F5 | Sandbox | [L4555](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L4555) | Existing restrictions retained. No security certification.
6 | F6 | URL connection | [L4824](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L4824) | Limited public page summary. General connections unconfirmed.
6 | F7 | Dynamic URL authorization | Unconfirmed | No general grant flow verified. Fixed allowlist only.
6 | F8 | Connection manager | Unconfirmed | Dedicated manager unconfirmed.
6 | F9 | Explorer | [L31960](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L31960) | Owned surfaces only.
6 | F10 | API registry | [L31943](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L31943) | Small native class registry.
6 | F11 | Instance icons | [L31944](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L31944) | Limited class mapping.
6 | F12 | Native explorer | [L34789](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L34789) | Read-only inspector for registered UI.
6 | F13 | Allow Cam | Unconfirmed | Scene camera is distinct from a camera permission. Unconfirmed.
6 | F14 | Cross-sandbox permission | Unconfirmed | Independent native scopes only. No bridge verified.
6 | F15 | Downloads | [L15544](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L15544) | Existing setting. No download test.
6 | F16 | Multimedia | [L32679](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L32679) | Mock browser and device tests. Live media pending.
6 | F17 | Danger Zone | [L34829](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L34829) | Reset includes the writable asset cache. Use disposable test data.
6 | F34 | Saved projects | [L32037](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L32037) | Session projects and descriptors only.
7 | F30 | Web search and URL context | [L4802](https://github.com/White-rbx/HealthBar-Remake/blob/245eabf4b2c49a116c81b97ba14e536470ad586b/Arcsen.lua#L4802) | Tavily and limited Gemini URL Context. No native Google Search. Live provider tests pending.

## One Android test session

1. Use disposable data. Check Discover, All, audio paging and preview. Confirm audio loads or a clear error appears. Online name search covers audio. Use an exact ID for online image, decal, font or video lookup.
2. Save one item per type. Inspect ExperienceSettings/Arcsen/cache/SavedAsset.json and reopen. Verify favorites, playlist, mute and loop. A session-only or unverified message is a failed persistence check.
3. Try Ask AI with an empty composer and with an existing draft. Only the first should insert a prompt. Nothing should be sent automatically. Select Instructor and send manually.
4. In an open chat, enable Live Web Search and select Search in My Input. With a private Tavily key test a public query, source links and automatic return to Off. Auto stays per chat. Check another chat remains Off.
5. With Gemini and Search selected, submit https://ai.google.dev/gemini-api/docs alone. Expect a summary with the exact source or an explicit retrieval error. Verify Off and permission revocation. Never include tokens or private URLs.
6. Recheck existing Android regressions including attachment thumbnails, HTTP 0 retry, long history, 3D camera, memory review and mascot interactions. Record failures separately.
