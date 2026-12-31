# Explorer Game root and Service browsing

Parent 148a5446fc5d862bad9d3eb27fe2dfaf9f8b11af. Source reference: user's Roblox Instance Explorer (Lua).txt. Runtime remains Arcsen.lua.

On enabling Inspector and Authorized game objects, the user-only local view opens Workspace by default. Back from Workspace reaches Game. The list uses already-present supported public client services from game:GetChildren(), ordered using the reference service order, followed by selected extra public service types. It does not create services or fabricate instances. There are 23 supported service classes; availability depends on runtime. The model-sharing and edit predicates are unchanged. Local view Off restores the earlier tagged view.

Local view supports public content directories, including ReplicatedStorage, Lighting, StarterGui and other starter content. Players has public player identity rows only; no Player contents. Other services such as TextChatService are local metadata only. CoreGui, server-only directories, protected objects, script source, private player containers, chat contents, and unpublished hidden-tagged objects are excluded. No new user data transmission. The source's full unrestricted hierarchy is therefore partially supported rather than copied verbatim.

The existing two-column, scrolling layout uses the Game path, Back, blue selection, child counts and Copy Path. New curated ordinary metadata fields use the cached Mini-API-Dump; no live metadata download. Stale or moved navigation entries are revalidated on refresh. Roblox icon fallback assets remain runtime dependent.

Offline: Luau compilation passed. 30 Python scripts and two earlier Luau suites passed. 2,131 counted checks include 67 inline checks and 52 service/property metadata checks. Existing responsive sweep passed 8,712 cases. Tests cover opening Workspace then Back to Game, service ordering, navigating ReplicatedStorage and StarterGui, scrolling 23 service fixtures, local Player leaf rows, protected root exclusion, denied AI sharing/editing, and revocation.

Android UAT pending. Use an authorized experience: open @explorer after enabling world access; Back to Game; inspect the actually present services; enter ReplicatedStorage and a nested Model; enter StarterGui, inspect properties; test Player rows, scrolling, icon loading, expand/collapse and Copy Path. Verify the Local view switch and revocation. No live provider calls or actual device runtime claimed.
