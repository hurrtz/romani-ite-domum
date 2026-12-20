# Residents, homes and tools

The owner’s playtest of [Romani ite domum](../../../SPEC.md) found that a flag was visibly creating extra people for one heavy parcel. Builders and workshop leads could also appear at a new plot. Make the population finite. Finish these changes before continuing the [fair](../island-fair/tasks.md).

## Pace and new homes

- [x] Halve all three speeds without disturbing the clock, saves, sound, keyboard or racing. Verify continuous fractions and exact rates.
- [x] Give the three home sizes 4, 10 and 20 residents. Add a distinct middle home in four communities. Integrate the door, chimney, visible meals, snow, lamps and all construction phases.
- [x] Start with real homes on the map, including a way to settle bare ground. Keep each opening playable through to the light and give each resident a unique, stable identity. Inspect a home or the island census. Add the entire household on completion.

## Roads and flags

- [x] Store actual road links. Prevent a bend, long road, parallel road or building next door from adding an unwanted stop. Route along connected links only. Let the player select each endpoint and add a flag on a road.
- [x] Inspect and destroy any flag. Preview all the attached stretches and preserve neighbouring flags, buildings and unrelated roads. Return actual residents and pack mules to their homes and the Hall. Keep goods safe, make disconnected sites wait and allow reconnection.
- [x] Limit each flag to eight goods. Show every parcel waiting on the ground, the next crew coming to get it, and the difference between inbound and occupied places. Test simultaneous arrivals, empty approaches, paired cargo, two-way congestion and demolition.
- [x] Check isolated flags, winding paths, close parallel roads, a single link, a fork, disconnection and removal during a delivery. Exercise the pointer and save and resume during a return.

## Assignments

- [x] Plan staffing from idle people at connected homes. Reuse an idle qualified worker before drawing anyone new, preferring short routes. Require a specific, unreserved tool in the Hall before training a new specialist. Water drawers and carriers need no tool. Persist the trade and equipment for life.
- [x] Draw the walk from the home doorway to the Hall, collection at the counter, then the job, then the journey home. Show the tool in transit and at the workplace. Preserve identity, role, work and cargo through delays and reversals. Account for all workshop posts, builders including the first shoveller and guards.
- [x] Keep construction, production, military service, two-person crafts and hiring dependent on actual arrivals. End assignments on completion, allow the next order to recall a returning specialist after they reach home. Avoid reserving people for work blocked indefinitely on missing supplies. Let the player see the cause of a wait, remedy it or change priorities.
- [x] Select the number of people at each flag. Send real residents to the post. Let them stand between calls, gather, lift, carry together, set down and walk back. Require three carriers for a trunk, two for a heavy load and one for light goods. Coordinate pack mules. Never create an extra carrier merely to illustrate a heavy load.
- [x] Let the player see staffing on roads, the people and stores in the Hall and the home, destination, equipment and profession of a resident. Show specific remedies for missing tools or staff and link to tool production.

## Verification

- [x] Check scarce workers, unavailable tools, a queue for one specialist, nearby reuse, pausing, multi-worker priority, cancellation on each leg, removing a home, safe route edits and simultaneous handoffs. Cover food, equipment, in-flight reservations and idling.
- [x] Upgrade previous games, both shores in a race, chapter saves and interrupted trips. Reject invalid or duplicate assignments and prove deterministic continuation. Keep the player’s saves untouched.
- [x] Exercise the guide, campaign, bare shore, large trading town, military, all four communities and all five coasts. Measure live simulation time and frame cost. Inspect close-up walks, handoffs and tools from the game. Package, check and open the signed Mac build. Consolidate the rules and decisions into their owners.

**Checked · 2026-12-17.** Released the local Mac playtest `0.16.0` at `2a555f3`. All 163 scripts passed from a clean archive. The [large town](../../../game/tests/harbour_test.gd) ran for three game hours, made 11,910 deliveries, finished 56 ship orders and changed the road network 276 times. See [the final street checks](../streets/tasks.md) and [living island rules](../../../game/core/SPEC.md).
