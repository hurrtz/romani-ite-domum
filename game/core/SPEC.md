# Island simulation — Spec

## Land and movement

- A seed fixes the outline, forests and stone outcrops. Every island provides an eastern cove, starter timber, granite and clear ground by the Hall.
- Buildings occupy a cell. Roads use the four land directions. A route may end at a building. The Hall joins its roads. Other buildings cannot serve as shortcuts.
- An automatic spur seeks the nearest connected road or the Hall. Manual paths let players plan junctions and alternate routes.

**Decision · 2026-12-16.** Shape the landscape continuously around a square placement grid. This permits predictable road placement without making the coast look like a staircase.
## Planning

- A village begins with a Hall, woodcutters, stonecutters, farm, cottage and fishing hut. The initial radius is 6.35 plots. Each finished connected wayhouse claims a 5.2 plot radius.
- A build order can wait for supplies. Automatic connections are optional. A disconnected site waits for a road. A road removal must preserve access to connected buildings and active routes.
- Resource buildings depend on a nearby outcrop or managed grove. Piers, the trading quay and lighthouse need coastal ground. The quay and light are unique. Three fulfilled orders unlock the light.
- `catalog.gd` owns all costs, recipes, trade prices and labels. Woodcutters need no materials. A new timber supply can always restart stalled construction.
