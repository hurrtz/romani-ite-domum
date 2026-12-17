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
