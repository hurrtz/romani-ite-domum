# Streets and entrances

The owner’s [playtest](../../../SPEC.md) of 0.15.0 calls for streets and doors to govern where people actually walk. Keep the separate work on the appearance of residents untouched.

## Movement and cargo

- [x] Use a consistent order within each crew on winding roads, including the reverse direction, passing other crews and after a save. Test a route with several changes of slope.
- [x] Use the same art and size in transit and at the flag. Inspect heavy goods, a full flag, a mule and a change of crew.
- [x] For a final delivery through a building’s flag, keep the same people and load all the way to the door. Account for the return walk, double loads, a full flag, player orders, road changes and save recovery.

## World and controls

- [x] Support horizontal and vertical streets on screen as well as the existing diagonals. Preview, build, follow, upgrade, split, save and remove each kind. Preserve player control of intermediate flags.
- [x] Orient each building toward one entrance flag. Rotate in the placement preview. Respect this choice for the Hall, housing, shops, construction, manual roads, automatic spurs, garrisons and the rival.
- [x] Stay on the street from door to door. Inspect ordinary and crowded corners, rear entrances, changing jobs and returning home after clearing roads. Keep resource and expedition trails clear of other buildings.
- [x] Recover previous saves, including in-flight loads on old door links. Check disconnected buildings and reconnection. Replay the campaign, a race, a long trading game and a busy town under road edits.
- [x] Check the actual Mac rendering, performance, saved positions, keyboard, mouse, road guidance, handbook, signed bundle and local launch. Consolidate choices into the spec chain.

**Checked · 2026-12-17.** Tagged the signed universal bundle as `playtest-0.16.0`. Rendered all 27 save and restore scenarios, exercised 45 previous-version saves and 146 additional in-transit towns from 0.15.0. Verified all nine exported screens and launched the title and census at 2880 × 1800. The [Mac profile](../../../scripts/profile) measured 60.1 fps median in the village and 55.1 fps in a town of 82 at 4×. The [short guide](../../../scripts/guard-tour) follows one graduate and two sentries in Free play. The rules live in [the simulation](../../../game/core/SPEC.md), [controls](../../../game/interface/SPEC.md), [presentation](../../../game/view/SPEC.md) and [save design](../../../game/storage/DESIGN.md).

## Mac playtest 2026-12-18

The regular game uses `0be4232`, tagged `playtest-0.19.0`. The separate preview uses `52dd7f9`, tagged `preview-0.19.0`. The two revisions differ only in test scripts and one design note. Both run locally on macOS and have independent saves.

- All 223 programs of [the test run](../../../scripts/test) passed on `0be4232`. [Four full towns](../../../game/tests/unification_test.gd) united in 75.5 to 80.4 minutes and held sixteen fairs. The [three-hour race](../../../game/tests/harbour_test.gd) included 8,947 shipments, 260 road edits and 180 checks. The [workshop town](../../../game/tests/workshop_town_test.gd) made all 61 goods and ended at step 50,363, where crews at flags had ended at 49,467.
- The [art check](../../../scripts/check-art) rebuilt the artwork and sound effects after the figures became smaller and the skirts were rendered again. Looked at close-ups of more than twenty scenes with people at three quarters of their size, at one pile on a full flag, at a crew queuing there and at the road card.
- Copies of the eleven saved games of both profiles, written by versions 5, 6, 8, 9 and 10, went through [the load path](../../../game/storage/saves.gd) and played on for 1,500 steps as valid version 10 records. No test opened the originals.
- [Package](../../../scripts/package) checked the code signature, both Mac architectures and nine launch views per build. Opened the installed preview twice more with isolated capture.

The scripted player changed with the road crews. In [the workshop town](../../../game/tests/workshop_town.gd) the toolsmith is served first until four tools exist, and the sword forge opens once a smith holds tongs. In [the island programme](../../../game/tests/full_town.gd) the fair hall is built first. The workshop town may take 52,000 steps instead of 50,000. The [walk check](../../../game/view/walkway_test.gd) allows 28 pixels beside the road instead of 26 for the longer queue.

**Open** · An early town moves fewer loads with one crew per road: 275 against 332 at step 10,000 of the workshop town. A scarce good passes to whoever follows the last receiver, so one workshop can wait very long for iron. Free plots side by side still each read large until one is built on, and a large building may still stand against a hut or a workshop.

**Resolved · 2026-12-18.** The [workshop gallery](../../../game/tests/workshop_gallery.gd) now waits for five staffed daylight samples each of sawing, brewing and tanning. The first hides reached the five poses between ticks 9,580 and 16,741 across the shores, beyond the previous cutoff of 11,500. Give the gallery fourteen island days. The harvest gallery still requires five phases for each of its eight trades.
