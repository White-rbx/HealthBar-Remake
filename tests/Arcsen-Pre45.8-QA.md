# Arcsen Pre.45.8 generation reliability

**Build** UIs 7.3.52-pre.45.8 on `arcsen-chat-settings-qa`. Baseline `718ba6d58ac3c71715b268556130a36951b3a535`.

## Mobile UAT findings

| Observation | Investigation |
|---|---|
| Dashboard appeared with cards, tabs, icons and sliders | Preserved in the production Native renderer and existing fixtures. Owner interaction testing remains pending. |
| Shape editor appeared with sliders, color, rotation and playback controls | Preserved in the production Native renderer and existing fixtures. Owner interaction and animation testing remain pending. |
| Thai Image by Layout request failed with “Can't convert to JSON” | The exact request is 322 UTF-8 bytes. Pre.45.7 cut its task summary after byte 177, partway through a Thai character. Its system prompt therefore contained invalid UTF-8 before `JSONEncode` and HTTP transport. The failure can be reproduced from that input and source independently of any generated response. |
| Advanced Camera showed `SCENE_CAMERA` | The original descriptor is unavailable. The exact failing field is unconfirmed. The validator now reports precise paths, supported types or bounds, and corrections. |
| Native 3D Binding showed `SCENE_NATIVE` | The original descriptor is unavailable. Proposed invalid states, directions, and property names are synthetic regression cases. |
| Spatial UI showed `SCENE_NATIVE` | The submitted request combined an anchored panel and fixed HUD. Pre.45.7 documented one panel with one placement. The provider's actual output and its exact validation error remain unknown. |

## Request construction and serialization

The task and editor previews now truncate on UTF-8 character boundaries. Conversation and attachment projection pass only the appropriate role, text, and supported attachment fields into provider adapters. Accepted Native history is replayed as serialized text. Scene descriptors, mounted instances, runtime state, and Retry records stay outside transport. The request validator rejects cycles, tables with metatables, functions, userdata, nonfinite numbers, malformed arrays, and invalid UTF-8. It checks the final provider body before invoking the Roblox encoder. Each inference encodes once and makes one transport attempt. The prior Gemini automatic server-error resend was removed.

Preflight allows 200 context messages, up to three attachment records per message, 16 MiB of binary media across the context, and 24 MiB of aggregate string data in the built payload. The final JSON walk is bounded to 24 levels and 12,000 values. An invalid payload or encoder error makes zero transport calls. Attachment and context budgets remain visible as local construction errors. The adapter distinguishes local construction, outbound serialization, HTTP transport, provider response decoding, marker extraction, descriptor validation, rendering, and History persistence. HTTP error bodies and request bodies stay out of the diagnostic export.

The mock transport tests use the actual chat context, attachment adapter, provider request builders and serialization guard. They check a dashboard-to-illustration follow-up in OpenAI, DeepSeek, Claude and Gemini formats. The tests replace Roblox's encoder and HTTP transport with local fixtures. They do not send provider requests.

## Structured diagnostics and Retry

These examples are synthetic.

| Code | Path | Expected | Received |
|---|---|---|---|
| `JSON_UTF8` | `$.systemInstruction.parts[1].text` | Valid UTF-8 text | String |
| `SCENE_CAMERA_INVALID_VALUE` | `scene3d.camera.speed` | Number from 1 to 40 | 50 |
| `SCENE_CAMERA_KEY_CONFLICT` | `scene3d.camera.keybinds.forward` | A distinct key including all defaults | String |
| `SCENE_NATIVE_BINDING_KIND` | `scene3d.native.bindings[2].state` | Declared number state | boolean state |
| `SCENE_NATIVE_ANCHOR` | `scene3d.native.anchor.object` | An existing local BasePart ID | String |

Numeric camera values can appear within a safe display range. Strings, arbitrary keys, IDs, provider error bodies, and unrelated message contents are excluded. A manual Retry appends the last safe marker, descriptor, or output-contract error for that user message to its system prompt. The next request retains its original route, capability intent, provider and sampling options. It instructs the model to treat the diagnostic as data and return a complete replacement. Feedback is session-local. Local transport and serialization errors stay local. Accepted response variants and chat history remain under the existing lifecycle rules.

## Prompt and spatial compatibility

The scene guide recommends the built-in Auto/Mobile/PC selector and default keys, places movement flags in `scene3d.interaction`, and advises omitting optional camera settings unless needed. It specifies one Native panel placement, integer state ranges, direction rules and one writer per physical property. The existing Native illustration marker, drawing primitives and geometry limits stay in use. The Core Prompt is 10,573 UTF-8 bytes, up 80 from Pre.45.7. The regular Generative guide stays unchanged. The standalone scene guides are 6,124 bytes with Native disabled and 14,182 bytes with Native enabled. Scene Native routing selects illustration and animation appendices only when requested, reducing routine duplication.

Anchor-only and HUD-only examples pass production validation and mocked mounting separately. Each scene still supports **one** `scene3d.native` panel and one placement. A combined anchor-plus-HUD request gives local guidance before calling a provider. Supporting multiple panels would require independent bridge subscriptions and ownership, explicit per-panel cleanup, and a scene-wide budget. Multiple spatial panels and perspective-mapped surfaces remain unavailable. Existing scene lazy loading, one-active-viewport policy, input ownership and script denial remain in force.

## Local inspection workflow

1. In **Beta Features (Pre.45.8)**, turn on **Generation Debug Mode**.
2. Optionally press **Capture Next Failed Descriptor Structure → Arm** before a manual attempt. This retains a single bounded outline of known paths and types when JSON can be decoded. It omits original values and raw descriptors.
3. After the failure, press **Copy Generation Diagnostics**. The local ring includes provider/model, route, guide, stage, elapsed time, truncation, Retry and available descriptor bytes. Turning off the mode clears the ring and the structure.
4. If a sanitized descriptor is already available, run the following command against a local file. The harness applies the production marker extraction and validators with fixture decoding. Supply `--descriptor-kind scene` for malformed detached scene JSON. Keep inputs with personal or private content local.

```sh
python tests/run-arcsen-pre44.py /path/to/luau --descriptor /path/to/sanitized.json
```

## Automated QA

| Suite | Passing assertions |
|---|---:|
| Legacy Native, Math and Generative regression suites | 156 |
| Workspace Pre.34–Pre.39 | 57 |
| Workspace controls, Welcome, History, Draft and Retry | 36 |
| Generative actions and obstacle fixture | 36 |
| Viewport, Native, prompt, diagnostics, transport and scroll | 283 |
| **Total** | **568** |

The 491 baseline assertions were rerun with 77 new checks. Whole-file Luau compilation and `git diff --check` passed. Exact Mobile UAT prompts A–E were exercised in routing/prompt assembly and with synthetic descriptors. The scene fixtures passed mocked mount and cleanup. No live provider requests were made. Real Mobile rendering and interactions, PC interaction, and the historical Ghosting symptom remain pending.

## Mobile UAT checklist

- A. Submit the exact Thai castle-at-sunset request in a fresh chat and again after the successful dashboard. Verify the illustration and gradient render. Copy local diagnostics if it fails.
- B. Open the castle courtyard. Test Move, Look, vertical controls, boost, zoom, Reset View and switching Auto/Mobile/PC. Confirm the live Roblox character and camera stay independent.
- C. Open the cube calculator. Check the narrow-screen panel fallback, then set side length 2 and verify area 24 and volume 8. Change color and FOV, reset, then close and reopen.
- D. Open the computer room with the anchored monitor panel and world labels. Test color selection while moving the scene camera.
- E. Test the fixed camera information HUD as a separate scene.
- Retry. Use the Retry control after a failed AI output. Check that the same user turn remains and there is exactly one successful History entry.
- Regression. Recheck the dashboard and shape editor controls, Welcome after reopening, and existing History. Ghosting Debug Mode remains available for scroll traces.
