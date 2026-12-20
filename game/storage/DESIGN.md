# Local saves — Design

`saves.gd` writes a versioned Godot binary Variant without object deserialization. The first 32 bytes are a SHA-256 integrity digest of the body. Bound the file size and check the version, required fields, sites, inventory and active path references before restoring. This is local corruption detection for trusted play data.

Verify the temporary file, move the current valid copy to `.bak`, then rename the temporary file. The loader tries the backup if the primary is missing or damaged. A read failure never replaces a live simulation. Restore `s` and rebuild derived topology. The tests use a unique cache folder and compare two worlds after another 1,400 ticks.

**Decision · 2026-12-16.** Preserve integer keys and vector types without a JSON conversion layer. Future schema changes need a new version and an explicit migration or compatibility message.

**Decision · 2026-12-18.** Reuse the optional founding household in version 11. Only the original Hall can hold a Hall household. [Settlement validation](settlement.gd) checks its capacity, unique membership and matching addresses under the same rules as houses. Prior records retain their residences. Check [dispatch and reload](../core/hall_start_test.gd) during collection, travel and return.

## Version 2

**Decision · 2026-12-16.** Store consignments and their section workers separately. [Transport validation](transport.gd) recomputes the partition, checks both directions of every assignment and rejects missing edges and overbooked sources. The version 1 reader converts a worker's delivery path into a consignment and drops any empty approach or social walk. An uncollected unit stays on the supplier's shelf. A load in motion waits at its last completed cell for its new carrier. Rebuild the same way for the other town. Migration happens in memory, retaining the existing backup policy.

**Decision · 2026-12-17.** Save the last receiver per service priority in `turns`. A town without this field starts at the first receiver. Check class and cell ranges but allow a former receiver to have closed or changed priority.

## Version 7

**Decision · 2026-12-17.** Check the previous road graph, assignments and freight before converting [entrances](fronts.gd). Count current journeys when several flags reach a workplace. Prefer the visible front of the Hall and reconnect any dependent streets between their own surviving flags. Map an invalid walk to the closest point of the replacement route. On an obsolete door link return the crew to its own flag and the mule to the Hall. Preserve occupied places and honour promised ones before putting cargo down. Rebuild the street index and validate the converted state in both towns. The [door conversion test](fronts_test.gd) follows a three-gate Hall before pickup, in transit and at the flag, with people and a harnessed mule.

**Decision · 2026-12-17.** Keep an old manual site with no possible entrance dormant. The first free adjacent plot or neighbouring flag fixes its direction. Keep unmarked roads intact. An old walk through an intervening building gets a new route. Match an expedition’s fractional progress and preserve the stage and progress of a field job on an available detour. If no trail remains, release the unfinished job without issuing its output. Already planted trees stay planted.

## Version 6

**Decision · 2026-12-17.** Save the links between road cells and the complete set of chosen flags. Earlier versions linked every pair of adjacent road cells and placed stops on bends and long straight roads. [Recover](../core/streets.gd) those links and stops once during conversion so existing teams keep the same section numbers. Preserve the island settings supplied by version 5. Reject missing links, unfinished runs and invalid endpoints on read.

**Decision · 2026-12-20.** A [road cut](../core/roadworks.gd) can remove links under returning workers. Validate the ordered missing links of each [return walk](../core/withdrawal.gd), its destination and the rescued goods still on that individual. Reject a second parcel on a porter, a third on a mule and any outward freight using the gap. This keeps saves possible on every tick without inventing public roads. [Check a loaded team and a corrupt return path](../core/roadworks_test.gd).

**Decision · 2026-12-17.** Match every [resident](settlement.gd) in both directions. Each person has one address. Each active person has one assignment, with carrying linked to that flag's crew. Match their equipment to their trade, debit pending tool reservations against current stock, verify the on-site bitset and account for every harness. Return paths can follow the old ground after a cut. Other journeys require live steps of the road graph. Derive the eight places from the goods and inbound reservations. Check every phase, [reject corrupt references and replay](settlement_test.gd) a saved tool pickup on both shores.

**Decision · 2026-12-17.** Validate the old transport and work records before [settling earlier islands](founders.gd). Fit the founding homes onto unoccupied reachable ground. Leave protected gathering trails, living animals, claims and planting work alone. Keep construction progress, guard service, in-flight parcels, saddles and the old island clock. Give named residents to occupied shifts carrying goods first. Reissue empty approaches and let workshops hire from the new homes. An excess parcel from a formerly unlimited queue goes back to the original supplier under its existing reservation. [Conversion checks](founders_test.gd) exercise a bare shore, occupied building plots and a queue of ten. Both towns migrate in memory.

## Version 5

**Decision · 2026-12-17.** [Validate](transport.gd) a through trip against both the registered section and its last edge into the delivery building. During that extra step the former street still owns the crew. A departing load remembers its vacated slot through the journey. Keep both shelf numbers in the receipt for the last interpolated step. A reservation for a specific shelf must be in range, belong to an incoming job and share no place with a waiting item or another reservation. Earlier trips without a reservation are assigned a free place when roads are indexed. Drop stale promises for reassigned jobs during old doorway migrations.

**Decision · 2026-12-17.** Keep crew arrival times and the last carrier receipt optional. An old section with no receipt starts keeping them at the next handoff. Validate the stamps, goods, trades and distinct order numbers in a paired load. The [receipt checks](receipts_test.gd) exercise all three sections of a timber delivery, including a save after a mule drops two loads at a flag.

**Decision · 2026-12-17.** Store [island settings](../core/island_options.gd) in both towns, validating the keys and values and requiring the race to match. Never regenerate saved terrain or apply a new starting stock during a resume. Only versions below four need wildlife added. The [migration checks](settings_test.gd) load a running hunt and verify the opponent, active forest work and exact next steps.

## Version 4

**Decision · 2026-12-17.** Preserve any existing growth clock as an already planted tree. Start with empty stump and meadow-order lists on older islands. A working forester owns its trail and a planting flag. Check the stage, ownership and absence of duplicate claims before restoring. When loading through version 8, turn harvested tree cells into vacant meadow and preserve the felling dates and any active planting. Keep existing groves intact. Test interrupted and competing jobs with [the forester scenarios](../core/forester_test.gd).

## Version 3

**Decision · 2026-12-16.** Use a single saved work clock for levelling and assembly. [Construction timings](../core/blueprints.gd) translate older unfinished sites which already started building. The previous share of elapsed assembly time is preserved and the ground counts as already level. New sites and sites still awaiting their first work start at zero. Apply the conversion to both towns once. A [regression test](../core/blueprints_test.gd) migrates a half-built mill and checks repeated reads.

Read the [old staffing journey](../core/crews.gd) only for conversion. Validate the road, endpoints, number of positions and walking order before assigning residents from households.

## Compatible additions

**Decision · 2026-12-20.** Convert the former single `second` plot into the optional ordered `landings` list in the decoded save before graph validation. Reject mixed fields, duplicate or unlisted Halls and a repeated founding plot. Check each local tool pickup, mule home and reserve route against the resulting roots on both islands.

**Decision · 2026-12-20.** A guard’s `trained` count includes both old one-point drills and new rank drills. Track the latter as `rank_drills` (zero if absent). Add the extra three points per rank drill when validating XP. This preserves old drill counts, partial progress and the combined cap for wins and medals.

**Decision · 2026-12-17.** Keep [each household's dish](../core/terrace_test.gd) in an optional array beside the current expiry times, in seat order. Empty slots have no known dish, including families already fed when loading an older file. Reject the wrong number of entries, inedible cargo or a table at an unfinished home. The food has already left the store.

Shipyard records require a stage in the catalog range. A launch requires a completed charter, a tick in the past or present, and a final stage if the yard still exists. Other voyages omit the launch tick.

**Decision · 2026-12-18.** A walking resident, guard or animal may carry an optional `pace`: the time for one plot at the even pace of the saved route. Reject anything but a positive finite number. An older walk without it derives the value from its route at every step, so no migration is needed.

The paving index may only refer to existing road plots. The topology rebuild initializes an empty index for older saves.

Race saves include a second village dictionary. Verify that it belongs to the guild and uses the same tick before loading either side. Older snapshots without a mode resume in the guided village.

Version 1 towns acquire the default community and four guards. Give every finished, open wayhouse one sentry, adding people when the old settlement had more than four. Preserve every existing claim. In version 2 retain staffing targets, training, points and individual paths. Reject unreachable path edges and inconsistent experience totals. The [watch tests](../core/garrison_test.gd) exercise loading during a march and again during paid practice.

A version 2 game retains the landmark set, discovery times, in-flight mission, outcome history and unification tick. Validate references, transport stages, counts, saved round scores and any required sentry. **Decision · 2026-12-20.** For multi-post battles validate all origins, crew membership, gate paths, gradients and the lead route so a second column cannot be duplicated or rerouted through a wall. Treat completed sites as the source of truth for permanent bonuses. [Expedition tests](../core/expedition_test.gd) also exercise damaged route detection.

The [migration fixture](legacy_test.gd) writes a synthetic version 1 file for a village and a race, each containing an empty walk, a pickup reservation, a carried log, an old post and a construction site. Reading leaves the bytes alone. The first subsequent write retains those exact bytes as the backup and produces a current game that replays deterministically.

**Decision · 2026-12-16.** Validate [shared record fields](records.gd) in both towns before any migration can walk a road, allocate a guard or seed a landmark. Check the camera and metadata as well as positions, stock, history, waits, badges and assignments. A race needs matching seed, community and clock. The [damaged-record checks](invalid_test.gd) cover inconsistent and missing values in both formats. These checks complement the file digest.

**Decision · 2026-12-16.** The active inn bonus and next menu default to the ordinary feast, joined villages default to zero trades, and only a travelling caravan may hold a pack. Derive and check the goods from the settlement and stage before restoring. This lets existing version 2 islands start new orders. An older build cannot read an island with unknown recipes or an active new trip.

**Decision · 2026-12-17.** Seed wildlife on each older island with respect for existing settlement and landmark positions. Save ordinary animal crossings along with their home and next movement time. Reject overlapping destinations, invalid plots or inconsistent gait clocks.

**Decision · 2026-12-17.** Save a single claim on both the animal and the hut. Check the bidirectional link, the trail to the animal's last grazing place, the stage and the recovery time. The animal cannot move away until a hunter releases it.

**Decision · 2026-12-17.** When departing from the title, [checkpoint](saves.gd) the last valid automatic record directly. This preserves the camera, simulation and date, avoids a spurious island on first launch and leaves both automatic copies untouched until a new voyage has been chosen. Treat recovery as a property of the read. The [checkpoint test](checkpoint_test.gd) checks the source bytes and a race with both copies damaged in turn.

**Decision · 2026-12-17.** Keep an optional campaign record on the played island. Require a real port, correct opening, matching seed, community and rules, and agreement between completion and the permanent objectives. A free play island using the same settings has no campaign record. Keep the port number independent of `chapter`, the existing index into the local charter.

**Decision · 2026-12-17.** Keep one small [journal record](journal.gd) per chapter apart from the five settlement slots. The highest completed island determines access. Use [the same verified write](snapshot.gd) as an island, with a 4 KiB limit and independent version. Preserve an unreadable primary before replacing it when no valid backup remains. Recover missing records from a completed settlement on load. The [journal tests](journal_test.gd) cover corruption, recovery, failed writes, isolated runs, four finale communities and slower replays.

**Decision · 2026-12-17.** Store incoming builders with the unfinished building and returning teams with the settlement, both optional. Absence of the incoming record on a site already in progress means the whole team is present. Validate route ends, uniqueness, connectivity and each ordered, finite position before restoring either town. A cleared plot and roads already passed by the last returning builder can be reused. See [construction journeys](../core/builders_test.gd).

**Decision · 2026-12-17.** Keep Meadow implicit in version 5. Store only an optional, bounded landscape identifier in the [island settings](../core/island_options.gd). For campaign islands and the four new landscapes [check the playable plots](records.gd) against the seed, size and profile. Ignore current vegetation in that comparison. Old chapters keep their original surroundings even after the next chapter starts on its new coast. The [landscape test](landscapes_test.gd) covers the original five layouts, new campaign starts, damaged records and a race with both towns running.

**Decision · 2026-12-17.** Store [exchange choices](../core/surplus.gd) only at an exchange. A sale in progress has exactly two units at the stall or inbound from the Hall. Check the choice, minimum reserve, receipts, timing and freight before loading. Earlier settlements have no stalls and require no new field.

## Version 8

**Decision · 2026-12-17.** Give versions 6 and 7 only the missing keys from the explicit `FAIR_KITS` list in the [loader](saves.gd). Earlier saves go through the household migration with a full founding chest. Version 8 must supply the complete equipment list itself. Loading a used or reserved tool can never restock it.

[Validate the event](visitors.gd) before activating a save. Allow one optional `fair` record with site, host community of the event, timing, stage, route and street endpoint. The active pavilion must agree with the route, current road works, assignments, committed stock and stage. During setup a pending delivery is legitimate. During arrival the ingredients must already be there. While guests return the award has already happened and the crew has gone home. Check island-wide counts in `fairs` against elapsed time, neighbour ties and the sum of all surviving pavilion outputs. This keeps rewards when the player replaces an older pavilion.

**Decision · 2026-12-17.** Keep each [flag place](../core/flag_store.gd) on the waybill. `slot` is occupied, `berth` is promised at the next flag, and `lift` remembers where the crew picked the parcel up. A through trip into a building needs no berth. Rebuild missing bookings after migration, once the older carriers have real households. Check for duplicate places, invalid reservations and gaps in a [two-stop pannier transfer](../view/rack_test.gd). [Check the waiting time](settlement.gd) against the time of the receipt, including the walk to the second place. Never convert a booked place into more stock.

A [sentry](../core/garrison.gd) at a post can carry the tick of arrival. Reject a future tick or a guard marked as both walking and stationed. Clear it on dispatch. Older guards without a recorded arrival are already on duty. A reload during the [doorway pause](../view/gates_test.gd) preserves both the guard and the territory they claim.

**Decision · 2026-12-17.** A guard at a garrison may have a unique zero-based `stand` within that building’s actual capacity. Clear the place on recall. A battle or games team leaving its post may have a `rally` counter only during the [assembly interval](../core/expedition.gd), before the route clock advances. Reject collisions, invalid stations, stages and counters. Unmarked earlier outbound trips are already underway. Reuse the current save format so the [guard](../view/change_test.gd) and [party](../view/muster_test.gd) loaders can preserve old journeys without restarting them.

**Decision · 2026-12-17.** A resident on a workshop assignment can carry `work_at`, the fraction of a shift used for the walk to or from the workplace. [Validate](settlement.gd) a finite positive float up to one. Absence means the original first position. No migration or replacement of old journeys is necessary. [Save and resume](../view/homeward_test.gd) both workshop crews and trainees on the way home.

**Decision · 2026-12-17.** The optional `outing` on a [resident](settlement.gd) records a short, connected, non-repeating trail from an existing workplace. [Check](../core/field_walk.gd) the phase, radius, clear plots, any animal index and the woodcutter’s turn count before sampling. The destination survives a released animal or cancelled plot. Clear the record on arrival or once back on the street. Older walks without this information still use the doorway.

## Version 9

**Decision · 2026-12-17.** [Convert historic addresses](old_grid.gd) once on the decoded copy, before validating topology or running the previous migrations. Each original row contained 37 addresses and each stored link joined two addresses in ascending order. Convert plot tables, edge tables, routes, field assignments, entry directions, team sites and the completed expedition report in both towns. The position on a route stays a fractional index. Leave inventory, timestamps, idle sentinels, receipts and non-spatial identifiers alone. Reject malformed addresses and routes before gameplay can see them.

[Exhaust the old square](old_grid_test.gd), check both islands, then check addresses and ids with the same numeric values. Older synthetic records built using current addresses can skip the conversion when their Hall is already on the new grid. New records go directly to the ordinary validators.

A pre-v9 Large island keeps `original_coast`. This also applies to authored Large campaign openings. The flag must be true when present and both sides of a race must agree. [Reject](records.gd) a saved chart with missing or additional land relative to its coast. Keep the player's changes to the contents of each plot.

**Decision · 2026-12-18.** Historic outcrops start at full yield. Recover an active stonecutter’s route from the former nearest-face rule and finish that shift on the 13-second clock. Allow shared claims only for overlapping legacy shifts and always check the remaining balance. Validate a new job against the real trail and grade in both directions. Interrupted workers retain a separate return path. See the [outdoor shift scenarios](../view/outing_test.gd).

**Decision · 2026-12-18.** Keep an interrupted surveyor’s grading time for a walk from or back to the last cut. Accept it only for the shoveller and only within the grading interval. Store civic foundations like other sites. Reject foreign or duplicate designs, including unfinished ones. Rebuild their benefits from the roads and operating state. Keep the island’s sight history, finished assays and pending field trips in its state. Keep a sparse ore balance by plot even after demolition. Missing entries start full, including pre-existing mines whose earlier output cannot be reconstructed. Reject impossible, fractional and redundant balances on load. Derive potential seams on creation and restore. Validate the assay against the undisturbed map and [account for the field worker](settlement.gd) alongside ordinary assignments. Older records acquire their first sight from current sources and known contacts. Existing working mines retain their location. An absent probe list represents the first leg. On later legs validate ordered, unique probes, previous assays, radius, current destination and the position on the actual trail. The same bend can now occur more than once.
**Decision · 2026-12-18.** [Older classes](old_classes.gd) retire the extra trainer along an actual return path. Retain the old trainee’s identity, the active class clock and any committed tool. A missing weapon means sword. Keep pre-change battles on their original scoring when checking recorded rounds. [Migration cases](old_classes_test.gd) cover a running drill.

**Decision · 2026-12-18.** Keep reports, sampled activity, the selected priority good, the next ordinary dispatch and each carrier’s next ordinary pickup optional. An old save opens with empty history and no preference. Validate [records and report order](records.gd), [carrier turns](transport.gd) and [pending tool orders](settlement.gd) on load. Preserve a partly filled sample window without extrapolating missing history.

## Version 10

**Decision · 2026-12-18.** Crews belong to roads. A lane carries `quota`, `crew`, `last` and `need`, and the state has no `posts` table. A crew member's `site` is a plot on the lane's line and `post` on a working lane is the plot its people return to: the middle of a road, the flag of a doorstep or the place of the animal. A team member may carry a `rank`, and a carrier or animal on the way home the `road` it served. **Decision · 2026-12-20.** Each dedicated `hall_hand` belongs to a Hall and a road assignment or a return journey. Reject inclusion in a household and keep older finite crew members readable. A legacy carrier lent to another road keeps `road` and `stood`, the road and the seat it left, until the walk over ends. [Validate](settlement.gd) the numbers, unique seats, members on their own line and that only a road has a manual number. A doorstep may hold a crew of its own, always automatic. Allow empty active crews only with a real assigned animal in transit. Loaded older trains finish their current trip with their driver.

[Convert version 9](road_crews.gd) after the older steps. Attach carrying residents to their working section. Place others where they stand, preserving distinct seats. Validate old numbers before clearing them.

## Version 11

**Decision · 2026-12-18.** Match a legacy recovery order to one scout and to the final return path with a bow. For earlier games, requeue a packing order. Mark an already departed historical party to finish without assigning a resident in the field. Earlier deposits belong to the founding Hall. **Decision · 2026-12-20.** A new [recovery order](../interface/recovery_test.gd) marked `porter` is a direct round trip through the founding Hall flag with no household or bow. Reject mixed markers and false origins.

**Decision · 2026-12-18.** A road's quota is now a mule limit. Versions through ten reset to automatic. Keep the optional former team only until the outstanding lift finishes and surplus people walk back. The first mule and its pair of loads retain their fields. Additional assigned animals, the ones present at dispatch and their waybills are separate arrays. Reject duplicate claims, unmatched moving animals, invalid pickup groups and loads exceeding actual capacity. [Test delivery, removal, split and restoration](../core/convoy_test.gd).

**Decision · 2026-12-18.** [Validate](settlement.gd) each tool return against a staffed job and a real Hall. A bench worker may also save the elapsed steps of the walk between successive batches. Validate the step against the physical station spacing and hold it fixed if the shift ends on that walk. A worker with `return_hall` is equipped until reaching its counter. A future departure on the next leg may only cover the five-tick counter visit. A [version 10 household](tool_returns_test.gd) can still have equipped idle residents, borrowed water drawers or carriers and people already returning home with equipment. Validate the old records before crediting those tools once. Preserve equipped workers in active jobs. A recalled pre-upgrade specialist already walking from home can turn at the home flag to reach the Hall.

**Decision · 2026-12-18.** When importing a version 1–10 town, discard obsolete shell counters on the island and exchange after checking their types. Preserve actual goods, counts of orders and pending transactions. Repeated loading of a converted game cannot mint goods or repeat a completed trade. On older islands any still-active contract settles in goods under the new terms.

**Decision · 2026-12-18.** Only a race with [validated challenge state](challenge.gd) can have unequal clocks. Check island records first, then replay round outcomes, constrain the loser to the original challenge tick, validate exclusive custody of the stores and compare any captured relics with the frozen list. Existing saves have no challenge and retain strict clock equality.

**Decision · 2026-12-18.** Store an optional integer bearing from zero through three with the camera centre and zoom. Zero is implicit. This [restores the same view](../interface/orbit_test.gd) without changing the map, job paths, seed or screen coordinates in the record.

**Decision · 2026-12-18.** Rename prior trade keys and supply preferences before structural validation, including earlier receipts and stock history. Reject ambiguous records containing both names. Only the correct maker can store a finished tool for dispatch or send it to a Hall. [Site records](records.gd) and [waybills](transport.gd) share that rule. A replay rebuilds mineral locations before the first planting decision, including on the rival island.

## Counterattacks

**Decision · 2026-12-20.** Preserve the enemy, gate, trail and start tick of a raid. A captured site points at an unresolved neighbour, holds a separate inventory of seized goods and cannot contain a defender. Validate optional military records after validating all referenced landmarks, troops and missions. Existing islands have no raids or occupiers.

## Shots in flight

**Decision · 2026-12-20.** [Validate](../core/catapult.gd) optional fort upgrades, ammunition, earned reload deadlines and one shot per source, including misses one step from an in-range target. Save actual impact and launch beat so restoring between frames never draws a new result. A destroyed source need not exist to finish an already launched shot.

## Water crossings

**Decision · 2026-12-20.** [Check](records.gd) that every saved channel point is surrounded by water. A [ferry](transport.gd) matches the reconstructed shore flags and cannot own a mule, paving or a door extension. During a [cut](../core/waterways_test.gd), validate the wet return path up to the landing separately from the remaining walk. Previous saves have ordinary road entries and need no conversion.
