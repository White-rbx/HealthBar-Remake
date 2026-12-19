# Arcsen Pre.6.5 — native music session and calculator refinement

Source commit: `0537ad9cfda46289ac9ef46b0ef21244873e0969`  
Source blob: `d430ed6142acc251e411992fd6699ce83ed2c20c`  
Baseline: Pre.6.4, `6a57833241980d4978b36a41821f755c8a29a5bc`

## Implementation

- Native sound ownership is session scoped, not tied to a Music view. Window hide/reopen and same-chat redraw retain the same manually started Sound and playback position.
- UI heartbeat disconnects when hidden, including the Settings slide, and reconnects when the visible audio view returns. Reopening the existing Music command focuses its existing card rather than restarting playback.
- Stop, explicit inline Music close, chat switch, permission revocation, confirmed reset, policy restriction and Arcsen chat teardown release the native Sound. No automatic start or duplicate sound.
- Native Sound.Looped is user-controlled and defaults off. Loop, volume and speed are shared across Music views in the session.
- Exact numeric input for volume (0–50%, preserving prior upper limit) and speed (0.5–2x); Apply or Enter validates both before changing values. Existing quick controls remain.
- 30 thin centered loudness bars, 76-unit meter, nonlinear gain sqrt(loudness / 500), sampled at about 12.5 Hz only while visible. This is actual native PlaybackLoudness history, not a frequency spectrum or fabricated waveform.
- Playback time converts at 60 seconds to m:ss, e.g. 1:05 / 2:15.
- Calculator Delete key uses ASCII Del and retains existing deletion logic.
- Existing Command menus, local command parser, provider path, playlist and permission model, Topbar, and scoped stacking are preserved. No new network downloads, asset lookup, loader or execution mechanism.

## Verification

| Executed suite | Assertions |
|---|---:|
| Current extracted inline command and background music UI | 314 |
| Current extracted Learning Lab/image preview UI | 51 |
| Current extracted Settings audio/permissions UI | 129 |
| Preserved bounded arithmetic fixtures | 85 |
| Preserved project and native audio model fixtures | 189 |
| Preserved character, audio, UI and education regression fixtures | 921 |
| Total | 1689 |

494 assertions execute the current extracted source; 1195 assertions rerun preserved fixtures. 15 source checks pass separately. GitHub readback matched candidate and blob SHA.

Tests use Lua 5.4 extracted-source and mocked Roblox signals/Instances, not full Luau compilation or physical device acceptance.

## Android UAT — pending

- Start permitted audio, hide main Arcsen window, reopen: verify sound, position and controls continue without duplicate playback.
- Play sound while hidden; verify waveform does not update until visible and audio still plays during same-chat redraw.
- Toggle Loop ON/OFF and confirm actual end-of-track behavior.
- Apply decimal volume and speed; verify out-of-range/invalid input leaves the previous values unchanged.
- Test thin loudness bars and stronger visible response with quiet and silent audio, at multiple UIScales.
- Check time 59.9s → 1:00, duration over a minute, seek, pause and resume.
- Stop, close Music card, switch chat, revoke Audio, reset, or destroy Arcsen; confirm sound stops and no duplicate native player remains.
- Verify ASCII Del removes the last character; existing calculator math behavior remains.

The prior physical stacking and attachment/HTTP issues are not declared resolved by this implementation.
