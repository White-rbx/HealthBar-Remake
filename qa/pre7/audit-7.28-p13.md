# Explorer p13 QA

Parent 3b30db457f65b59a03d74cd23f8ca6874d487156. The uploaded example lists direct Workspace children. The p12 Explorer required an ArcsenInspectable tag on every supported object and ancestor, which explains a blank tagged view in an untagged test world.

For an authorized experience, enable Inspector and authorized game objects in Native Permissions, then open @explorer and tap Local view. This explicit, panel-local choice opens Workspace and also displays untagged client-visible folders, models, terrain, parts and the existing supported world classes. No expansion to other services or protected data. The user can copy a selected path. Local visibility alone never qualifies an instance for Draft for AI or property edits. Turning off Local view or revoking world access clears local-only navigation. Show Hidden still controls invisible objects. Untagged ArcsenHidden objects stay excluded.

The two-column view uses separate scrolling panes, a Back button, a current path, class icons, child counts and blue selection. Twelve rows are reused during continuous scrolling. Draft for AI remains limited to five eligible rows. Expanded Global ZIndex layering is restored on collapse.

Offline Luau compilation, 30 Python test scripts and both earlier Luau suites passed. 2,061 checks include 49 inline checks. The existing layout sweep covers 8,712 scenarios. New fixtures exercise a tag-free Workspace, selection, scrolling beyond five rows, nested navigation and denial of AI sharing and editing for local-only objects.

Pending Android UAT: compare tagged and local views, scroll with keyboard and split screen, inspect nested models, verify icons, expand/collapse, copy a path, revoke access. Real device textures, clipboard, touch and performance are unverified. No provider calls tested.
