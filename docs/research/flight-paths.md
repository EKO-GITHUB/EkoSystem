# Flight times at the flight master

Reviewed 17 December 2026 for Forever 1.60.1 and Retail 12.1.7. The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_APIDocumentationGenerated/TaxiMapDocumentation.lua) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_APIDocumentationGenerated/TaxiMapDocumentation.lua) declarations expose flight points and map positions. Neither gives the travel time. A player deciding whether to take a flight needs an estimate even on a new character.

## What other addons do

| Addon | How it gets a time | What matters for EkoTools |
| --- | --- | --- |
| [InFlight](https://www.curseforge.com/wow/addons/inflight-taxi-timer) | Ships player measurements, [combines known segments](https://github.com/LudiusMaximus/InFlight/blob/38c6a71a612f9dc0b0fa756f985bc518f21d36e4/InFlight.lua#L599-L658) and times flights it hasn't seen. | Use recorded times on the first visit and let a completed trip improve the next estimate. |
| [TaxiTimer](https://github.com/Vladinator/wow-addon-taxitimer/blob/master/core.lua) | Uses path geometry, speed and stops. It can update the prediction as speed changes. | Map distances can fill gaps. Straight segments miss the turns made by the mount. |
| [ForeverFlightPath](https://www.curseforge.com/wow/addons/foreverflightpath) | Starts with Classic records, keeps separate speeds and offers guild sharing. | Distinguish the [Frequent Flier](https://foreverdb.net/spell/1225490) bonus. Keep personal observations local. |
| [FlightRecorder](https://www.curseforge.com/wow/addons/flightrecorder) | Learns the ordered sequence of stops, excluding interrupted trips. | A direct trip and a detour between the same two endpoints can take different times. Never learn a shortened trip as the full route. |

These are source and project-page findings. They do not measure prediction error in either client.

## Reloading during a flight

The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_APIDocumentationGenerated/SystemDocumentation.lua) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_APIDocumentationGenerated/SystemDocumentation.lua) declarations give `PLAYER_ENTERING_WORLD` two flags. Blizzard checks for a UI reload with `not isInitialLogin and isReloadingUi` in [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_Gamepad/Core.lua#L88-L89) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_Gamepad/Core.lua#L101-L102). Both stopwatch implementations save settings on `PLAYER_LOGOUT` ([Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua#L614-L622), [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua#L614-L622)).

Neither shutdown event identifies a reload or guarantees a particular order. The [reload tests](../../tests/tools/flight_reload.lua) cover both orders and a logout without a preceding world exit. EkoTools uses `GetServerTime` to count seconds across the reload, then checks `UnitOnTaxi("player")` before showing the bar. Loading can hide part of a trip, so only uninterrupted journeys update local estimates.

## Included records

The [import tool](../../tools/import_timings.py) reads positive integer seconds by faction, origin and destination from [InFlight's data](https://github.com/LudiusMaximus/InFlight/blob/38c6a71a612f9dc0b0fa756f985bc518f21d36e4/Defaults.lua). It ignores names, NPC dialogue routes, preferences and executable code. The [MIT notice](https://github.com/LudiusMaximus/InFlight/blob/38c6a71a612f9dc0b0fa756f985bc518f21d36e4/LICENSE) travels in [Timings.lua](../../EkoTools/Timings.lua). The notice applies to this imported data. EkoSystem has no release license yet.

| Client | Alliance | Horde | Shared | Total |
| --- | ---: | ---: | ---: | ---: |
| Forever | 449 | 478 | 0 | 927 |
| Retail | 7,991 | 7,955 | 2,195 | 18,141 |

Each entry covers one direction in one faction group. The counts include multi-stop journeys. For Forever, the importer starts with Classic Era entries and replaces a pair when a Forever measurement exists. Retail uses the post-Cataclysm table and its faction-independent group. Fourteen faction records overlap shared records. Their values differ by at most one second. Prefer the player's faction when both match.

For example, Alliance node 2 to node 6 takes 259 seconds in the Forever data and 216 seconds in Retail. The opposite direction has its own entry. An endpoint pair cannot identify which intermediate stops the player has unlocked. A speed bonus, altered path or older observation can also affect the estimate. The [route tests](../../tests/tools/community.lua) exercise every imported pair, including the boosted Forever estimates.

## Reproduce the import

Run `py tools/import_timings.py` from the repository root to verify the generated file against the pinned source and license. Use `--source PATH` for a directory containing those two original files with unchanged bytes. The importer checks both SHA-256 hashes before writing anything. Neither game client downloads data.

For an update, review the revision, data layout and license, update the source hashes, then run with `--write`. Inspect the faction counts, differences and sample trips before updating the expected digest in [the offline test](../../tests/test_timings.py). Run `py tools/package.py`, `py tests/test_timings.py` and the [Lua suite](../VERIFY.md#lua-tests) against the release. The offline checks verify the data and license in the actual ZIP.
