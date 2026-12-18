# Island simulation — Design

## Space

`grid.gd` maps signed offsets from the Hall to row-major keys on a 117 × 117 square. Land is inset from the perimeter so neighbor offsets cannot wrap. The renderer and simulation share `elevation` and the projection pair. A cell is land when its center is at least 0.36 above the waterline.

**Decision · 2026-12-17.** Widen the [grid](grid.gd) in both directions once. The wider stride keeps the same neighbour arithmetic for an active town, a visiting camera and a second simulation. Only dry plots occupy settlement dictionaries. Preserve the seed key for every coordinate in the original square and give the rest a disjoint range, so enlarging the map leaves the old species, tree roots, animal ranges and expedition draws intact. [Convert](../storage/old_grid.gd) older addresses at load.

**Decision · 2026-12-17.** Fix the Hall, cell keys and landing for all three radii. On large islands ease the last ridges down before the grid margin and leave water east of the inlet. Use a separate deterministic sample per cell to thin or enrich a seed, preserving ordinary terrain and the guaranteed village ring. Duplicate the [choices](island_options.gd) into each race participant. The [island checks](island_options_test.gd) cover monotonic resource counts and restarting from an empty Hall. The [races](harbour_race_test.gd) run the other town all the way to a lit beacon.

**Decision · 2026-12-17.** Keep the [island clock](calendar.gd) in game time. One second lasts ten steps, one day lasts 150 seconds and the four seasons take two days each. Use the same calendar for dusk, dawn and the days recorded in the council and treasury.

**Decision · 2026-12-17.** Count residents and households separately in [the catalog](catalog.gd). The founding meal clock of a cottage remains a single deadline. Larger homes have one deadline per family. Reuse those clocks for food requests, porch activity, smoke, the speed reward and the food supply report. The [courtyard check](../view/courtyard_test.gd) follows two different meals through the same door.

## Routing

**Decision · 2026-12-17.** A pier is part of the workplace. Include street flag, entry, short stay indoors, walk around the building and planks to the station in the last fractional edge of [resident travel](residents.gd). Reverse the same edge on recall. The [survey](berths.gd) uses the seed, region, radius and ordered list of coastal berths. Share it with the scene and keep only the eight most recent layouts, without a reference to resident or settlement records. [Check](../view/jetty_test.gd) multiple islands, each approach, recall on the planks and return after a save.

Use breadth-first search for terrain walks and connectivity. `path` accepts a destination or a set of goals. Only the endpoints may be outside the supplied walkable set. When routing a trip, every transition into or out of a building requires a road at the other end. This also applies to the Hall. A missing path is an empty array, while a zero-length journey contains its single endpoint.

**Decision · 2026-12-17.** Dijkstra selects routes by travel time even on dirt. The eight [street directions](grid.gd) have unequal lengths in the world. Level edge weights are 10, 8 or 6 depending on the number of paved ends. Multiply by √2 and round to whole ticks for plot diagonals, which run horizontally or vertically in projection. Reject a crossing halfway between plots or across a missing corner of the island. Exercise [both new axes](../view/avenues_test.gd) through planning, paving, resident travel and dismantling. Choose the nearest eligible source by the same sum. Queues affect handoff time. Cache the path and its base travel time together. An upgrade invalidates both. Carriers already in motion keep their routes and immediately gain the speed benefit.

## Topology

`village.gd` owns the mutable save dictionary `s`. `reindex` rebuilds the reachable road set, claims and open cells, forgets cached routes and advances a revision for presentation caches. Site placement and previews share validation. Rejected edits leave the board intact.

**Decision · 2026-12-17.** Store the direction from a site to its one [entrance](entrances.gd) in grid steps. Use that same choice for the inspector, previews, access, trips and the reach of a garrison. Count an adjacent flag as a door only in that direction. A lone flag at the chosen plot is sufficient for the short link. Two neighbours may share it. A click on a building during road construction means its entrance. Keep the plot free if a player takes the flag down. [Exercise all four facings](entrances_test.gd) with automatic and manual roads, destruction, rebuilding, the campaign and the neighbouring town.

## Construction

**Decision · 2026-12-16.** Give each design a [volume and complexity](blueprints.gd). Volume sets the shoveller's time and the size of the crew. Each additional fitting step adds work proportional to the volume being fitted. The same building takes the same time in every community. A well takes 3 seconds of levelling and 3 of assembly. A citadel takes 10 and 63 respectively. These are working seconds. Start levelling as deliveries arrive and stop the clock at the boundary if supplies are missing. Consume the materials when the structure is complete. [Checks](blueprints_test.gd) walk each design's clock, resume a paused site during a shortage and test a previous save.

**Decision · 2026-12-17.** [Field trips](village.gd) use the saved outward path for the return. Protect that path during construction and include active quarries. An [expedition](expedition.gd) starts at its post’s one flag, favours streets and clear land and tries a country trail if the first route fails or takes a large detour. Keep a closing road off a new itinerary and wait to remove a road in use. The [trail check](trails_test.gd) and [party check](expedition_test.gd) exercise those conflicts.

## Workshop staffing

**Decision · 2026-12-17.** Give each [resident](residents.gd) a persistent ID and one home. A [role](trades.gd) such as carpenter can belong to a worksite or a workshop. A person never changes profession to fill another skilled post. In each [hiring round](hiring.gd), choose an idle specialist by paved journey time and then ID. If none are available, allocate a free person and reserve a tool. Match the entire crew before making any reservations. During the walk to the Hall the tool stays on the shelf but nobody else can have it. Collect it at the counter over five ticks. Record the permanent qualification and take another route to the job. Cancellation reverses exactly the part of the last leg already walked. Only an uncollected tool becomes available again.

**Decision · 2026-12-17.** Construction and production use different equipment where a shared tool could stop the craft that replaces it. A carpenter uses a hammer and the striker uses a two-handed sledge. The clay digger uses a clay knife and the sand digger a scoop shovel. Save the levelling spades for surveyors. Also separate the hoop driver, coin die and oil pestle from the tools used to build their workshops. Exercise the [garden](../tests/harvest_test.gd) and [full district](../tests/workshop_town_test.gd) with no imported stock.

[Assignments](assignments.gd) store resident IDs in seat order, with one arrival bit per seat. No work starts until the roster is present. Release a team after a batch and let it get home before calling it back to the same job. A storekeeper watches a selected store while the stocking order lasts. Keep the instructor assigned between classes and release the trainee to the watch on graduation. Keep an allied volunteer as a visitor from another shore. Test [households and tool claims](residents_test.gd) and [priority, arrivals and homecoming](assignments_test.gd).

**Decision · 2026-12-17.** Remember specialists temporarily drawing water or carrying for an automatic flag, including people sent out earlier in the same round. Ask a borrowed carrier to return and wait for a water drawer to finish their bucket. Let the same person return before spending a scarce tool on a duplicate post. The [well and stonecutter check](borrowing_test.gd) keeps the second pickaxe free for a miner.

## Heavy loads

**Decision · 2026-12-17.** A [flag](posts.gd) owns up to three real residents. A [section](relay.gd) books a group for the duration of a lift. Derive their size from weight. Keep the group with the cargo until it is set down, then walk each member back to their own flag. Dispatch automatic crews in consignment order. Request the entire missing group at once to avoid stranding workers at different logs. Return borrowed specialists to their trade before issuing more tools. Pinned staffing takes precedence. [Pack mules](pack_trains.gd) come from the Hall and keep their tack and identity on their trips home. [Exercise](posts_test.gd) an understaffed flag, handovers, walking back and reducing the quota mid-shift.

**Decision · 2026-12-17.** Give the first pending crew on each route priority over additional helpers at a busy junction. Count demand once per street. Keep five people available before offering spare places on an automatic flag. This allows [simultaneous work](traffic_test.gd) without increasing any quota or breaking a manual order. After 175 quiet ticks release an automatic crew. Under five unallocated residents, shorten the wait to twelve ticks. Manual assignments keep their target unless a final delivery needs extra people before demolition.

## Cargo lifecycle

`economy.gd` extends the board with a 10 Hz clock. Advance movement, then work. Every fifth tick assign trips. Sample inventory every ten seconds and retain six minutes. Edge traffic decays once a second.

```mermaid
stateDiagram-v2
    Supplier --> Reserved: One unit ordered
    Reserved --> Carrying: Source pickup
    Carrying --> Waiting: Next flag
    Waiting --> Carrying: Next carrier picks up
    Carrying --> Delivered: Destination credited
```

Incoming demand counts both reserved and loaded consignments. Available stock excludes uncollected reservations. The route and last completed cell stay on a consignment. [Relay](relay.gd) owns the carrier's position, direction, time spent unloading, primary assignment and optional second assignment. The receiving flag sends a crew back to the previous stop. A building shares the adjacent crew and a mule works with a handler from its own flag. Oldest eligible freight gets the next turn.

**Decision · 2026-12-18.** Travel time still comes from [the edge weights](grid.gd): both paved ends, the slope and the longer diagonal plots. The walk no longer follows them edge by edge. A carrier used to cover each plot in its own time, so one paved plot on a dirt road made a crew run 1.67 times as fast for a moment, and every plot boundary discarded the rest of the step. `tempo` divides the time of a whole stretch by its length on the ground. [Relay](relay.gd) and `walk` then advance the same distance every tick and carry the remainder across plot boundaries. A resident stores the pace with the route when leaving, so a road that is paved halfway through the walk changes the next walk. The total time of a trip stays the sum of its edges. The [pace test](pace_test.gd) carries a sack over earth, a half-paved and a paved road with a diagonal bend and compares every step.

**Decision · 2026-12-17.** Reconstruct the [eight places](flag_store.gd) at each flag from waybills. Reserve a specific shelf when the crew accepts a delivery. Prefer a low one on the approach side. Try to keep the second pannier just above the first. Carry the reserved number through to the ground. Reassign only affected reservations when a road splits. The received item stays in its place until pickup, including the whole approach of the next crew. When only one place remains, check that filling it would leave an outlet. Follow the queues of full flags until finding a guaranteed pickup, a door or a stop with space. This keeps circular traffic moving without limiting a single busy flag to seven. The [capacity check](flag_store_test.gd) covers a race for place eight, a pair of panniers, the physical pickup, replay, a three-stop ring and removal under load.

**Decision · 2026-12-17.** For the [last delivery](doorstep_test.gd) append the final doorway to the crew's trip while keeping the street and badge unchanged. Account for each crossed edge. Advance the order through the final flag without a stop, reservation or release. The carrier, camera, sound and restore see the same extended path. Split an active section on the last street edge even during that final step. A mule must have one common destination for the two baskets on this trip.

**Decision · 2026-12-17.** Retain one receipt per carrier, including the time of handoff, the mode of transport and each parcel's order number, good, original workshop and final workplace. Save the kinds of buildings independently of plots that may close. Record when a new crew or mule joins the section. These fields travel with the badge and never participate in assigning goods, computing arrivals or totaling stock.

**Decision · 2026-12-16.** Derive the supply report on demand using the same supplier predicate, stock, reservations and recipes as dispatch. Avoid saving a second inventory that can diverge from carrier assignments. The [stock test](stock_test.gd) reconciles every category against physical totals through construction, collection and salvage.

**Decision · 2026-12-17.** Let housing set the total number of consignments. Rebuild sections only on topology edits. Match unchanged paths, keep a moving load on the section holding its next edge and keep both parcels of a paired lift together. When the cut falls ahead of a laden team, it stops at the new flag. When an approaching crew has yet to lift the load, it turns back along its actual steps. An idle mule stays at its hitch. The [relay tests](relay_test.gd) exercise both sides of each split.

**Decision · 2026-12-18.** [Dispatch](economy.gd) used to stop sending a product once the Hall held 32 of it. Nothing showed that ceiling. In the guided village the stonecutters reached it after eight minutes, filled their own rack and stood idle with free carriers on every road. Book surplus without a ceiling and last. While any order is on the road it stops at half of the consignments. With no ceiling and no reserve, three hours of the [charter test](../tests/harbour_test.gd) loaded 31 ships where 45 had sailed before. With the reserve they load 55. In [Relay](relay.gd) offer a free road to waiting orders first and to surplus after them, so stock for the Hall never delays a building site or a workshop. Recognise surplus from the waybill: a maker's own product on its way to a Hall. Gear keeps its limit of four. The [long village test](../tests/overstock_test.gd) watches the Hall pass forty hides with the hunter still at work.

**Decision · 2026-12-17.** Under heavy traffic a kiln can deliver over ninety loads of charcoal without the last workshop getting a turn. Begin each priority level after its last receiver. Record the cell after allocating a shipment, even when it fills the last slot. A moved or retired recipient can drop out of its group. Then start at the first remaining site. [Scarce fuel](allocation_test.gd) checks allocation order and [the full town](../tests/workshop_town_test.gd) exercises metal fittings during the fifth merchant order.

**Decision · 2026-12-17.** Derive a [trace](supply_trace.gd) for each outstanding ingredient when the player opens a delayed order. Prefer a booked delivery to that site, then the supplier used by dispatch, incoming stock to the Hall and a plausible producer. Check working, reachable alternatives before a paused one, including hunters, ranchers and both provision workshops. Prefer a workshop with space for its output over a nearer one whose by-products have filled its racks. Report work in progress only once the crew arrives. Trace the first input with no free source at each subsequent stop. Limit the walk to one visit per site to break construction cycles. This is advice for one point in time. Keep reservations and routing with dispatch. The [trace test](supply_trace_test.gd) checks actual orders against the saved simulation as the village grows.

## Progress and removal

`charter.gd` extends the economy with milestones, status messages, imports and salvage. The simulation owns the time of day, season and weather. Seven completed chapters latch a permanent result. Removal pauses a building, stops new requests and clears the cell only once its stock and all remaining journeys are gone. Refunds travel back to the Hall.

**Decision · 2026-12-16.** Use a fixed introductory charter on seeded landscapes. Independent order and production counters allow flexible build order. The clock keeps running after the ending.

## Rival planning

`voyage.gd` sets up each opening. In a race, run the player and a `guild.gd` instance of the same charter on each tick. The second model owns separate road indexes and the state dictionary held in `s.opponent`. Every 32 simulation seconds it checks missing capacity, scores valid plots by feeder distance and spur length, and protects coastal land for the quay and light. When existing flag connections leave no site open, the neighbour can choose a junction on its own road before it builds. Mirror both decisions in the [draw test](shipyard_test.gd). Its commands use normal building validation. No free inventory or accelerated movement. Winner comparison uses recorded finish ticks.

**Decision · 2026-12-16.** Keep the planner deterministic and inspectable. Each game saves the rival's full state, so loading a checkpoint cannot reset or advance the opponent.

## Shipbuilding

**Decision · 2026-12-16.** Give the shipyard its own sequence of recipes in the catalog. Keep the current stage on the site and the launch tick on the town. Each stage claims its supplies through the normal delivery queue. A launch is a permanent town milestone. The ship's animation can then be reconstructed after a save. Use the existing chapter finish tick for the harbour race, so a victory never depends on which town attempts the crossing.

`crossing.gd` suggests a legal plot on request. Search existing coastal claims first. Otherwise, find an open corridor from a distant beach to the road network. Cover the unclaimed corridor starting at the village edge, while leaving its cells free for roads. If the corridor requires several wayhouses, prefer an extension leaving the fewest unclaimed cells and repeat after construction. Use normal site validation for the actual placement. A dense village may have no single-step extension. The player can clear space or choose another route.

## Road sections

**Decision · 2026-12-17.** [Streets](streets.gd) records occupied cells, undirected links and player-selected flags separately. The extra links keep immediately adjacent roads independent and let us cut a single edge between surviving flags. [Sections](sections.gd) traces each path from a sorted endpoint through any number of bends. Doorways open onto adjacent flags. Search only these actual edges for connectivity and trips. Compare entire paths for continuity when two routes have the same endpoints. [Coverage checks](sections_test.gd) exercise winding and parallel roads, a single edge, forks, missing stops and original layouts. An automatic spur chooses a shortest approach to a connected flag or a new entrance on any open side of the Hall. Consider both in one search so a founding home on one side of the island never forces a detour from the other. A player may need to add a flag first. That keeps the choice of [side doors](spurs_test.gd) off long stretches in the player’s hands.

**Decision · 2026-12-17.** Calculate the [effects of a cut](roadworks.gd) in a temporary copy of the network. Refuse new assignments over closing links. Drop unused reservations at their original shelf. Keep active goods booked until delivered, then release the people and animals along the original roads. Wait for returns using the marked links before removing them. Keep retiring doors while a path still uses them. A last delivery can call enough hands to finish even if another flag is understaffed. Reconstruct the preview from the selected plots after a save. [Check](roadworks_test.gd) before and after the network changes, including the saddled mule’s complete walk back to the Hall.

## Woodland

**Decision · 2026-12-16.** Use the same [local search](trails.gd) for placement, the working quarry and timber selection. Cache the permanent trails on each board revision. For each existing workplace try removing each interior plot on its shortest trail in turn. Only these plots can sever all sources. This preserves alternative routes and avoids searching again for every candidate plot. Count reserved and regrowing trees as permanent woodland for placement. Recompute today's paths when a worker chooses a tree, skipping reserved timber and allowing passage through regrowth. The [access tests](trails_test.gd) cover both resources.

**Decision · 2026-12-18.** [Woodland](woodland.gd) saves the selected trail on each lodge. Break equal path lengths by geometric distance and cell key. Store the felling tick in `stumps` for the next forester. Release the plot to meadow at the end of the job or when dismantled after felling. Building or laying a road deletes the record. [Woodland checks](woodland_test.gd) cover a second lodge, blocked paths, pause and removal during the cut.

**Decision · 2026-12-18.** Keep harvest dates, orders, planted woodland and sapling ages separate. [Foresters](forester.gd) cross woodland with no load. A field worker claims one plot when heading out, with a trail and grade profile. Releasing or reserving a plot, cutting and planting refresh the field paths, placement index and scene revision independently of road crews. Clear a cancelled reservation and skip that plot in the hut’s next automatic searches. A player can mark it again. [The shore test](charter_test.gd) uses the same free hut as an established village.

## Industry

**Decision · 2026-12-16.** Give each workshop one production recipe. The same dispatch process supplies every ingredient and retains a buffer for two batches. Wharf, market and inn consume complete orders directly. Market contracts use their own counter so they never unlock the lighthouse. The inn sets one village deadline for faster production. Keep the menu being ordered at the inn separate from the bonus being served across the island. Both default to the ordinary feast in earlier saves. Use the same excess shipment logic for a changed menu and a cancelled expedition. Only free stock may go home or count towards the next order. The [inn walkthrough](../interface/banquet_test.gd) reorders while ingredients are reserved. A spent mule joins the road teams permanently. An idle animal in the Hall is still stock until harnessed. [Workshop town](../tests/workshop_town_test.gd) verifies the chains, feasts and all four contracts through ordinary construction.

**Decision · 2026-12-17.** Keep open [exchanges](surplus.gd) outside the four queues. A reserve is local to the stall and is checked against unreserved stock at the Hall. Both reservation slots must be available. Never start a new pair until any cancelled units of the same good have left. A pending pair is ordinary demand with both parcels already assigned. Finish or cancel it before starting another. This limits a stall’s share of the road. It can wait if essential deliveries take every slot.

## Garrison staffing

**Decision · 2026-12-16.** Assign a guard a destination at dispatch. A nonempty path reserves a bed while the guard walks there. Derive territory from completed journeys at connected garrisons. Rebuild on arrival and recall. Before a recall, calculate the remaining coverage with the proposed staff and check occupied cells. Keep the existing assignment when the change would strand a building or road. These rules also apply to cancellation.

The Hall supplies recruits to empty garrisons before filling extra beds. [Garrison](garrison.gd) owns individuals and progress. Recruitment and training consume ordinary deliveries. Do not count people as cargo or allow them to be bought with shells.

**Decision · 2026-12-17.** Assign the first free station on arrival. Preserve it for training and during deployment. A relief guard inherits the outgoing position. Keep the same people on the towers until an actual staffing change. For older islands derive the positions in roster order until the next change. Check [relief, training and recall](../view/change_test.gd).

## Discovery

**Decision · 2026-12-16.** Use a separate deterministic random stream and a rotating ring of six bearings for [landmarks](landmarks.gd). Prefer inland meadows within reach of a garrison on an accessible opening plot. Reserve each settlement and unopened cache without modifying the terrain, the road graph or the original seed. Old towns skip occupied plots. The [placement sweep](landmarks_test.gd) checks 1,536 positions on 256 islands against actual build validation and the intended first-arrival reach.

Discovery latches the tick on the first intersection with a claim. Rebuild the set of collected relics from resolved journeys. A single relic modifies movement speed, shipment capacity or trade income. Every neighbour grants its own production specialties for the rest of the game.

## Expeditions

[Expedition](expedition.gd) runs one party in the ordinary simulation. Determine the departure point from the reach of each connected garrison. Check it again when the player commits. A battle party reserves the selected guards and always leaves a sentry. Default to the most experienced volunteers. Copy the ordered list after checking the count, membership and uniqueness of every guard. Pack every chosen expedition in the priority queue. This lets a gift of bread reach an envoy across several booking cycles even when hungry households need it too. Existing food reservations remain intact. The assignment holds the existing border during service. A funded battle or match begins with an assembly interval of 15, 18 or 23 ticks for the watch post, fort or citadel. A rear gate needs 27, 34 or 42 ticks. These bounds cover the longest walk in each yard, so a short walk can finish with a brief wait inside. Keep the march clock at zero until departure. Test [every yard and approach](../view/muster_test.gd). A post cannot be dismantled, change staffing or conduct paid training until the party returns.

```mermaid
stateDiagram-v2
    Idle --> Packing: Order
    Packing --> Idle: Cancel and return excess
    Packing --> Out: Consume delivered goods
    Out --> Meet: Travel over land
    Meet --> Back: Search, sign, exchange or conclude three winning rounds
    Back --> Idle: Apply awards at the departure post
```

**Decision · 2026-12-16.** Prefer meadow trails and allow woodland passes. March at 1.2 seconds per plot. Each 2.4-second round adds independent variation from −2 to +2 to the strength of each side. Ties favour the visiting party. A recruit contributes four strength and each rank adds two. Seed each round by location, island, attempt and round. Loading or pausing cannot reroll the outcome. The preview counts winning pairs among the 25 possible round offsets. Given single-round win chance `p` and loss chance `q`, the estimate for winning in three to five rounds is `p³(1 + 3q + 6q²)`. Never sample the seed in a preview.

Release unused goods and prizes through real road deliveries. Subtract outbound reservations from available input when an order changes. On a victorious return, award experience only to participants. An accepted gift adds one guard who walks to the Hall. The third accession pays 70 shells once. [Scenario tests](expedition_test.gd) check outcomes, exact mid-round continuation, the stationary sentry, cancellation, conservation and duplicate claims.

## Notices

**Decision · 2026-12-16.** Keep the latest eight notices outside the saveable simulation. Each pairs a display string with a stable event name. The interface chooses whether and when to play a related voice. Rules, turn timing and restored state do not depend on audio or presentation text.

**Decision · 2026-12-16.** A guard's origin supplies their name and clothing. Use the guard index for local recruits. A neighbour sends only one volunteer, so use the island seed and that community's identity for their appearance. This lets the same volunteer walk back with the envoy and join the watch even if the barracks added someone en route. A guard without an origin in an earlier snapshot is local.

**Decision · 2026-12-16.** Let players rotate a veteran through the Hall even when the frontier relies on that guard. The reserve carries an optional `replacing` guard ID on the outward march. Keep the existing guard counted until that march completes. Swap duties after the movement pass and send the outgoing guard home on the reverse of the protected road. This preserves post capacity and border coverage on every tick. Block staffing changes, closure and expeditions at that post during the change. The [expedition test](expedition_test.gd) follows a veteran to a second post and reloads on both legs.

The [busy harbour test](../tests/harbour_test.gd) runs one simulated hour from a regular racing start. It uses ordinary construction and expedition commands, edits active roads, tests the save contract and reconciles every stock category once a minute. Check the shipyard, all six discoveries, continued trade and paid training together. Keep the baseline reproducible without giving the player any extra supplies.

**Decision · 2026-12-16.** Keep first contact and repeat visits on the same party clock. [Exchange](exchange.gd) looks up an order by culture and the number of completed trades. During a journey the current order cannot change. Require the exact outgoing pack for travel and meeting and the exact return pack on the way home. [The trade checks](exchange_test.gd) reconcile each phase with the stock report, replay after saving, and exercise recall, a waiting mule crew and repeat visits to every partner.

**Decision · 2026-12-16.** Store completed games and victories separately for each village, and medals for each guard. Use an independent deterministic sequence for matches. Derive the target strength from first contact and completed medals. Preserve battle seeds. On restore recompute completed rounds and require the first three winning rounds to end the match. A match log, medal count or pack inconsistent with the saved party invalidates that copy.

The [unification runs](../tests/unification_test.gd) start each community on island 144 with ordinary provisions. Test eleven completed drills and sixteen guards within the same limit, even if the last battle finishes first. After unification and the lighthouse, build the harvest district, switch the inn to banquets and visit each neighbour for every order. The post, market, inn and ships must share supplies while the colony produces every trade good. Reconcile available, reserved, moving and held stock at each journey stage.

**Decision · 2026-12-17.** Keep [wildlife](wildlife.gd) in the simulation. Each animal owns a home, kind, current crossing and next decision time. Use the seed, home and decision count to rank possible steps. Skip the destination index until an animal needs it. Arrival and departure ticks let the renderer interpolate without drawing fresh random numbers. [Check](wildlife_test.gd) range, species, movement, replay and migration.

**Decision · 2026-12-17.** A recipe has a primary product for its sign and output count. [Catalogue helpers](catalog.gd) enumerate all products and suppliers. Give each product its own stock, reservation, transit, capacity and production totals. If one rack fills, stop before committing another batch. The [stock check](stock_test.gd) reconciles every good with visible orders, inventory and carrier trips.

**Decision · 2026-12-17.** A [hunter](hunter.gd) follows a saved path to a particular animal. Reserve the range from departure through unpacking and defer all stock changes until delivery. Pausing holds the trip. Dismantling before the catch releases the animal immediately. Dismantling later salvages the parcel like other stock. Cache the walking search on the current terrain revision. [Exercise both suppliers](hunter_test.gd) with two hunters, home meals, a tannery without cattle, cooldown, retirement, corruption and resumption.

**Decision · 2026-12-17.** Use the [ordinary watch rules](garrison.gd) for a one-bed picket. Include it first when recommending an inexpensive way to reach a cache. Keep one guard on duty like every other post. The [four-community check](../view/picket_test.gd) covers the walk, territory, a scout mission and a return to the original border on recall. It compares price, time, size and occupied reach across all four designs.

**Decision · 2026-12-17.** Give each road mule a lasting harness from unreserved stock at the Hall. Prefer the longest unserved route among existing teams. The island keeps a count of issued harnesses. When a road changes, carry the fitting with the section's assigned team or release it for reuse. Never take unbooked equipment directly from a producer. See the [speed, conservation and resumption test](harness_test.gd).

**Decision · 2026-12-17.** Preserve the cottage's single meal timer and save three timers for a terrace. Order one portion for each deadline within seven seconds, allowing for stock and incoming food regardless of type. Count active households until demolition starts. Never evict existing guards or cancel outstanding trips when the limit falls. The [terrace check](terrace_test.gd) follows three mealtimes and a delivery across a reload.

**Decision · 2026-12-17.** Rotate the first supplier considered for surplus collection after the last successful pickup order when the manifest fills. Persist its cell. If that workshop has closed, resume at the first supplier. Otherwise a productive old district can keep a full workshop in a newer street waiting indefinitely. Reserve a place for a needed harness after ordinary orders and before surplus. Check [contention and saved order](collection_test.gd).

**Decision · 2026-12-17.** Treat a storehouse as both a destination and a source in [dispatch](economy.gd). Count its unreserved inventory as free. A stocking order can draw only from the Hall and producers, so two bins cannot exchange the same unit indefinitely. Use the existing trip and surplus rules after changes. [Simulate two stores](storehouse_test.gd) in competition with an active building and change orders in transit.

**Decision · 2026-12-17.** Keep a trading house's current commission separate from the quay and market sequences. Store island-wide counts by commission, including those fulfilled by a trading house that is later closed. Treat cargo on its way back to the Hall as unavailable for a fresh order. [Exercise all six orders](commissions_test.gd), including changes with stock waiting for pickup.

**Decision · 2026-12-17.** Route automatic spurs to connected flags, including the reserved entrance if the Hall has lost its flag. Leave intermediate stops to the player. The [access check](access_test.gd) follows a delivery between the two sides of the Hall via its one flag. The [door checks](entrances_test.gd) test the authored openings, rotation, removal and reconnection.

**Decision · 2026-12-17.** Give the [five islands](lanterns.gd) stable port numbers and their own immutable opening descriptions. Start from the chosen seed, erect the prepared districts at known sites and open western and southern streets before placing wildlife and dispatching deliveries. Each island saves its own progress through production totals, plantings, banquets, charter, commissions, landmarks and the launch. At the end of the simulation tick, record the first completion tick once. [Verify the openings](lanterns_test.gd) and [play the campaign](../tests/route_test.gd) from the starting districts, restoring along the way and completing the last chapter with each community through offers alone.

**Decision · 2026-12-17.** Derive [construction batches](assembly.gd) from the actual [cost](catalog.gd) and [time and crew](blueprints.gd). Begin with stone and timber. Move no more than three pieces in each batch. Allow time to climb up and down the longest ladder on these plans. Use separate trips as time permits while a roofer is at the receiving platform. The result describes where the builders placed the delivered materials, with everything still reserved at the plot. Clear stock only on completion. This keeps cancellation, pauses and loads from earlier games consistent. The [batch check](assembly_test.gd) reconciles every drawing stage against the cost of each design.

**Decision · 2026-12-17.** Start by asking for one surveyor with a spade. Deliver goods independently. After grading, let the surveyor go if supplies are missing. Request the entire remaining crew together when assembly can start. Work time depends on the plan. Waiting and walking add time. Release people on pause, cancellation and completion. A resident owns the trip home and may still be walking after a workplace has gone.

**Decision · 2026-12-17.** Compose a coast with a short list of [ellipses](shores.gd) in grid space. Positive widths add headlands, negative widths open passages to the sea. Fall away to the east before carving the landing. Use the same positions and radii on the chart, in the shader and along sea lanes. Keep only the four-way connected mainland for gameplay. A small isolated bank in the surf can never receive a road so it supplies no resources or discoveries. An absent landscape key means the original terrain and random stream. The [landscape sample](shores_test.gd) includes islands with narrow connections and exposed beaches.

**Decision · 2026-12-17.** Give the [five stops](lanterns.gd) different landscapes in route order, retaining every seed, goal and opening gift. Run the western street one plot closer to the Hall in Willow Cove. Send it around the granite outcrop in Bell Haven. Preserve the old street in existing saves. Exercise all eight [complete voyages](../tests/route_test.gd) including four peaceful final chapters. Check arrival, replay and unlocking through the [campaign screen](../interface/campaign_test.gd).

**Decision · 2026-12-17.** Increase each first guard's reach by 1.2 plots in the [catalogue](catalog.gd). [Garrison](garrison.gd) calculates the additional half plot per guard for coverage, chart, placement, Council and expedition checks. Reindexing derives the expanded border when loading an existing game, including newly discovered neighbours. Preserve the island generator’s original [landmark placement](landmarks.gd) distances so a seed still produces the same island. [Picket checks](../view/picket_test.gd) compare every land plot with the expected claim, then recall the sentry.

**Decision · 2026-12-17.** Keep both panniers on one waybill each. If two goods are directly above one another, lift both together. Otherwise count the [interval between piles](flag_store.gd) in the handler’s loading and unloading clock. The second consignment can have a runner while it still occupies a ground place. A second drop stays reserved until the animal reaches it. Keep the two place numbers in the receipt. Verify capacity, stock and resumption [midway through both visits](../view/rack_test.gd).

## Invitations and trade

**Decision · 2026-12-17.** Keep the [fourteen recipes](catalog.gd) in the same catalogue as the earlier industries. Use ordinary [resident assignments](assignments.gd) and the existing freight queues. A [fair](fair.gd) needs a separate clock because supplies arrive, a delegation travels, the gathering opens and its members leave on foot. The single `fair` record on the island prevents two pavilions from promising the same visit. Count finished events in `fairs` independently of the building.

At dispatch, find a connected garrison within reach of the guest village. Join the shortest usable approach to the expedition trail at the last shared point. Save the route and the index where it leaves the road. Keep roads, workplaces and access to the hosts’ homes intact during the visit. Deduct supplies only on opening. Use the pavilion’s production clock to pay once, then release the hosts. The visiting group can walk home after their hosts leave work. A local fair skips both journeys.

Run the [ordinary village programme](../tests/full_town.gd) through unification, nine trading trips, a match and all four fairs. Check that the same inventory can still serve ships, families, the inn and the market. The [northern workshops](../tests/workshop_town.gd) prepare the new materials through local production. They compete for the same people, tools and road capacity as the rest of the town.

**Decision · 2026-12-17.** Carry the fraction reached by a shift on a [resident](residents.gd). [Assignments](assignments.gd) take this reading before releasing a paused crew and use exactly one for a completed batch. A returning worker needs an independent reading because the same site can start another order before they get home. Assign the current fraction when filling an unfinished job and clear it on arrival home or graduation. Keep sprite frames and screen positions out of the economy.

**Decision · 2026-12-17.** Anchor the hunter and the sound of the string to the [last tracks](wildlife.gd). [Time the draw](hunter.gd) in the last part of reading tracks and release 0.26 seconds into pursuit. Use the existing six stages so prior saves resume with the same animal and walk. The [view](../view/tracker.gd) starts the arrow at the measured bow tip and draws its arc behind cover. [Reload](../view/pursuit_test.gd) during flight and on the walk back.

**Decision · 2026-12-17.** A resident who needs to reach or leave an unfinished job in the woods carries the trail and the job’s time fraction. [Field walks](field_walk.gd) calculate the same working position for the return trip and the scene. The [last leg](approach.gd) includes the yard corners and a moment inside, just like the planked walk to a berth. Reuse its distance in either direction when the player reverses a call. Keeping the trail until the first bend clears also lets the [village](village.gd) protect a cancelled order briefly if another job has started.

**Decision · 2026-12-17.** For [Large in Free Play](island_options.gd), scale Meadow by 2.5 along each axis and the other outlines by 3.15 to accommodate the extra bays. Apply the original profile in these coordinates, then add finer coastal detail, protect the original harbour at full resolution, widen its outer channel and discard disconnected sandbars. [Test](large_islands_test.gd) the number of connected plots against the corresponding old chart. Use a separate, fixed chart code for the original Large islands so new games and earlier saves can share a process. Return to the smaller original scan bounds on those charts.
## Island relief

**Decision · 2026-12-17.** [Relief](relief.gd) builds repeatable rolling country and taller ridges from the coast, seed and landscape. Use integer heights above the landing in projection pixels. Limit adjacent height changes to 13 across a side and 16 along the direction of view. Leave enough room to grade adjoining foundations without folding a triangle. Treat the sea and the landing as datum.

The model owns nine samples in each worked plot. A shovel stroke changes the uphill cut and downhill fill nearest the blade first. The solver leaves the centre fixed, so changing a terrace cannot change a neighbour’s travelled distance or undo an existing road reservation. The [simulation checks](relief_test.gd) compare the raw triangle heights around an interrupted job and on the remaining plot after demolition. Save a byte for each worked sample and validate the height field against the original seed.

### Travel on slopes

**Decision · 2026-12-18.** Estimate travel on the same integer clock as walking. Divide the rise by the horizontal distance in plots and clamp to 13 pixels either way. Add 3.6% per pixel uphill or save 1.9% per pixel downhill, rounding the adjustment to ticks with a minimum change of one for a nonzero slope. Base the adjustment on the paved or dirt time. Keep the two directions of a route separate. Carry unused time through a bend. [Gradient checks](gradient_test.gd) cover routing and actual footsteps.

On a long [field walk](waytimes.gd), keep two cumulative profiles in the job. Work and return journeys have individual durations. Use the same profile to interpolate movement between stations. Off-road travel is independent of later paving. Validate both profiles against the terrain on restore. Finish older trips on their original clock.

### Working a seam

**Decision · 2026-12-18.** The [granite job](granite.gd) reserves the shortest reachable free rock face from the start of the walk through the last turn of the winch. Keep only the trail and its directional grades on the site. Add distance and climbing effort to the outward walk and pulling effort to the loaded return. Preserve the cadence of the four blows and the hoist. Use the same position for a working resident and a pause or recall at any stage.

Derive the full yield from the island seed and stable plot key. Store a balance only for partially cut outcrops. Credit stock and debit the face together when the block reaches the stack. Dismantling before delivery releases the claim. On the last delivery remove the outcrop, refresh placement and paths and tell the player. A crew with no more reachable work can transfer to another workshop. The [granite test](granite_test.gd) follows a whole outcrop and checks competing crews, exhaustion, save validation and new construction.
### Construction space

**Decision · 2026-12-18.** The [site survey](building_sites.gd) reads all nine vertices and counts the eight surrounding cells. A lane uses one clearance unit. A tree, outcrop, marked planting or building uses two. Beyond nine units add 0.6 projection pixels per unit to the vertical span. More than 10.9 pixels or 14 units caps a site at medium. More than 14 pixels or 15 units leaves room for small buildings only. Measure before committing the spur. Completed or partial groundwork survives salvage. No saved classification can go stale.

The [plans](blueprints.gd) require medium foundations from three sections and large from six. The cottage and narrow pitheads use a small footprint. Ready settlements start on levelled pads. Use the same rule for player and rival orders. Keep the seeded landmark draw within reach of usable medium plots on new islands. Check the [placement matrix](building_sites_test.gd), [starting maps](landmarks_test.gd) and [peaceful town](../tests/workshop_town_test.gd).

**Decision · 2026-12-18.** [Geology](geology.gd) reads the original relief and seed. Use elevated bands with an accessible highland fallback for low-lying coasts. Preserve ore types when trees and stone disappear. [Check both ores on 180 islands](geology_test.gd). [Patrol](patrol.gd) owns a flag’s trip and the off-road part of the walk. Reuse normal hiring, tool collection and the walk home. Keep the fractional position through [interruption and reload](patrol_test.gd). [Vision](vision.gd) merges sight circles on arrivals, changes of station, closure and field steps. Store the last tick of light instead of mutating the entire map during every fade. Keep [discovery, sight and territory](vision_test.gd) separate.
## Local supply and combined arms

**Decision · 2026-12-18.** [Village](village.gd) makes the second landing a single optional Hall cell. Seed [street reachability](grid.gd) at both Halls, including in the [road cut preview](roadworks.gd). Reachability from any Hall alone cannot prove two endpoints are connected. For two roots check the actual route, choose the shorter journey for storage and tools, and recall residents across a cut while their path still exists. Keep a tool pickup destination through collection. Each pack animal keeps its original home. This adds path comparisons only in settlements with two Halls.

[Assignments](assignments.gd) preserves seat zero at a barracks. The current class owns a weapon choice once seat one is called. [Economy](economy.gd) commits its kit and creates a single guard carrying that choice. [Residents](residents.gd) binds the trainee’s original identity. [Expedition](expedition.gd) constructs pairs from marching indices without reordering a custom selection. Equal experience favours complementary arms at muster. Old battles keep their original scoring by the absence of the paired field.

**Decision · 2026-12-18.** [Dispatch](economy.gd) looks for one unmet order in existing rank and rotation order, then defers that preference on the following pass. [Relays](relay.gd) apply the preference independently at each road section. Advance the turn only for a successful pickup. Changing the selected good clears both turns. A fitting order at the Hall is a separate request for a tool and survives a shortage of kits.

[Reports](reports.gd) keeps at most 64 events, newest first. Record progress as one reason code per workshop per game second, counting a batch completion as work even when its clock resets. Drop the oldest sample when the byte array fills. The view computes each percentage and the most frequent source of downtime on demand. This is sampled activity, so very short waits may fall between samples.
