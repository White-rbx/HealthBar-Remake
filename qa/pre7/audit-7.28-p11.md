# Explorer on Pre.7.28-p11

QA parent 3fc787ea0f68b6cfb2a07921de1674c275b46851. The runtime remains Arcsen.lua.

The previous game view scanned a global tag list. The new view enumerates direct children of the open parent and applies the existing service, class, ancestor and Inspector checks. Untagged objects remain excluded. A single tap previews, two taps within 450 ms open, and In opens the preview. Hold selects a path. Empty levels explain the permission or visibility condition.

Show Hidden Instances starts off. It includes otherwise eligible objects tagged ArcsenHidden, invisible generated GUI objects and fully transparent authorized parts. This is a view option only. The host must still publish each supported game object and all intervening objects with ArcsenInspectable. No protected or unreplicated objects are retrieved.

Class icons prefer Studio metadata when supported, otherwise the local Roblox atlas. A delayed alternate atlas path is guarded against stale rows. The first two class letters remain visible if the client cannot load the icon.

## Offline

Luau compilation and 30 Python scripts plus two earlier Luau suites passed. 2,049 counted checks including 37 inline checks, plus the existing 8,712 layout cases. Doubles cover nested navigation, visibility rules, untagged exclusion, pagination and delayed icon assignment. These do not establish Android texture availability or reproduce the device failure conclusively.

## Android UAT pending

1. In a controlled experience enable Inspector and authorized game objects. Use a published Model containing a published Folder and Part. Check both Settings and @explorer.
2. Preview, enter with In and double tap, go Out, then hold to select. Check both inline and expanded views.
3. Verify a fully transparent published part appears only with Show Hidden Instances. Verify an unpublished sibling stays absent.
4. With six or more children, page and refresh rapidly. Check Workspace, Model, Folder and Part icons. Record whether full icons or only class letters appear.
5. Revoke Inspector and verify stale selections cannot open or edit. Confirm property changes still require approval.

Live provider tests were not run. No model or provider changes.
