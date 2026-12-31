# Arcsen Pre.7.28-p10 Tool Mentions

QA parent 7344f821da043e590038da35db31e390905845e0. Arcsen.lua remains the only runtime file.

In a private chat, type @ and tap a suggestion. Selection fills the composer. Press Send to run one tool. HereChat and message edits bypass mention dispatch. The prefix is consumed for the initial turn. Retry does not silently grant new search or memory access.

| Try | Expected behavior |
|---|---|
| @search Dream channel. | One public web query when permitted. Check the next turn retains the original tab mode. |
| @image Arctic wolf | Use the existing photo path subject to available sources and renderer. |
| @draw Draw a fox | Request an illustration. |
| @native Create a calculator | Request Native UI. |
| @3d Solar system | Request a supported 3D scene. |
| @memory What is my project? | Check memory eligibility and existing quote-sharing approval. Test denial too. |
| @history project | Filter Chat History locally. |
| @music Jazz | Open the music browser with a query. |
| @explorer | Open the authorized Explorer. |
| @help | List tools and commands. |

## Offline verification

Luau compilation passed. All 30 Python test scripts in qa/pre7 and the two earlier Luau suites passed. 2,037 counted checks include 45 new mention checks. The separate existing responsive sweep covered 8,712 cases. The new tests exercise extracted Luau with service and GUI doubles. Filtering @ to @se previously left stale suggestions visible and is covered by the test.

## Pending

Live provider and image results, real consent UI, Roblox rendering, Android keyboard, scrolling, touch selection and split-screen scaling need on-device verification. Test permission changes between selecting a tool and pressing Send. Check ordinary messages, email addresses and HereChat. No production release.
