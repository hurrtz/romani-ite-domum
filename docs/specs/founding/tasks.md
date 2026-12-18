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
