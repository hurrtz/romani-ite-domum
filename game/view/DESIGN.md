# Landscape — Design

- `landscape.gd` places the camera transform on one Node2D. Its viewport-sized bounds plus overscan cull scenery.
- `land.gdshader` projects the world back into cell space, samples the coast formula shared with `core/grid.gd` and adds small ripples, moving clouds and meadow grain. Keep the shader extent, projection and elevation formula aligned when changing map size.
- `roads.gd` redraws textured segments when topology changes. `life.gd` rebuilds seeded scenery on revision or season changes. Completing a farm invalidates its neighbouring field art. Fields occupy open plots visually, so a player can place a road or building over them.
- `brush.gd` centralizes the atlas contract from [artwork](../../artwork/SPEC.md). Scenery, buildings and residents sort by foot position. Carrier coordinates interpolate along the assigned section using its last measured velocity. Hit testing, the following camera, route highlighting and sprite drawing share the same position function. The mill rotor follows actual production progress.

**Decision · 2026-12-16.** Share one draw list for small animated objects. Drawing is camera-dependent and disposable. The simulation owns time and all cargo changes.
**Decision · 2026-12-16.** Cache buildable plots by simulation identity, revision, building kind, road option and milestone unlocks. Each entry passes the same placement rules as the command. This keeps preview searches off the per-frame path. See the [placement checks](plans_test.gd).

## Sky and seasons

`weather.gd` derives dusk, night and precipitation from the same clock as production. Terrain receives shader uniforms. Sprites receive modulation. Additive night lighting and precipitation draw after the people. Reuse a radial texture for lamps and windows. Draw their halos together before the bright centers to limit draw calls across a large village. `art/sockets.gd` is generated from the house drawing pass so chimney and exposed window positions match the building geometry.

**Decision · 2026-12-16.** Use simulation time for the visual atmosphere. Pause and loading a checkpoint preserve the same sky. Weather leaves route duration and production unchanged.

## Work and sailing

**Decision · 2026-12-16.** [Workshop](workshop.gd) shares [equipment, operators and effects](bench.gd) with specialist workshops. It reads each recipe clock to position a machine, its materials and its operator. Freeze the illustrated phase on pause. The yard can still contain equipment when idle. In close-up, fade trees and buildings that obscure the workplace. Include a selected lodge's current tree in this test. Never alter placement, harvest access or game speed for a close-up. The [workshop gallery](../tests/workshop_gallery.gd) samples real production phases in a dense town.

**Decision · 2026-12-16.** Use a fixed station for each of the [harvest trades](harvest.gd). Interpolate the walk from the door during the first and last part of a batch. During work use eight joint positions per action, with the same base character walking and seated. Each piece of equipment has a separate frame for changes across the batch. The character's hands and tool share one drawing pass so they stay aligned. Use `scripts/gallery garden 0 --harvest` to inspect five stages for each trade.

`activity.gd` maps recipe progress to a trip toward a work area and back. Rebuild local tours on topology changes. Timber uses the saved trail and timing in [Woodland](../core/woodland.gd). [Forestry](forestry.gd) follows the tree anchor used for the real grove, projects each job phase and uses the lodge gate for the carrier handoff. Use short yard activity where scenery blocks access. Work animations never add stock. The mill rotor slows to a stop when inputs run out. The last confirmed sailing tick drives a ten-second ship departure and return. The separate shipyard launch tick drives a one-way 22-second departure. Both reconstruct their position from elapsed simulation time.

**Decision · 2026-12-16.** Sample 32 directions from each hut, quay or shipyard, checking the continuous depth beneath the middle and both ends of a hull. Cache the berth and travel vector when scenery changes. Choose in construction order and penalize lanes that come too close to an earlier vessel. This avoids reshuffling existing berths when the player starts another dock. It is a visual preference on crowded coves. [Fleet](fleet.gd) uses the same [crew](../../artwork/figure.mjs) as on land, plus projected wakes, rippled reflections and separate sail stages. The catch and visible crates track the simulation, with no second inventory. See the [fleet checks](fleet_test.gd).

Cull by vessel position so the camera can watch a ship beyond sight of the yard.

**Decision · 2026-12-16.** Draw stonework after the dirt road and only up to the midpoint of each adjacent segment. This matches the time saved on each half-crossing. The overlay shares the road revision cache.

**Decision · 2026-12-16.** [Husbandry](husbandry.gd) allocates up to three unbuilt plots to each farm, one per farm per pass. The first is the active crop. Smaller perimeter beds are decorative. The same recipe-clock fraction controls furrows, planted area, height and colour, the harvest edge, the worker and sheaves. Allow infill by moving the work onto a small bed beside the barn. The [rural tests](husbandry_test.gd) include a farm surrounded during a shift.

## Community textures

**Decision · 2026-12-16.** Pick the settlement texture explicitly in each scene, preview and illustration. A discovered neighbour keeps its own architecture, even after joining. Use the 48-frame bank length from the [generated measurements](../art/sockets.gd) for each community for the generated lamp and chimney offsets. The larger transparent frame protects dock planks and projecting eaves while keeping every foot and machine anchor fixed.

**Decision · 2026-12-16.** Use four slightly different stopping positions around a flag. Keep the driver and mule on the same side of each other through turns, with the animal on the street side at a door. The animal is a second selection target for its carrier. Put the follow marker below the worker and keep the figure visible through obstacles. The [crowd check](lanes_test.gd) samples traffic across ten minutes in a growing village. It bounds overlap of projected carrier bodies, independently of scene lighting or art.

**Decision · 2026-12-16.** [Construction](construction.gd) reads the real order, delivered goods and progress clock. The asset generator measures the highest painted row of every building. Reveal the final elevation in staggered courses behind three sizes of scaffold. This keeps styles and anchors consistent without another atlas of half-finished buildings. [Raising](../../artwork/raising.mjs) contains measured poses in a shared coordinate frame. The shoveller makes one pass per working second and the mounds sink under the blade. Use the share of assembly time for the ladder, hoist trips and the pivoting wall. The [site walkthrough](construction_test.gd) covers every community, including a free lodge, well, a fully supplied citadel, deliveries and a pause during work.

**Decision · 2026-12-16.** Use the actual painted rectangle, including projecting eaves, sails and jetties, to frame illustrations in small boxes. [Brush](brush.gd) unites the separate sails and mill body using the same hub as the working mill. Keep fixed world pivots for animation. This gives unusually tall and wide buildings different thumbnail scales without clipping them.

**Decision · 2026-12-16.** Calculate the winter blend from elapsed simulation seconds in [Landscape](landscape.gd). Sample the upper half of the seasonal sheet on clear ground, the lower half under snow and crossfade briefly at the start and end of winter. One slider covers both the shader terrain and foreground art. Scaffolding picks the closer bank. The [season walkthrough](seasons_test.gd) checks the timer and save restoration. With a rendered album it also compares the pixels before and after loading.

**Decision · 2026-12-16.** Interpolate movement in [March](march.gd) around the saved route, joining adjacent edges with a quadratic curve. Each pair gets its own progress and turns in map space before projection. Ease the first and last steps between the courtyard and encounter positions. Track the whole group with the camera. The [march checks](march_test.gd) measure consecutive positions and close approaches on eight routes in both directions. The visual interpolation never changes a delivery or departure time.

**Decision · 2026-12-16.** Use the [placement layer](plans.gd) for the survey marks and share its count with the HUD. Look up actual tree roots from the scenery pass. Recheck only the hovered lodge for current reservations and regrowth. The [prospecting check](prospect_test.gd) verifies the walk a woodcutter actually starts following a click.

**Decision · 2026-12-16.** Use the [same relic atlas](../../artwork/relics.mjs) in the council and on the expedition. Reveal the find during a dig or handover and put its emblem over the first traveller on a successful return. A losing party gets no emblem. Rendering a relic grants no benefit until the simulation resolves the return.

**Decision · 2026-12-16.** Use a separate [search atlas](../../artwork/finds.mjs) for the reed bed, ferry stones and bell garden. Project each lid around its back hinge. The saved mission clock selects the frame. Use a foreground fade for a nearby discovered landmark at 1.8× and above as well as when following the party, so a player can leave the camera still during the search. An inspected worker or building takes precedence. [Search checks](finds_test.gd) compare each paused, half-open scene before and after restoring the serialized state.

**Decision · 2026-12-16.** Let the generator export the column count and seasonal bank size with the building anchors. [Brush](brush.gd) calculates one source origin shared with partial construction. Eight columns keep both seasonal banks within 4096 pixels per side. The [seasonal checks](seasons_test.gd) verify dimensions, ordering and repeatable winter scenes.

**Decision · 2026-12-16.** Approach each meeting from the last bend of the [caravan](caravan.gd) route. The guide steps to the front of the exchange. Keep the returning guide between the animals on a livestock order. Extrapolate the last fraction of a tile at either door and ease into the courtyard, keeping constant space on the trail. The [train checks](caravan_test.gd) measure separation, heading and movement on short streets and at tight bends. Draw one icon per commodity, with exact counts in the council. The [movement check](march_test.gd) follows each animal and the guide separately, and the [allied visit](../interface/partners_test.gd) exercises a real delivery.

**Decision · 2026-12-16.** Let [Games](games.gd) read the same per-round result as the simulation. Pull the ribbon over the winning line late in each round. The display has no random stream or medal counter of its own. Use [the march positions](march.gd) to move the chosen guards out to the rope and back. The team order fixes positions along the rope. Each participant keeps their own origin.

The [festival replay](festivals_test.gd) follows a fifth round, a full visiting team and the return of a second mule. It uses the same [paused frame comparison](../tests/play_scene.gd) as the treasure scenes. With a rendered album it checks every pixel before and after restoring the serialized state.

**Decision · 2026-12-16.** Use the [party bounds](visits.gd) in both the landscape and lighting passes. Fade foreground buildings and trees in close-up. Extinguish bright window and flag highlights in the faded meeting hall so the travellers stay visible. A player inspecting a workplace or carrier keeps focus there. [The livestock run](festivals_test.gd) covers a guide and two animals passing behind the hall with a stationary camera.

**Decision · 2026-12-16.** Use a shared [yard sheet](craft.gd) for trades where people use the same tool or hold the same object. Draw contact points and clothing at the same time as the object. Each community has its own frames. The first is idle and the rest follow recipe progress. A longer sequence of frames costs texture space and lets the saw carriage move independently of the fixed posts. Two sawyers lift the separated planks together.
