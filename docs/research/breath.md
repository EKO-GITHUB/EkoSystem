# Low breath warning

The breath bar gives no signal of its own when little air is left. EkoTools adds one sound and a flashing warning at 25% of the bar.

## What other addons do

- [RXPGuides](https://www.curseforge.com/wow/addons/rxpguides) listens for the breath timer, reads its progress at a fixed interval and compares it with a chosen share of the maximum. It repeats the raid warning sound with an error message and an optional screen flash.
- [EllesmereUI](https://www.curseforge.com/wow/addons/ellesmereui) replaces the native bar. It schedules a single timer from the remaining time and drain rate, then blinks the bar. It has no sound for this warning.

EkoTools keeps Blizzard’s bar, schedules one timer and plays one sound per drop below the mark. No addon code is included. If either addon is loaded, the settings footer suggests using only one warning.

## Client contract

The reviewed [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_MirrorTimer/Mainline/MirrorTimer.lua) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_MirrorTimer/Mainline/MirrorTimer.lua) handlers and the generated declarations are identical.

| Source | Use |
| --- | --- |
| `MIRROR_TIMER_START` | Timer name, value, maximum, scale, paused and label. A change between draining and refilling sends a new start. |
| `MIRROR_TIMER_PAUSE` | Timer name and paused state. The declaration is a number, so zero means running. |
| `MIRROR_TIMER_STOP` | Timer name. The bar is gone. |
| `GetMirrorTimerInfo(1..3)` | Active timers after a reload or loading screen. An unused slot is named `UNKNOWN`. |
| `GetMirrorTimerProgress("BREATH")` | Current value in milliseconds |

`BREATH` is the only accepted name. Fatigue and Feign Death share the events. The value moves by `scale` milliseconds per millisecond. A negative scale drains. Wait `(value - maximum/4) / -scale / 1000` seconds, then read the progress again. Wait again if the server moved it back above the mark. Use the timer’s own maximum, since racial traits and effects change how long a breath lasts.

A refill, pause, stop, death or world exit ends the visual. Play the sound again only after breath has been above 25% or the timer has stopped. Ignore restricted, missing or non-finite values. Never estimate a value the client withholds.

`PlaySound(SOUNDKIT.RAID_WARNING, "Master")` uses sound kit 8959 on both clients. The Master channel keeps it audible with sound effects turned down. A failed sound goes to Diagnostics and leaves the visual in place.

## Placement

`MirrorTimerContainer` holds the native bars. Players can move it in Edit Mode. Anchor the warning below it, or above it when its center is in the lower half of the screen. Only read its position. If the container is missing, forbidden or has no position, use the top center of the screen.

The warning is an ordinary EKO frame with no input, so it can appear in combat. In-game timing, volume and overlap with other bars have not been measured by the automated tests.
