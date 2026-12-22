# Building sites, scouting and the armoury

Follow the [playtest requirements](../../../SPEC.md#building-sites-scouting-and-the-armoury) alongside [Highlands](../highlands/tasks.md). Keep the design and artwork original. The [historical manual](https://files.replacementdocs.com/The_Settlers_II_-_Manual_-_PC.pdf#page=10) describes three levels of building space, construction hints that change with roads and trees, and distinct prospecting ground. The [levelling example](https://www.mogelpower.de/manuals/Die_Siedler_2_Gold_Deutsch_Manual.pdf#page=15) describes work before the foundation. The precise slope thresholds, footprint and clearance rules are Romani ite domum decisions.

Follow the [mechanics review](reference.md) for additional compatible ideas. Keep these changes in the relevant building, road, inventory and reporting flows.

- [x] Show the grades of planned roads and travel estimates for both directions.
- [x] Offer construction hints before choosing a building.
- [x] Keep location reports for surveys, depleted resources, contacts and the military. Add a shortcut to the actual site.
- [x] Check transport priority, orders for missing tools, recent workshop activity and recovery from timber shortages against the real economy.

## Landscape and exploration

- [x] Give every building a size. Show current site capacity and useful explanations. Check all three classes, smaller choices, turning, roads, trees, granite, level changes, a survey, the rival and existing saves.
- [x] Add persistent unexplored, remembered and visible areas. Check the game, both chart scales, on-screen indicators, audio, selection and actions. Share no discoveries between race participants.
- [x] Let a resident scout from a chosen flag, enter the fog and return. Account for the walk from home, equipment, sight, road edits, recalls and a load mid-trip. Keep the geologist a distinct specialist.
- [x] Give the scouting tower a broad view. Check staffing, removal, returning fog and overlapping sources. Distinguish seeing a place from claiming it.

## Production and recruitment

- [x] Add a shield maker, swordsmith, armourer for mail and headgear, shoemaker, bowyer and wooden tool joinery. Keep the existing furniture trade. Check the Hall tool supply, transport, production, professions, shortages and visible work.
- [x] Give the scouting tower and six new workshops distinct forms for all four communities. Check entrances, signs, construction, day and night, working scenes and sound without changing the existing resident style.
- [x] Use a single permanent instructor in each barracks. Recruit one person at a time with the complete kit, retain the instructor between classes and count only graduates. Test the default sword, optional bow, changes during a class, interruptions, the roster, and migration.
- [x] Use a bowman from the same garrison to support a swordsman. Check paired attacks on both sides, unpaired fighters, assignments, battle results, experience, rewards, group return and saving during a round.

## Play controls and verification

- [x] Keep ordinary play at 1× and allow pause. Recognise `winter` without swallowing ordinary controls or text entry. Require it for F7, Option with 1–6, and a second Hall. Disable ordinary speed shortcuts and menu choices.
- [x] Offer a second Harbour Hall on an eligible large plot beyond the border. Verify actual starting inventory, territory, residents, specialists, independent roads, deliveries, inspection, connections and a round trip through storage.
- [x] Check the handbook, stories, free play, a working full town, race, start-to-finish peaceful and fighting paths, older sessions, screenshots, audio, camera and the exported apps. Reconcile living specs and clean up temporary builds.

## Mac playtest 2026-12-18

The regular game and the separate preview use `2374cfa`, tagged `playtest-0.18.2` and `preview-0.18.2`. Both run locally on macOS and have independent saves. Keep one app per profile.

- All 218 programs in [the test run](../../../scripts/test) passed. The run spanned the final presentation fixes. Rechecked 129 audio, simulation, storage and interface programs after the island selector correction. Rechecked all 123 view and interface programs on the installed revision’s source after the traffic optimisation.
- [Four full towns](../../../game/tests/unification_test.gd) made all 61 goods from starting stock, completed 36 trades and hosted sixteen fairs across the four shores. [The campaign](../../../game/tests/route_test.gd) finished peacefully from each district. The [three-hour race](../../../game/tests/harbour_test.gd) included 8,911 deliveries, 250 road edits and 180 checks.
- New Large islands had 4,007 to 5,776 connected plots across 480 comparisons with the same seeds and landscapes in 0.17. The smallest measured gain was 6.61×. Earlier coastlines (retired with pre-triangle saves) stay intact. Generated examples from 0.1 through 0.17 loaded. A further 292 test saves included 3,670 loads already travelling. Neither live save profile supplied test data.
- The [art check](../../../scripts/check-art) rebuilt the artwork and sound effects. The voice check (removed 2026-12-22 with the recorded voices) covered 252 clips. Checked [the offline mix](../../../scripts/check-mix), 324 doorways, 1,296 placement orientations, winter, dusk, freight handoffs and levelling. All 52 [rendered reload scenarios](../../../scripts/check-resumes) passed after the lighting and residential adjustments.
- At 2880 × 1800 on the M5 Pro, [the fair](../../../game/tests/profile.gd) with 164 residents and 89 buildings reached median rates of 54.3 fps facing the harbour and 60.0 at the pavilion. In one frame the overlay drew 828 stretches of road. Only 152 distinct pairs of start and end points needed projection. Reusing these shapes improved the median traffic view from 29.5 to 35.2 fps at 1× and from 26.8 to 35.4 at 4×. Other rendering work was active on the Mac throughout, so these numbers describe that session.
- [Package](../../../scripts/package) checked the code signature, both Mac architectures and nine launch views per build. Opened both installed apps with isolated capture at 2880 × 1800 on Apple silicon. The Intel executable was checked in the bundle. [Tour](../../../scripts/tour) and [barracks guide](../../../scripts/guard-tour) were recorded at `b8e375b` just before the traffic projection optimisation. The final overlay produced identical pixels in the same three shots.

**Open question** · At ordinary speed, can a player spot which slope delays a supply route, tell why a site needs a geologist and see a bowman join a swordsman? The automated runs cover timing and visual continuity. Player feedback will show how easy the new controls are to learn.
