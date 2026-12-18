# EkoTools

EkoTools depends only on EkoSystem. Each utility has its own Account and Character switch.

## Flight paths

Enable **Travel → Flight paths** in **/eko**. Hover over a reachable destination at a flight master for the estimated time. Blizzard handles the click and fare. A mouse-transparent bar shows time and progress after takeoff, with ground speed in yards per second when available.

- [Routes.lua](Routes.lua) resolves ordered stops, speed, local times, [InFlight data](../docs/research/flight-paths.md) and map distances.
- [Flights.lua](Flights.lua) observes map tooltips, selection, takeoff, landing and interruptions. It measures movement only during the trip and never saves coordinates.
- [FlightBar.lua](FlightBar.lua) renders the bar and manages the optional placement sample.

See the [design](../docs/DESIGN.md#flight-paths), [visual rules](../docs/DESIGN_LANGUAGE.md) and [tests](../tests/tools).
