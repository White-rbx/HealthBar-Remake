# Arcsen — Pre.3.3–3.5 local UI development QA

Branch: `arcsen-chat-settings-qa`. Base Pre.3.2 `cce2d80569fb85b36146d4809516319bb1c03a9f`.
Source-only checkpoints; consolidated Android UAT remains pending.

| Version | Commit | Blob | New extracted assertions |
|---|---|---|---|
| 3.3 | 36e0fbfb1f3db277189c82b7681e94c0927563cd | a4e39bf339268318c73c0221c030197aa92f1488 | 33/33 |
| 3.4 | adc3a509a65fcfa31eee92ae1fa26f67de1a3383 | 0b2a6e74f08e74bf0c7ef127573150871deccd70 | 32/32 |
| 3.5 | 03fff9c6f3b8f6dcb9ec2a488e42b25c5d7a1f93 | 521733ead883cd19b042d38509059c033e73f02d | 28/28 |

## 3.3 — F26 partial
Session-local counters keyed by stable ChatID, badge up to 99+, existing HereChat message notification path, clear selected tab on actual read and clear deleted chat. Existing global counter remains compatible; closed-window display takes max(legacy global, tab sum), not addition (paths may overlap). This avoids obvious duplicate counting but is not a verified exact aggregation of all independent legacy/system events. Deduplication suppresses repeated adjacent notifications for the same message identity. Counts are session-local, not persisted. Badge reserves title width only while visible.

## 3.4 — H27-07/10/11 partial
Recent/oldest activity, newest/oldest creation, name ascending/descending; All/Pinned/Unread/Generating filter choices via compact cycling controls and reset. Title search precedes per-group visibility paging. Initial 10 normal and up to 10 pinned matches; each click reveals up to 10 further matching entries from each group. Active tab stays reachable and can appear beyond the current page. HereChat remains in dedicated fixed position. Load More hides when exhausted or 1000-per-group visible cap is reached. Search/filter/sort changes reset to 10. This is visibility paging of existing GUI tabs, NOT true lazy Instance materialization or data retention; neither history storage nor provider context is altered. Search remains title-only on sidebar, existing settings search separate. Physical scroll anchoring, narrow layout and performance unverified.

## 3.5 — F26-05 partial
One owned UIGradient and tween per visible busy tab, based on existing local per-chat Busy state, no provider request changes. Proposed 1.5-second left-to-right neutral/cyan gradient, repeat while visible and busy. Existing title gradients are not overwritten. One monitor while window is open, poll 0.25s; clean up on idle, hide, close, destruction or teardown; filter refreshes on busy set changes. Existing unread state untouched. Theme/mobile appearance and real completion/cancellation transitions require runtime acceptance.

## Evidence and limits
93 new isolated Lua 5.4 assertions passed (33+32+28), including mocked GUI/tween lifecycle, no physical UI execution or full Luau compilation. Each source commit was read back and matched exactly; reversing exact edits reproduced previous source. No changes to Loader, executor integration, provider access, transport, authorization, file access, game inspection, topbar component implementation or public release. HTTP 0/Pending Loop/attachment thumbnails remain open. Earlier 130 assertions are historical checkpoint results, not re-executed in this cycle. Remaining feature/requirement acceptance, including true lazy Instance loading, creation date labels, exact combined notification aggregation, retention and memory, Pre.4–7, remain incomplete or pending.