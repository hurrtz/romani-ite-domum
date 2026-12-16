# Art direction — Spec

Draw each asset from original shapes on an integer pixel lattice. Use a dark warm contour, sunlit upper left facets, cooler shadows, lively silhouettes and small activity cues. Turquoise roofs and vermilion tiles anchor the village. Keep working figures visible against ochre roads. Assets are transparent and independent of terrain.

## Pipeline

Run the Node drawing scripts from the repository root. [Check art](../scripts/check-art) rebuilds the atlases away from the working tree, checks each frame for transparent margins, and compares textures and anchors with the committed files. `pixels.mjs` owns the lossless RGBA encoder, deterministic brush randomness and drawing primitives. Commit source, generated textures in `game/art/` and Godot import metadata together. Check the sheet and a game frame with nearest filtering after changing scale or anchors.

| Script | Texture | Cell and origin |
| --- | --- | --- |
| `node artwork/buildings.mjs` | `houses.png` and `houses_{saffron,fjord,jade}.png` | Two banks of 8 × 6 frames per community at 160 × 176. Buildings 0–13 and site 14 pivot at (80,128). Windmill sails 15 rotate around (80,88). Frame 16 holds the shipyard and 17–19 show the Skylark with an open hull, furled rig and full sail. Frames 20–37 are the additional industries and garrisons drawn by `workshops.mjs`. Frames 38–39 show a cache and a meeting hall. Frames 40–47 cover [clay, salt and fruit processing](harvest.mjs). The same brush pass emits `sockets.gd` for lamps, smoke, roof heights and visible bounds relative to each pivot. |
| `node artwork/scaffold.mjs` | `scaffold.png` | 176 × 184 at (88,132). Six pieces per row for low, medium and tall jobs. Keep beam heights, widths, hoist and sign anchors aligned with [construction](../game/view/construction.gd). |
| `node artwork/nature.mjs` | `nature.png` | Two banks of 4 × 10 frames at 128 × 160. Pivot (64,128). Trees 0–5, meadow 8–11, sign 12, ship 13, flock 14 and grass 15. Granite faces in 6–7 and 16–21 come from [outcrops](outcrops.mjs). Rubble and low shrubs occupy 22–23. [Meadow plants](meadow.mjs) fill frames 24–39, from spring wildflowers to frost. |
| `node artwork/pasture.mjs` | `furrows.png` and `animals.png` | 64 field phases in 128 × 96 frames, pivot (64,63). 64 × 64 livestock and wildlife, pivot (32,46). Eight frames per gait, coat or species. |
| `node artwork/people.mjs` | `aurelia.png`, `saffron.png`, `fjord.png`, `jade.png` | 48 × 48 with pivot (24,43). Eight frames for each of four directions across. Two adjacent banks of twelve roles. Seven poses for each role down. A total of twelve carriers, four guards and eight specialist workers per community. The pose order matches `brush.gd`. |
| `node artwork/nature.mjs` | `timber.png` | Ordinary and winter banks for six tree types, ten steps of accelerating fall and six trimming stages. 208 × 192 frames, pivot (60,133). |
| `node artwork/residents.mjs` | `goods.png` | 40 × 40 cells with transparent gutters for goods and interface icons. Slots 0–15 are the original village goods and tools. Slots 16–28 cover the new workshops, then a shield, treasure and treaty. Keep trading shells visually distinct from gold coins. Frames 32–39 cover [pottery and food](harvest-goods.mjs). |
| `node artwork/stations.mjs` | `stations.png` | 8 × 40 frames of 80 × 64 with pivot (40,49). First 24 frames for feed bed and saw, hides, boiling kettle, cattle, carts and finishing equipment. [Harvest tools](harvest-tools.mjs) add 40 more. Then four banks of eight [craft gestures](harvest-workers.mjs) with eight frames each. Keep tool grips and the nearest hand on the same joint track. |
| `node artwork/roads.mjs` | `mules.png` and `flags.png` | Eight frames across for each of four directions or communities. Mule frames are 56 × 48 with pivot (28,40). Standards are 48 × 48 with pivot (14,43). |
| `node artwork/fleet.mjs` | `fleet_{aurelia,saffron,fjord,jade}.png` | 208 × 192, pivot (104,151). Eight frames across, rising and falling bearings for the empty skiff, crewed skiff, fishing, sailing trader, loading trader, keel, rigging and Skylark. |
| `node artwork/cabinet.mjs` | `cabinet.png` | 192 × 154 shelf for empty, identified and collected relics. Align the selected object with the centre of its setting. Round colour offsets before packing RGB to prevent fractional values from affecting the next channel. |
| `node artwork/finds.mjs` | `finds.png` | 128 × 112 with pivot (64,85). Ten lid frames along a projected hinge, three landmarks, then winter duplicates. |
| `node artwork/relics.mjs` | `relics.png` | 72 × 72 centred finds in [landmark order](../game/core/landmarks.gd), then the seal of the four shores. |
| `node artwork/icon.mjs` | `icon.png` | Mac lighthouse and breaking wave emblem, 128 × 128. |

**Decision · 2026-12-16.** Use seeded drawing code to keep proportions, colors and texture reproducible. Different craft silhouettes and props share one projection. Animate mechanical parts separately so their movement can follow workshop state.

## Settlements

**Decision · 2026-12-16.** Use four architectural vocabularies and a shared workshop apron. The [facade generator](architecture.mjs) uses arches, stone columns and tile or patina roofs for Aurelia, earthen terraces and indigo sunshades for the Saffron League, timber courses, crossed gables and turf or shingles for the Fjord Clans, and bracketed roofs, latticework and lanterns for Jade Rivers. Hull and rigging in [hull.mjs](hull.mjs) share the same projected deck for the catalogue previews and live vessels. A high square sail, striped lateen, broad striped sail or ribbed fan gives each fleet a visible signature. Keep the four fictional settings consistent across houses, work yards, landmarks, fortifications, the selection cards and the building menu.

**Decision · 2026-12-16.** Use a second bank in each seasonal atlas for snow. The [winter drawing pass](winter.mjs) tracks the final exposed pixels as the roof, foliage and later objects are painted. Overlaying a door, window or chimney removes those pixels from the roof. Split the sheets halfway down. All pivots and silhouettes match, including the cut timber frames. This increases texture memory and avoids making the renderer infer snow placement from sprite colours.
