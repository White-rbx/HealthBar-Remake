# Arcsen Pre.7.27 QA

Baseline 39426d304d93673bc4bd3fc3927265847f6c703a on arcsen-chat-settings-qa. The Android results of 28 passes and three failures belong to Pre.7.26. The following inventory compares the original 35 roadmap items to source. Presence does not imply runtime acceptance.

| IDs | Source coverage and remaining checks |
|---|---|
| 01–04 | Branding, SettingsIndex, attachment safety caps, ThinkingPreference. Check toggle persistence and settings ordering on mobile. |
| 05–08 | Sandbox settings, URL permission and WebTurn confirmation, connection review and reset. Recheck revocation during requests. |
| 09–12 | Scoped Explorer, class icons, Engine Docs and a subset of dump properties. Only permitted selections and supported edits with review. Full engine registry coverage outstanding. |
| 13–17 | Allow Cam, file permission, playlist, loudness history and Danger Zone review/reset. No general cross-sandbox bridge verified for 14. Full red theme and double-confirm activation for 17 unverified. No new privileges. |
| 18–22 | Image by Layout, scene3d, NoLazyRender for static 3D, Native parser and targeted single-block repair. New response scheduling occurs after reception. Multiple malformed blocks still require manual intervention. |
| 23–25 | CharacterArt, custom animation editor and packs. Retest live visibility, animation and saved preferences on device. |
| 26–27 | Unread counts and paged history. Pagination alone does not establish minimum retention or all display limits. |
| 28–30 | No dedicated synthetic ECG workflow identified. Declarative illustration graphics and provider search/URL paths exist. No separate unrestricted drawing API. |
| 31–35 | Instructor, formatted messages, pendulum/spring/wave lab, LearningProjects snapshots and TabMemory. General project restoration beyond lab snapshots remains unverified. |
| Later safety controls | Keep privacy exclusions, per-chat switches, session-only approvals and read-only restrictions. |

## Device and provider checks still required

1. In A say “My project is called Juniper”. In B ask “What is my project called?” with web off. On a local hit tap Send again within 15 seconds to share once. Verify a changed query or changed source requires new approval. Try “Inspect my other chats”. Disable Global Memory in A and repeat with fresh chats and a unique fact absent from saved summaries.
2. Toggle Mascot on the welcome screen. Toggle Pet during a reply and after completion. Check hide, restore without duplicate slots, animation off and reopen with storage available.
3. Try “Draw three separate pictures of fruits with captions and a bar chart”. Verify three independent picture panels in one response. Test two animated images, individual controls, fast tab switching, rotation and scale. Check partial responses preserve valid blocks. Provider output length and instruction following remain variable.
4. Check Prompt Breakdown for session HTTP counters. Use normal traffic only. Three consecutive 502/503/504 results for a provider/model start a 15 second cooldown, increasing to 120 seconds for repeated failures. The turn cap of eight HTTP attempts includes guide calls, up to five recovery attempts and at most one network retry. Title requests and summary chunks have separate limits. No automatic provider or key change. Client counts do not measure billing.
5. Rerun the full previous checklist, especially HereChat scroll, disabled session memory, animation, URL consent, stop and recovery. Live Gemini and Android acceptance pending.
