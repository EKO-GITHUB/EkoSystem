# EkoTools

EkoTools depends only on EkoSystem. Each utility has its own Account and Character switch.

## NPC services

Enable **Dialogue → Auto-open NPC services** in **/eko** to open a single recognized service with no quests. Hold Shift to bypass it. A merchant visit still uses any separately enabled EkoMerchants selling preferences.

[Services.lua](Services.lua) listens for the first gossip page, checks it again after other listeners run and submits at most one ordinary selection. See the [API and addon comparisons](../docs/research/npc-services.md). [Settings.lua](Settings.lua) registers this switch independently of flight timing. Both start off.

## Flight paths

Enable **Travel → Flight paths** in **/eko**. Hover over a reachable destination at a flight master for the estimated time. Blizzard handles the click and fare. A mouse-transparent bar shows time and progress after takeoff, with ground speed in yards per second when available.

- [Routes.lua](Routes.lua) resolves ordered stops, speed, local times, [InFlight data](../docs/research/flight-paths.md) and map distances.
- [Flights.lua](Flights.lua) observes map tooltips, selection, takeoff, landing and interruptions. It resumes the bar after a UI reload on the same flight. It never saves coordinates or speed and learns times only from uninterrupted trips.
- [FlightBar.lua](FlightBar.lua) renders the bar and manages the optional placement sample.

See the [design](../docs/DESIGN.md#flight-paths), [visual rules](../docs/DESIGN_LANGUAGE.md) and [tests](../tests/tools).
