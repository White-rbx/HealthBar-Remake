# Arcsen URL Connection — isolated prototype

Base: 825b7ad2dbebd0ee17bf06c2ff32d20b9737a753. RC.1.2.4 image-system work remains separate. No changes to Arcsen.lua, QA branch or public loadstring. Not a deployed Worker or Roblox implementation.

## Scope

Read-only public GitHub commit adapter for the fixed project repository and two approved branch names. A host-owned session manages default-off permission, cancellation, stale results, bounded response size, sanitized rows and connection states. The intended HTTP transport omits credentials and rejects redirects. User or model supplied arbitrary URLs are not supported. The UI consumes a snapshot, not executable code. Render all returned strings as literal text (not markup or instructions).

Example request descriptor:

```json
{"provider":"github","operation":"listCommits","branch":"arcsen-chat-settings-qa","page":1}
```

Host controls permission, calls refresh, and renders snapshot rows. Native UI integration must bind only declared fields; never allow a descriptor to grant itself permission. Do not serialize the session as an authorization token. Each owning chat should have its own session; cancel on destruction. Rate-limiting and authentication at a hosted gateway are still required before deployment. The candidate fetch adapter uses a ten-second abort deadline, maximum five pages and ten rows per page; no automatic polling.

## Verification

25/25 deterministic state, validation and URL construction checks passed against these functions in a JavaScript test harness using mock transport and abort controller. Run `node url-connection.test.mjs` (Node 20+) for a repeatable local check. The HTTP adapter itself remains untested; no claim of deployed Worker, Luau integration or real-device compatibility. Prior Cloudflare Browser Run example.com test was separate.

## Next integration gates

Finish RC.1.2.4 and owner UAT first. Review actual Native UI schema and add host-owned data binding without changing Core Prompt unnecessarily. Add provider-specific authorized read-only adapters (e.g. public video metadata), independent download confirmation, cancellation and resource caps. Explorer and camera require an explicitly authorized environment and privacy-preserving scope. No arbitrary code execution, unrestricted file access or safety bypass. No media downloading or YouTube playback implemented here.
