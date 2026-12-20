# Founding a town

Owner playtest, 2026-12-18. Deliver a clean save list and the single-Hall opening before the remaining changes. The [game rules](../../../SPEC.md) and [technical design](../../../DESIGN.md) describe the current build.

## First playtest

- [x] Remove the existing local islands, checkpoints and backups from both Mac save profiles once. Leave preferences alone. Do not clear files on a subsequent upgrade.
- [x] Start every [Free play](../../../game/interface/free_play_test.gd) island with one Harbour Hall and its entrance flag. House the founders inside. Verify the [first timber delivery](../../../game/core/hall_start_test.gd) starting with no supplies, save and reload, a manual road and [both sides of a Harbour race](../../../game/core/harbour_race_test.gd). Preserve the campaign districts.
- [x] Remove the Hall's production limits on every good. Exercise [two farms and a woodcutter](../../../game/core/stock_test.gd) with 100 grain and 100 logs in storage. Keep local orders first and report [full workshop racks](../../../game/interface/site_labels_test.gd) as waiting for pickup.

## Next playtest requests

- [x] Redraw the wheat farms with consistent gable ends and entrances for all four communities.
- [x] Retire tool crates. Store actual tools, issue one per worker, produce a missing tool and recover it when the worker returns.
- [x] Rebuild the boats to match the buildings. Check all headings, wakes and boarding.
- [x] Replace granite outcrops, trees and shrubs with matching original PixelLab art. Keep trees off mineable ground.
- [x] Redraw icons and goods in PixelLab, including a filled water bucket. Keep the same item on a carrier and beside a flag.
- [x] In the Space overlay, keep legible size silhouettes and remove the three stripes. Distinguish terrain that admits only a flag. Keep flag placement available on buildable ground.
- [x] Check the scale of every building across four communities. Make small trades visibly modest and retain moving parts and usable doorways.
- [x] Show work at every staffed building, including future additions. Verify every role and each building type.
- [x] Enhance the construction sequence. Let the player see the crew raise the frame, close in the walls and finish the roof as the actual build advances.
- [x] Slow pedestrian travel and match walking frames to distance travelled. Check crowded streets, slopes and turns.
- [x] Have carriers approach the actual goods slot, put the load down, leave it stationary and pick it up at the same point. Return to the idle position or leave directly for the next job.
- [x] Make road building the first flag action. Let the player lay and undo individual sections, finishing at a flag or road or by adding a flag.
- [x] Removing a building's entrance flag should also dismantle its building by default. Check shared flags, active deliveries, crews and goods.

## Mac playtest 0.21.0 · 2026-12-18

Built both profiles from `dae0bc9d` and tagged them locally. Each passed signature and architecture checks and nine distinct Apple silicon launch captures. The two installed apps produced identical opening frames for Standard and for Lean with the woodcutters selected. The Free play screen, first settlement, saved journeys, campaign choices and 21 new races passed. No Intel hardware check.

The [crowded road check](../../../game/view/lanes_test.gd) in the preceding storage run counted 2,002 close passes over 47,454 street samples, above the 4% threshold. All 39 subsequent view scripts passed separately. The revised check covers both starts. After slowing travel and giving arrivals room, it counted 1,282 close passes in 43,899 samples in the district and 1,282 in 35,379 from the Hall. The original limits apply to both.

## Git playtest checks · 2026-12-18

The regular app and preview stayed on 0.21.0 during the owner’s session. The later game code at `2307ba65` passed a separate Mac export, signature and architecture checks and nine different 1440 × 900 Apple silicon launch frames. The temporary export was removed. Intel hardware remains untested.

- Checked [front and rear proportions](../../../game/view/proportions_test.gd) for 89 buildings and 332 community designs. [Staffed activity](../../../game/view/occupied_test.gd) covers 102 working positions. The [building crew](../../../game/view/walls_test.gd) raised 160 frame sections, with matching pixels on reload. A 44-second recording follows the crew from the cleared brewery site to the finished roof at 1×.
- The final road checks measured 1,279 close passes in 43,899 street samples in the starting district and 1,281 in 35,379 from the Hall. [Flag handoffs](../../../game/view/handoff_test.gd), [road editing](../../../game/interface/road_plan_test.gd) and [tool stock upgrades](../../../game/storage/tool_stock_test.gd) passed.
- [Menu captures](../../../scripts/menus) at `70117aff` cover 37 menu and dialog types, 11 building tabs, seven stock categories in both panels and 22 handbook topics. The [list](../../../scripts/menu-pages.txt) has 165 examples sharing 163 images. Save failures are staged. All menu images and 43 building views loaded in an offline browser check, including filters, enlargement, keyboard navigation and a 390-pixel viewport.
- [The full run](../../../scripts/test) passed art, sound and 260 voice checks. One of 253 scenarios missed the first district deadline. The [workshop player](../../../game/tests/workshop_town_test.gd) now prioritizes the sawmill, mine and foundry together until expansion. The separate rerun served three households in 49,127 of 52,000 steps, completed six commissions and produced all 61 goods. The revised [census](../../../game/interface/census_test.gd) and [report](../../../game/interface/reports_test.gd) checks also passed separately. All 253 scenarios have passing results across these runs.

## Mac playtest 0.22.0 · 2026-12-19

Updated both apps from `df2bb3ff` after the owner closed the game. The local tags are `playtest-0.22.0` and `preview-0.22.0`. Both installed bundles passed signature, version, profile and architecture checks. The [headless launch check](../../../scripts/check-launch.gd) ran the actual Mac releases through Free play, the first campaign objective and four race visits. Ten focused regression tests passed. The game logic and artwork match the rendered export at `2307ba65`. The update used no new graphical launches.

Both existing island records migrated in memory to save format 12 and passed validation after another 120 simulation steps in the installed game. The saves and preferences of both profiles matched their pre-installation hashes. One app remains per profile.

## Art review and carrier turnaround · 2026-12-19

Reviewed every icon, tree, shrub, granite deposit, building and building appendix against the [art direction](../../../artwork/SPEC.md) at the game's own pixel size. Redrawn in code: granite deposits, meadow plants, reeds and driftwood, roof snow, the [stonecutter's stage, block and tackle](../../../artwork/stoneyard.mjs), the five [plot markers](../../../artwork/plots.mjs), the [dressed stone](../../../artwork/ashlar.mjs) at building sites and the [roots and bark](../../../artwork/boughs.mjs) under every tree. The Fjord and Jade Halls carry no snow on their walls. A [build card](../../../game/interface/hud.gd) with four costs shows all four numbers.

Open, for generated art: thirteen goods icons (fittings, clay, games and pegs first), the hoe, the rural huts of Aurelia and Jade, thin conifers. Open, for the owner: ships, dock gear, workshop furniture and the chair, roll and vessel pieces are drawn at double-size pixels beside buildings and people at single pixels.

[Carriers](../../../game/core/relay.gd) on a road with loads at both flags put down, lift what waits at the same flag and walk back. The [turnaround scenario](../../../game/core/turnaround_test.gd) covers the rule. A separate benchmark counted 7 to 31 percent more carrier trips on the four shores. A film of one road showed the turn at the Hall's flag. Still as before: a pause of about 0.8 seconds at the pile, mule lanes and older teams of two or three gathering beside the road, and no recall once a carrier has set out for the middle.

[The full run](../../../scripts/test) at `c8379fd0` passed art, sound, 260 voice checks and 255 scenarios with four jobs. The parallel run now takes each scenario's own result, since `zargs -P` reported 123 for clean runs. Preview 0.22.90 was installed from `ef28833d` with the local tag `preview-0.22.90` while the regular app was open.

## Mac playtest 0.23.0 · 2026-12-19

Updated both apps from `d408234b` after the owner closed the game. The local tags are `playtest-0.23.0` and `preview-0.23.0`. Both installed bundles passed signature, version, profile and architecture checks. The [headless launch check](../../../scripts/check-launch.gd) ran both Mac releases through Free play, the first campaign objective and four race visits. The update used no graphical launches.

Copies of the three island records of the regular profile loaded in the source and in the installed game, continued for 120 simulation steps and passed validation in save format 12 with no migration. The saves and preferences of both profiles matched their pre-installation hashes. One app remains per profile.


## Every building redrawn at one pixel size · 2026-12-19

The owner asked for every building to be redrawn: true to its trade and shore, from PixelLab, at the Hall's pixel size with no resizing, and enriched by code. All 332 pictures are new PixelLab Pro drawings. The [art direction](../../../artwork/SPEC.md) records the method and the [measurements](../../../artwork/measures.json) override each picture's anchors: door, pivot, roof and flat tops, window panes with their own light threshold, lamps, chimneys, flag masts, fire mouths, beacons, mill axles, well pulleys and troughs, salt-pan springs, mine buckets, archery targets and copper-pit crags. Points exported to the game (beacons, sheaves, troughs, windmills, ovens, forges, targets and machine mouths) now take the measured values, so glows, sails, ropes and sounds follow the drawn picture. Code-drawn yard props and lamp posts stand beside windowless buildings.

The redrawn wells are small stone rings beside their well houses. Each pivot now stands under its shaft; the workbench bound for the pulley height is twenty units. The Aurelia watch post was redrawn taller. Mines and copper pits may be 112 units wide and medium buildings 148.

Validation: building, door, village, gate, proportion, lighting, metal, construction and fitted scenarios pass; the art check passes; [the full run](../../../scripts/test) at `07f17322` passed art, sound, 260 voice checks and all 255 scenarios with four jobs. Open: the regular and preview apps are not updated yet.

## Celtic redraws and night lights · 2026-12-19

The Celtic market, quartermaster and barracks were redrawn with PixelLab Pro at the size of their Aurelia references, with full-height doors. The lighthouse and barracks pictures, cut at the canvas edge, were completed by PixelLab inpainting on larger canvases and are no longer shown in Aurelia's look. Night panes measured on banners, plaster or thatch peaks were removed; 25 Celtic buildings without a real opening carry a code-drawn lamp post. The proportion check names the wider Celtic lighthouse and barracks. Open for the next PixelLab quota: the shipyard door, the terrace door and the four one-room huts ([art direction](../../../artwork/SPEC.md)).

Validation: art check, spec check and the [full run](../../../scripts/test) with 255 scenarios pass.

## Celtic huts at the common size · 2026-12-20

The Celtic lodge, quarry, forester and hunter, which stood as large as the Celtic farm, were repainted with PixelLab Pixflux at the Aurelia huts' size and pass the common hut limits again. On 2026-12-20 the bowyer, clay pit, dye plot, salt works and sand pit followed, so the proportion check no longer allows small Celtic buildings extra width. The shipyard door was measured again on its arch. Fifteen medium Celtic buildings followed the same day, each reduced about its door, so every Celtic building meets the common limits and the proportion and door checks keep no Celtic exceptions apart from the terrace's door distance. The Celtic fishing hut was redrawn smaller on its pier. The treasure chest, its three settings and the bell were redrawn with PixelLab; the ruined Hall shows the same chest, and the carried chest's icon is drawn from it. Validation: art check and the [full run](../../../scripts/test) with 255 scenarios pass.

Open: the Torc Kindred [unification run](../../../game/tests/unification_test.gd) jammed its carriers near the end when the new forester's door sat 6 pixels from where the old one stood relative to the plot (farm pickups waiting for 724 seconds, two crews never arriving). Restoring the old door offset passes with identical figures. The transport should not depend on so small a change; find the cause.
