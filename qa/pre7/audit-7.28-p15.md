# Notification text brightness (p15)

Baseline 91aff27002010522e5865602f7d02fbafc099565. The original and p14 ding constructors are identical. Both create a black Body at ZIndex 2 with BackgroundTransparency 0.5, and a TextLabel at the default ZIndex 1. Under the owner's confirmed Global ZIndex behavior the background can overlay the text, dimming it.

p15 explicitly sets text.ZIndex = body.ZIndex + 1 and TextTransparency = 0. The requested RGB, rich text, border/stroke, background, timer, UIScale animation, duration, notification counts and Explorer are unchanged. No theme changes.

Offline: Luau compilation passed, 31 Python test scripts and two earlier Luau suites passed. 2,184 counted checks including 53 new notification constructor checks (default, green, amber, red, explicit black, timed and persistent notifications, exact color, layer ordering, transparency and unchanged tween/destroy behavior); existing 8,712 responsive cases passed. The new cases execute the real constructor using Roblox service doubles. No claim of actual rendering on Android. The owner should verify the toast brightness in the running ExperienceSettings UI and check notifications during overlapping panels.

QA only. No live API calls needed.
