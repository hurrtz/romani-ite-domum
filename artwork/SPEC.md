# Art direction — Spec

Draw each asset from original shapes on an integer pixel lattice. Use a dark warm contour, sunlit upper left facets, cooler shadows, lively silhouettes and small activity cues. Turquoise roofs and vermilion tiles anchor the village. Keep working figures visible against ochre roads. Assets are transparent and independent of terrain.

## Pipeline

Run the Node drawing scripts from the repository root. [Check art](../scripts/check-art) rebuilds the atlases away from the working tree, checks each frame for transparent margins, and compares textures and anchors with the committed files. `pixels.mjs` owns the lossless RGBA encoder, deterministic brush randomness and drawing primitives. Commit source, generated textures in `game/art/` and Godot import metadata together. Check the sheet and a game frame with nearest filtering after changing scale or anchors.

| Script | Texture | Cell and origin |
| --- | --- | --- |
| `node artwork/daybreak.mjs` | The [sky and water](bay.mjs), [headland](headland.mjs) with its [harbour](haven.mjs) and [balcony](balcony.mjs) each span 1120 × 528 with a one-pixel transparent gutter. Compose around the central 720 × 450 at 2×. The [travellers](travellers.mjs) have sixteen 208 × 144 frames. The [lettering](lettering.mjs) is a 302 × 80 sign with bevelled capitals. |
| `node artwork/buildings.mjs` | `houses.png` and `houses_{saffron,fjord,jade}.png` plus their `_rear` views | Two banks of 9 × 9 logical frames per community at 208 × 240, trimmed at two pixels per world unit. Buildings 0–13 and site 14 pivot at (104,184). Windmill sails 15 rotate around (104,144). Frame 16 holds the shipyard and 17–19 show the Skylark with an open hull, furled rig and full sail. Frames 20–37 are the additional industries and garrisons drawn by `workshops.mjs`. Frames 38–39 show a cache and a meeting hall. Frames 40–47 cover [clay, salt and fruit processing](harvest.mjs). Frames 1–5, 8, 48 and 60 belong to the [opening village](village.mjs). The remaining frames from 49–63 cover the [hunting, olive, store and quartermaster yards](hinterland.mjs). Frame 64 is the [village exchange](shopfront.mjs). Frame 65 houses the [courtyard families](courtyard.mjs). Frames 66–80 hold the [15 new businesses](district.mjs), in the order exported in `sockets.gd`. The same brush pass emits `sockets.gd` for lamps, smoke, roof heights and visible bounds relative to each pivot, plus `lamplight.png` for all lit openings, `doors.png` for the moving leaves and `standards.png` for windblown flags. |
| `node artwork/tools.mjs` | `instruments.png` and `equipment.gd` | 7 × 9 tools on transparent 48-pixel cells in the order of the [Hall inventory](tools/sources.json). |
| `node artwork/printworks.mjs` | `reedcutting`, `pulping`, `pigments`, `typesetting` and `bookbinding` | 144, 128, 128, 144 and 160 frames per shore. Keep the deckle, mould, paper and printed ink in the workers’ hands between machines. |
| `node artwork/wheel.mjs` | `waterwheel.png` | 32 steps between spokes for each shore. Locate each wheel at the measured axle of its mill. |
| `node artwork/dyers.mjs` | `madder`, `dyepots`, `tailoring` and `pennants` | 160, 144, 160 and 144 frames per shore. Move the fabric with both workers at the vat. Use each shore’s crest on its pennants. |
| `node artwork/copper.mjs` | `verdigris`, `casting`, `compasses` and `charting` | 176, 144, 176 and 192 frames per shore. Match the ore, paired bars and compass needles to their finished goods. |
| `node artwork/festival.mjs` | `tarts` and `recital` | 128 and 224 frames per shore. Use the exported places to put the supplies for the chosen gathering on the table. |
| `node artwork/cabinetry.mjs` | `chairs.png` and `casks.png` | [Yard](yard.mjs) banks of 160 and 144 frames. The boards and hoops move with the hands. The final [chair and cask](trade-props.mjs) match the ones on the road. |
| `node artwork/ironwork.mjs` | `molten.png` and `fittings.png` | Blow, turn and flatten glass into a window, or hammer three iron straps on the block. The held tools follow the joints across 160 and 144 frames. |
| `node artwork/binding.mjs` | `salting.png` and `saddles.png` | Draw salt from a bowl and bind the cut for hanging. In the saddlery stitch a leather collar, fit brass plates and finish the harness. |
| `node artwork/oil-trade.mjs` | `sifting.png` and `gathering.png` and `oilpress.png` | A spade and sieve fill the shared sand basket. Two people water the olives and collect them in a net. A pair works the mill and fills a [glazed jar](harvest.mjs). |
| `node artwork/bazaar.mjs` | `bazaar.png` | A shopper pays in shells and pushes two parcels away on a handcart. Export the axle position alongside the staff footprints so both parcel labels move with the wheel. |
| `node artwork/merchants.mjs` | `expeditions.png` and `weighing.png` | Lay out the bread, salted meat and oil, bind into a pack. At the merchant’s table leave space on the balance for the [actual goods](../game/view/workshop.gd), weigh, pay and seal. |
| `node artwork/plumes.mjs` | `plumes.png` | Four 64-frame curves of rising smoke and steam. Resolve the combined density and light of the individual curls at two pixels per world unit. Logical 72 × 72 with the mouth of the chimney at (19,65). |
| `node artwork/porches.mjs` | `porches.png` | Twenty-two 32-frame rows in each [community bank](porches.mjs). Three residents eat the actual serving of cured meat, fresh meat, fish or bread, with a plain bowl for an unidentified portion from an earlier save. They read or knit. The storekeeper records freight on the ledger. |
| `node artwork/sawing.mjs` | `sawing.png` | 128 × 72 with pivot (64,53), sixteen across. Four banks of 80 frames. Frame zero in each bank shows the empty station. The [yard routines](yard.mjs) put each worker and the object they handle in a shared coordinate system. |
| `node artwork/brewing.mjs` | `brewing.png` | Four banks of 160 [yard](yard.mjs) frames. Pours rotate around the grip and a second brewer tends the fire while the paddle follows the surface. The two mugs correspond to the real batch yield. |
| `node artwork/tanning.mjs` | `tanning.png` | Four banks of 128 [yard](yard.mjs) frames, from the rinse through tying, scraping and rolling. Each tanner carries away a roll. |
| `node artwork/raising.mjs` | `raising.png` | Four banks of 288 [yard](yard.mjs) frames. A two-way shovel cycle, a crank operator, a mason, a roofer drawing cargo off a steady tray and a pair of [carpenters](walls.mjs). Rotate each wall about its sill. Once upright, carry and turn the whole frame on the ground plane. The last of 96 poses for each side holds the bare section in place. |
| `node artwork/forester.mjs` | `forester.png` | Four banks of 96 frames at 80 × 64 with pivot (40,49), sixteen across. Four walking directions, digging, bedding a sapling and watering its roots. Match the root to (13,−2) relative to the worker. |
| `node artwork/helpers.mjs` | `helpers.png` | Four banks of six work cycles at 80 × 64 with pivot (40,49). Bellows, spinning wheel, scales, serving tray, rigging and kitchen bench. Sixteen poses per cycle. |
| `node artwork/materials.mjs` | `materials.png` | Eight individual pieces on a 44 × 40 stage with pivot (22,32). Reuse the transported log, window and chair designs. Show the real stock at a building plot. |
| `node artwork/scaffold.mjs` | `climbers.png` | Four banks of paired [climbers](climbing.mjs) with eight poses per step. Record the artist’s body offset in [rungs](../game/art/rungs.gd). Plant the diagonal hand and foot together through each step. |
| `node artwork/scaffold.mjs` | `scaffold.png` | Logical 176 × 184 at (88,132), trimmed at two pixels per world unit. Eight pieces per row for three heights and winter views. Use [framing](framing.mjs) for the exposed planks, bracing, hoist and tied joints. The [layout](../game/art/scaffold_layout.gd) keeps the ladder rails and platforms aligned with the [builders](../game/view/construction.gd). |
| `node artwork/nature.mjs` | `nature.png` | Two banks of 40 frames trimmed at two pixels per world unit. Logical 128 × 160 with pivot (64,128). [Regional plants and driftwood](undergrowth.mjs) in 0–5, 10, 12 and 14. Wild roses in 13. Granite faces in 6–7 and 16–21 come from [outcrops](outcrops.mjs). Rubble, shrubs and grass in 8–9, 11, 15 and 22–23. [Meadow plants](meadow.mjs) fill frames 24–39, from spring wildflowers to frost. |
| `node artwork/tracker.mjs` | `tracker.png` | Four banks of 144 frames at 80 × 64 with pivot (40,49), sixteen across. Walk, carry a parcel, read tracks, bind a hide and unload. |
| `node artwork/wildlife.mjs` | `wildlife.png` | 80 × 72 with pivot (40,62), sixteen across. Stag, hind and hare each have four rows for alert ears, grazing, walking and running. Follow the shoulder, hock and hoof independently through each stride. |
| `node artwork/pasture.mjs` | `furrows.png` and `animals.png` | 64 field phases in 128 × 96 frames, pivot (64,63). 64 × 64 livestock and wildlife, pivot (32,46). Eight frames per gait, coat or species. |
| `node artwork/people.mjs` | `aurelia.png`, `saffron.png`, `fjord.png`, `jade.png` | Trimmed atlas at two pixels per world unit. Logical 48 × 48 with pivot (24,43). Eight frames for each of four directions across. Two adjacent banks of twelve roles. Seven poses for each role down. A total of twelve carriers, four guards and eight specialist workers per community. The pose order matches `brush.gd`. |
| `node artwork/games.mjs` | `games.png` | Trimmed at two pixels per world unit. Logical 48 × 48 with pivot (24,43). Match the order of the four guard portraits. Each direction has eight frames of bracing and pulling. Place both hands on the rope at (0,−12) relative to the foot line. |
| `node artwork/woodland.mjs` | `grove.png`, `timber*.png` | 20 species with two forms each. Standing trees and stumps are logical 160 × 160 frames, pivot (80,132). The felling banks use 240 × 208 frames, pivot (70,138). Ten stages of fall, six trimming, repeated in each direction and for snow. |
| `node artwork/residents.mjs` | `goods.png` | 40 × 40 cells with transparent gutters for goods and interface icons. Slots 0–15 are the original village goods and tools. Slots 16–28 cover the new workshops, then a shield, treasure and treaty. Keep trading shells visually distinct from gold coins. Frames 32–39 cover [pottery and food](harvest-goods.mjs). Frames 40–43 show [medals, panniers, a rope and scales](exchange.mjs). Frames 44–55 show the [new wares, sapling and tracks](trade-goods.mjs). Use frames 56–69 for [fair goods](wares/sources.json), frame 70 for a rosette and frame 71 for a lyre. |
| `node artwork/stations.mjs` | `stations.png` | 8 × 40 frames of 80 × 64 with pivot (40,49). First 24 frames for feed bed and saw, hides, boiling kettle, cattle, carts and finishing equipment. [Harvest tools](harvest-tools.mjs) add 40 more. Then four banks of eight [craft gestures](harvest-workers.mjs) with eight frames each. Keep tool grips and the nearest hand on the same joint track. |
| `node artwork/lifting.mjs` | `lifters.png`, `grips.png` | Lifters and near arms trimmed at two pixels per world unit. Logical 48 × 48 with pivot (24,43). Twelve porters per community. Eight steps and four lift positions per direction. |
| `node artwork/freight.mjs` | `freight.png` | Ten columns for the [heavy goods](../game/view/freight.gd), each on a 72 × 68 stage with pivot (36,34). Thirty-two views over a half turn. Reuse the same load for hands, saddle and ground. |
| `node artwork/roads.mjs` | `mules.png` and `flags.png` | Eight frames across for each of four directions or communities. The lower four mule rows carry a quilted harness. Mule frames are 64 × 56 with pivot (32,45). Standards are 48 × 48 with pivot (14,43). Both use two pixels per world unit. |
| `node artwork/shipbuilding.mjs` | `shipbuilding*.png` | One 144-frame bank per bearing and community, pivot and dimensions as for the fleet. Draw the [keel, rising ribs and stepping masts](shipwright.mjs) on the same curves used by the finished [hull](hull.mjs). Record 64 tackle points per bank for the moving guy line. |
| `node artwork/longshore.mjs` | `riggers*.png`, `dockgear.png` | Six 16-frame roles on an 80 × 64 stage, pivot (40,49). Reuse the cast, keep each station at the same foot position and draw the same winch, trestle and bench between shifts. Draw the packet, cart, pulleys and timber slings separately. |
| `node artwork/fleet.mjs` | `fleet_{aurelia,saffron,fjord,jade}.png` | Trimmed at two pixels per world unit. Logical 208 × 192, pivot (104,151). Eight frames across, rising and falling bearings for the empty skiff, crewed skiff, casting, sailing trader, loading trader, keel, rigging, Skylark and [reeling in a fish](fishing.mjs). |
| `node artwork/cabinet.mjs` | `cabinet.png` | 192 × 154 shelf for empty, identified and collected relics. Align the selected object with the centre of its setting. Round colour offsets before packing RGB to prevent fractional values from affecting the next channel. |
| `node artwork/finds.mjs` | `finds.png` | 128 × 112 with pivot (64,85). Ten lid frames along a projected hinge, three landmarks, then winter duplicates. |
| `node artwork/soundings.mjs` | `soundings.png` and `vellum.png` | 292 × 302 for the decorated sea under the five plotted islands and 292 × 98 for the letter paper. Draw both at 2×. |
| `node artwork/keepsakes.mjs` | `keepsakes.png` | Five centred 96 × 96 chapter gifts in [route order](../game/core/lanterns.gd). Each represents an exchange on that island, from the first lantern to the pennant of the Skylark. |
| `node artwork/relics.mjs` | `relics.png` | 72 × 72 centred finds in [landmark order](../game/core/landmarks.gd), then the seal of the four shores. |
| `node artwork/icon.mjs` | `icon.png` | Mac lighthouse and breaking wave emblem, 128 × 128. |

**Decision · 2026-12-16.** Use seeded drawing code to keep proportions, colors and texture reproducible. Different craft silhouettes and props share one projection. Animate mechanical parts separately so their movement can follow workshop state. Add a one-pixel light rim along the upper and left edges of working people where their outfits blend into timber or earth. Ignore translucent neighbours so one highlight can never spread into the next.

**Decision · 2026-12-17.** Draw the main [cast](citizen.mjs) at two pixels per world unit. Keep the scale of doors, paths and workbenches. Use the same [local identity](identity.mjs) and palettes through each costume change. Solve [feet, shoulders and grips](posture.mjs) together. Opposing arms and legs, a higher passing knee and a planted heel clarify the stride from both directions. Shade the [joints and boots](limbs.mjs), [folds, collars and tools of the trade](tailoring.mjs) and [three-quarter faces](profiles.mjs) at this density. Emit `hands.gd` from the same track so a tow line and hand tool keep contact. The four detailed cast sheets take about 221 MiB decoded. Use [trimmed poses](#trimmed-poses) to stay within the texture budget.

## Settlements

**Decision · 2026-12-16.** Use four architectural vocabularies and a shared workshop apron. The [facade generator](architecture.mjs) uses arches, stone columns and tile or patina roofs for Aurelia, earthen terraces and indigo sunshades for the Saffron League, timber courses, crossed gables and turf or shingles for the Fjord Clans, and bracketed roofs, latticework and lanterns for Jade Rivers. Hull and rigging in [hull.mjs](hull.mjs) share the same projected deck for the catalogue previews and live vessels. A high square sail, striped lateen, broad striped sail or ribbed fan gives each fleet a visible signature. Place the [deck fittings, crew and rails](deck.mjs) on the same curves as the hull. Keep a working line on the forward mast and stitch the canvas in the coordinates of the moving fabric. Leave clearance between the lower sail and the lookout. Keep the four fictional settings consistent across houses, work yards, landmarks, fortifications, the selection cards and the building menu.

**Decision · 2026-12-16.** Use a second bank in each seasonal atlas for snow. The [winter drawing pass](winter.mjs) tracks the final exposed pixels as the roof, foliage and later objects are painted. Overlaying a door, window or chimney removes those pixels from the roof. Split the original sheets halfway down before packing. All pivots and silhouettes match, including the cut timber frames. This increases texture memory and avoids making the renderer infer snow placement from sprite colours.

**Decision · 2026-12-17.** Build [ramparts](rampart.mjs) around the sentry stations. Project a front-facing timber gate beneath the key stone. As the leaves swing in, show the floor behind the sill. Keep the same bearings for both garrisons and preserve room for a seventh guard on the upper landing of the citadel.

**Decision · 2026-12-17.** Hang a [bronze bell](bells.mjs) in the Hall. Save 33 throws of the bell and tongue in `belfry.png`. Export its pivot with the elevation to locate the [sound](../game/audio/work.gd) in the same place as the animation.

**Decision · 2026-12-17.** Project the [watch towers](lookouts.mjs) as tapered square, octagonal or round walls. Reuse the same section for the stone courses, arched slit windows, cornices and metal-framed lantern rooms. Put raised seams on the roofs. Mark individual panes and the caps separately for evening light and drifting snow. Keep the existing flagpole, mill and beam anchors.

**Decision · 2026-12-17.** Share the [chair, cask, glass and hod](trade-props.mjs) between the workshop and the lifting team. Render stave lines, an iron hoop, packing battens and the reflection on glass at the same detail as the workers' hands. Add the pole and slings only for transport.

**Decision · 2026-12-17.** Turn a [cylindrical trunk](bark.mjs) in ground space. Intersect each camera ray with the bark and end grain. Use the same wood for [woodpiles](piles.mjs) and the 128 projected poses of `stockwood.png`. Keep a bare timber rack beside the working lodge. Its load comes from the game.

**Decision · 2026-12-17.** Pin the shoulders of [garments and cloth](textiles.mjs) to the same rope drawn on the building. Let the hems move later than the shoulders. Save sixteen stages of motion per load and bank in `lines.png`. [The porch check](../game/view/porches_test.gd) follows a full rack of six bolts through reservation, pickup and restore.

**Decision · 2026-12-17.** Draw [wall finishes](facing.mjs) in each wall’s own plane. Use alternating courses of cut stone, limewash, ribbed boards or earthen render behind the glazed openings. Give the pilasters their own cast shadows and train flowering vines up some exposed corners. The doorway mask and glass are collected after any foreground decorations, so a hidden opening stays hidden in every season.

**Decision · 2026-12-17.** Repaint the back of the house in [the same pass](buildings.mjs) as the street side. Make the secondary entrance of a compound a window. On rear walls, replace front steps and gates with windows, plank walls, balconies or solid ramparts. Collect lights, bounds, height and flues for each view. Shared roof flags and bells keep their pivots. Reflect each elevation in play for the other two directions.

**Decision · 2026-12-17.** Preserve each pair of doors and its threshold in the [entrance generator](threshold.mjs). Rotate the two leaves into a dark room or slide them apart in Willow Cove. Keep overhanging trim and foreground walls by intersecting the projection with the visible surface. Pack eight stages in `doors.png`. A severely obscured doorway stays closed.

**Decision · 2026-12-17.** Mount [eight poses](standards.mjs) on each building mast using the [same embroidery](heraldry.mjs) as on the roads. Preserve any foreground roof by masking each flag as the rest of the house is painted. Reuse identical frames. Account for the longest reach in the preview and verify all phases with [frame checks](../game/view/frames_test.gd).

**Decision · 2026-12-17.** Keep a [light mask](lamplight.mjs) for glass, lanterns and furnaces. Preserve the final material at each dot. A later grille or roof covers the light. Anchor a soft glow to a surviving pixel and exclude fully screened panes. Reuse the saved mask for both snowy and ordinary buildings.

**Decision · 2026-12-17.** Render the [roof coverings](roofing.mjs) one projected column at a time. Sample in local roof coordinates so staggered boards, overlapping metal scales, clay channels and glazed ribs follow their support even over a curved slope. Preserve the fabric and tile shadow underneath a Saffron League sunshade. Keep the extra work offline and reuse the covered surface to place snow.

**Decision · 2026-12-17.** Draw walls, blades and masonry with [two nib sizes](masonry.mjs). Both work in the original plot coordinates. Store one trimmed atlas per community so drawing finer joinery does not require the other three banks resident on a new island. Extract the full visible rectangle to the half-unit and round heights up for the last course of scaffolding. Keep each winter view on the same footprint and [verify it](../game/view/seasons_test.gd).

**Decision · 2026-12-17.** Fit a 32-pixel entrance to the villagers. Use [joinery](joinery.mjs) to draw double doors, a three-step sill, mortised hinges, panes and bays full of stores. Project the [glazing and grilles](glazing.mjs) with the surrounding woodwork. Keep shelves, flowers and sills in front of the glass. [Shadows and wear](eaves.mjs) follow each projection, even for reflected walls. The local light points are derived from the finished elevation. Draw [flues](chimneys.mjs) with a shaded brick course and a collar. Cast a short shadow onto a previously covered roof. Fail the art build if a later roof covers a chimney mouth. Keep the citadel's three upper stations and four ground stations aligned with the [guard positions](../game/view/march.gd).

**Decision · 2026-12-17.** Draw the [exchange](shopfront.mjs) with a striped awning and a suspended shell on a dark field. Keep the lower apron clear for a customer, seller and counter. The four roofs, the scalloped canvas and the lamps use the usual material passes. Derive the number of frames in a bank from the generated [measurements](../game/art/sockets.gd).

## Artwork in motion

**Decision · 2026-12-17.** Compose a workshop on a [stage](stage.mjs). Work surfaces, products and grips remain in world units. The people and hands that cross in front of those products use two pixels per unit. The same applies to the porch, scaffold, tracker and forester. All workshop sizes above are logical, before doubling, trimming and sharing identical poses. A batch or building stage selects a frame in one of four banks. Display the tools alone at rest.

Let a fixed grip move the shoulder first, then turn the upper body and bend both knees. Keep the elbow on the perpendicular bisector of the upper arm and forearm, turning in depth when a hand crosses the chest. The art check bounds the projected length between joints, including the hidden arm and seated poses. Change the stance or move the tool when a reach would overextend the arm.

## Trimmed poses

Use [the atlas writer](atlas.mjs) when transparent space or repeated poses would dominate a sheet. Draw a whole frame with its normal grid and pivot, then remove transparent margins, share equal pixels, sort by height and place into rows with a gutter. Commit both the texture and the generated `*_atlas.gd` table with their import identifiers. The first integer of each pair holds the texture origin in bits 0–11 and 16–27. The second holds the low bytes of the local x, y, width and height. The four ninth bits sit in bits 12–15 of the first integer. This fits an atlas 4096 pixels across and 512-pixel frames with gutters. Densities other than one scale the cell and pivot together. `scripts/check-art` compares every pose with its packed pixels as well as rebuilding the committed files.

**Decision · 2026-12-17.** Split each large workshop and construction sheet into four PNGs, one per community. The base name is Aurelia. Append `_saffron`, `_fjord` or `_jade` to the others. All four share a table with `PER_BANK` logical frames per file. This keeps the renderer's pose numbering stable and makes the memory cost depend on the sites present. The extra margins and separate compression cost a little more disk space.

The [yard writer](yard.mjs) records foot positions in each packed table’s `CAST`, keyed by actor and frame inside one community. All four casts must agree. Record a null when offstage. Stop the art build on a duplicate person. [Frame checks](../game/view/frames_test.gd) verify that every occupied workstation in a recipe has one illustrated worker throughout. Keep changes in a worker’s position below 4.5 world units between recipe poses, including the handoff within a batch.

Generate [crown profiles](../game/art/crowns.gd) from the [standing trees](woodland.mjs). Each tree has one trunk at the saved planting point. Ignore the shadow when recording the width of each eight-pixel strip. Winter and summer share a profile.

**Decision · 2026-12-17.** Give the [building crew](tradesmen.mjs) six distinct silhouettes and tools. Keep their height, dress, face and head covering through [levelling and framing](raising.mjs), [climbing](climbing.mjs) and walking. Use one walking and one resting cycle per tool and direction. Rotate each hanging tool around the near grip and draw the fingers last.

## Regional woodland

**Decision · 2026-12-17.** Model the forks, branches and clusters of foliage of each tree once. Re-project the same tree for either felling direction. Carry the wood from the cut to a single cleaned, loadable log. Keep the stump at its own root. Let the individual leaf masses catch snow while keeping the bark exposed. Give each landscape its own assortment of trees. Preserve the seed, root and silhouette through a season change.

**Decision · 2026-12-17.** Use two physical pixels per world unit. Keep common standing trees together. Trim each type’s falling poses in its own [bank](atlas.mjs) before generating the next one. This bounds the scratch memory needed to render full sized trees. Load only the falling trees needed for logging on the island.

The [tree models](arboretum.mjs) use east, depth and height in world units. The [painter](boughs.mjs) rotates the stem about the cut and projects individual branches and tufts. The canvas mirrors a leftward fall. Mirror the model once before projection in that case to preserve the direction of lean, branch attachment and the lit side of the tree.

**Decision · 2026-12-17.** The [woodcutter](felling.mjs) carries a tool to the tree and steps back holding it while the trunk falls. Render two 24-frame swings per community and two walking directions plus a short step back. Paint both hands over the haft and align the blade on pose 15. Record the point of contact in the [atlas](../game/art/felling_atlas.gd) for comparison with the standing and fallen timber.

## Courtyard homes

**Decision · 2026-12-17.** Use the four existing cottages as style references for a middle home. Keep the four selected original PixelLab Pro Flash frames in [homes](homes/) as immutable inputs. These are native 240 × 248 RGBA sprites with no resampling at import. Use the same half-pace drawing grid, source colour and shading throughout construction. [Source pixels](source.mjs) decode offline. [Each facade](courtyard.mjs) has hand-mapped eaves for snow, uncovered chimney, glass or lanterns, door leaf, ground shadow and sill. The weather, hearth, door and lighting systems apply as for the other homes.

The generation used a two-storey home, balcony and laundry, with the door on the right face. The four themes were stucco with terracotta, earthen walls with woven awnings, timber with sod, and jade tiles with lanterns. The durable sources are the PNGs. Generating new images would change the anchor positions.

| Community | Frame | PixelLab image |
| --- | --- | --- |
| Aurelia | [aur.png](homes/aur.png) | `bdbbd954-0d03-56b2-9d33-bb74b4f73a09` |
| Saffron League | [saffron.png](homes/saffron.png) | `840e404b-aaab-58f4-a55e-f1c481afcee9` |
| Fjord Clans | [fjord.png](homes/fjord.png) | `2156b26a-0aea-5b82-818f-d0af9f1adc6d` |
| Jade Rivers | [jade.png](homes/jade.png) | `cf34e62b-179a-5161-8eb7-9118808a9705` |

## Tools at the Hall

**Decision · 2026-12-17.** Give the Hall's 63 types of equipment an identifiable silhouette at inventory size. Keep the tool kit trade good distinct from the fitted tools a resident can carry. Use [local sources](tools/sources.json) commissioned via PixelLab with the village's existing kit as the style reference. [Assemble](tools.mjs) the selected transparent 48-pixel sources and the matching key order offline. Run `node artwork/tools.mjs` to rebuild these assets. Verify the sheet, margins and key order with `scripts/check-art`.

## The island fair

**Decision · 2026-12-17.** Match each [district](district/sources.json) to the cottage built on that shore. The 60 transparent 240 × 248 sources are original PixelLab Pro Flash generations using the four local cottages as guides to scale and lighting. Keep these full resolution files and their provenance local. Use the same [measured projection](elevation.mjs) as the courtyard home for weather, illumination and doors. Use a [shop window](shopbacks.mjs) and a display on the back elevation to cover both door and stairs. Preserve the existing residents and their appearance.

Give each of the 14 new products a silhouette that can be read on a flag. Keep the two event symbols in the [same inventory](wares/sources.json). These are selected transparent 40 × 40 illustrations generated with the existing village tool crate as a style reference. No service is contacted during an art build or a game.

## Harbour Hall

**Decision · 2026-12-17.** Give the settlement’s central store a visible trading wing, a broad footprint and a bell tower above the other roofs. Preserve the entrance square, streets, bell and storage behaviour. Fit the [four original PixelLab elevations](harbour/manifest.json) with [individual roof, glass, lantern, flag, chimney, bell and door measurements](harbour.mjs). Use the same light and snow treatment as the surrounding homes. Leave closed walls and a working balcony on the back.

Keep each [winter roof](winter.mjs) anchored to the previous building grid so that making room for the Hall does not move the snow on a neighbouring cottage. Use the local origin for landmarks. [Check](../game/view/hall_test.gd) the outline against the actual game at play scale, click high and low on the structure and inspect the open doorway, reverse view, lights and winter roof.

## The first street

**Decision · 2026-12-17.** Use the [32 original village drawings](village/manifest.json) for the cottages, terraces, lodge, forester, stonecutters, wheat farm, sawmill and fishing hut. Match each to the cottage palette of its community. Preserve a clear increase in both width and height from the cottage through the courtyard house and terrace to the Hall. [Test the hierarchy](../game/view/village_test.gd) in every direction.

[Measure](village.mjs) the door, glass, lanterns and any chimney on the source pixels. Use the same measurements for the lit room and the moving door. Reserve separate space for [washing](textiles.mjs) and equipment. Repaint the wall and steps for a rear view. At the quarry, remove the static cable and store the location of the pulley so a real load can move underneath it. Retain the actual jetty and boat route at the fishing hut.

## Workshops by the shore

**Decision · 2026-12-17.** Register each [shoreline drawing](shoreline/manifest.json) in the corresponding [mill and cloth](shoreline.mjs) or [waterfront](waterfront.mjs) measurements. Position the complete building around a single sill and the same apron as the surrounding [street](street.mjs). Mark the spindle, oven mouth, pulley, trough and lantern room in source coordinates. Retain the open sides of the well under its canopy. Mark the cloth line and both of its posts together. Give trading quays a cargo platform while leaving room for the jetty to reach the actual berth.

Keep the millstone [and hopper](grist.mjs), [baker’s board](bread.mjs), [spindle and loom](weavery.mjs) and [water bucket](waterworks.mjs) separate from the masonry. Use the existing crew artwork. Draw hands on the same coordinates as the prop and return the actual foot positions for selection. Use `scripts/check-art` to reproduce the frames from the local sources.

**Decision · 2026-12-17.** Carry the architecture of each coastline through [the four levels of the watch, training ground and quartermaster](garrison/manifest.json). Keep the original PixelLab inputs at native density. Distinguish the low palisade, the tower, the walled fort and the higher keep. Leave space for two sentries on the fort and three on the upper walls of the citadel. At the barracks put the practice target in view. Keep the packed cases at the quartermaster distinct from a shop counter.
