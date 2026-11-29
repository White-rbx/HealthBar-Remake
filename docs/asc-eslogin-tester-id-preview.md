# ESLogin mobile UI preview

## Standalone setup

1. Open an owner-authorized QA experience. In Explorer, add a **LocalScript** under **StarterPlayer → StarterPlayerScripts**.
2. Paste the entire contents of [sandbox/ESLogin.lua](../sandbox/ESLogin.lua) into that LocalScript. This is the only script the UI preview needs.
3. Publish the QA experience privately and join it in the Roblox mobile app as Roblox UserId `8728964745`. The script opens ESLogin automatically in that player's `PlayerGui`.

The standalone path uses Roblox client UI services. It needs no HTTP setting, backend session, Sandbox host, companion ModuleScript, remotes, or ServerScriptService. If you use an existing test experience, run this in isolation from other ESLogin and Loader scripts.

## Mobile checks

1. Confirm the original Welcome layout, read-only Username and Password fields, and **TESTER PREVIEW** label.
2. Tap **Login** and the **Open Sign In** link. Both should leave the preview open and indicate that pairing and sign-in are disabled. The pairing field stays empty and Remember stays disabled.
3. Tap **X**. The GUI should disappear without opening ExperienceSettings Loader or Rejoiner. Rejoin the QA experience to reopen the preview.

The local tester ID is a UI display condition. The authenticated path still uses [ASCAccountLoaderPreview.lua](../sandbox/ASCAccountLoaderPreview.lua) with an authorized HTTPS host. The same `ESLogin.lua` source serves as a ModuleScript for that path. The older tester entrypoints also work with a sibling ModuleScript named `ESLogin` if you already have that layout.

The [Luau regression tests](../sandbox/ban-v2-native-luau.test.mjs) exercise the original UI with mocked Roblox services. Record mobile acceptance separately.
