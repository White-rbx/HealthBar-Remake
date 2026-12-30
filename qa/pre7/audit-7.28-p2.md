# Arcsen Pre.7.28-p2 — model-selected memory stability

Baseline: da960c451db0520dbe1ecd6244ec6f4712c9e476 (Pre.7.28-p1).
Android report: Global Memory Isolation #5 approximately 50/50 recall; #13, #14, #28 and #36–38 passed.
Scope: the existing private chat memory path only; no new executor, action, rendering, connectivity or public-chat capabilities.

## Changes

* Offer a compact memory tool contract on eligible text turns independent of positive user-message keywords. Only a complete, standalone model-generated call to the allowlisted local tool registry may trigger retrieval. No tool call or cross-tab quote prefetch occurs merely because the user types a matching word. Explicit local-only scope suppresses the tool and global-summary input.
* `memory.search`: bounded query over eligible TabChat user statements and titles. `memory.inspect`: up to three eligible excerpts for general prior-topic recall, optionally limited by a relative date. Model-selected terms use the existing local lexical matcher; this is not embedding search.
* The app-level JSON call protocol uses the existing provider text adapters; it is not provider SDK-native function calling. No new providers, models, or external retrieval services are introduced.
* Remove the legacy keyword-driven Send-again confirmation from active submission, and do not short-circuit eligible recall turns before AI has an opportunity to select the tool.
* Ask First previews the exact bounded excerpts, titles, dates and recipient model. Deny, Allow once, or explicitly Allow this chat (ephemeral destination+model grant). Revoke from Context and Token Usage. No grant is persisted. Switching tabs/models, cancellation, changed evidence, policy restrictions, Global/Session Memory OFF, revocation and excluded source tabs are guarded before transmission and after response. First draft destination can request memory, but drafts cannot be sources.
* One tool request and at most one follow-up inference; obey existing HTTP/inference limits. No automatic follow-up HTTP 503 retry for this purpose. Final answer is plain text, no recursive tool/action/UI invocation, and no evidence claims from the client alone. The model may still choose not to call the tool or generate an imperfect query.
* Context and Token Usage shows tool status and bounded quote delivery. The existing summary consent and source checks, personality/identity, and architecture remain unchanged.

## Verification

Local Luau compilation: PASS.
Full prior numbered offline checks: 1,731 PASS (including existing Portrait/Playground/Explorer coverage).
New memory runtime + synthetic provider adapter checks: 164 PASS.
New source integration assertions: 12 PASS.
Total numbered checks: 1,907 PASS. Existing unnumbered Playground and Explorer fixtures also passed.
The portrait fixture now extracts the actual tool-candidate predicate when exercising the response branch.
All network/provider responses and consent decisions in the new tests are simulated; no cloud model invocation, private user data, or Android runtime acceptance is claimed.

## Android UAT

1. Create a source chat with a synthetic project name, then open a new chat and ask “What was my project called?”; check that the model chooses retrieval and the local preview shows relevant evidence. Allow once.
2. Ask a paraphrase in Thai or another language. Check that a model-selected search works without saying “inspect” or “remember”.
3. Select Allow this chat. Ask a related question; confirm no repeated approval for that chat/model.
4. Deny or revoke. Confirm no cross-tab excerpts are shared without fresh authorization. Disable destination Global Memory, then source Global Memory/Session Memory, and ensure excluded evidence cannot appear.
5. A greeting, emoji, normal current-tab question, or drawing should not trigger memory lookup solely from words. Check ordinary responses and previous passed Native/HereChat/audio flows.
6. Cancel/switch chat or model while reviewing; approve only from the intended active chat. Confirm one bounded lookup, no repeated tool calls and clear failure if the provider is unavailable.
7. Review Settings > Context and Token Usage memory tool status; note actual provider/model and any errors.

Live provider selection behavior, approval panel appearance/touch behavior and Android UAT: pending. Prior successful Android cases are historical results, not a new runtime pass.
