# Planning a town

Owner playtest of 0.19.0, 2026-12-18. Start from the [project rules](../../../SPEC.md), [design](../../../DESIGN.md) and [verification guide](../../../DOCS_INDEX.md). Keep this checklist until the permanent decisions and checks live with the relevant systems.

## Comparative reference

Checked [Return To The Roots at ae98f3f](https://github.com/Return-To-The-Roots/s25client/tree/ae98f3f488e688a8d0826e9306087fd374a3c23e) on 2026-12-18.

### How the rules compare

The add-on documents its own implementation. It cannot settle every question about the original game. These are the differences that matter when playing this island.

| Decision | Return To The Roots | Alderwake |
| --- | --- | --- |
| Where to build | [Slope, rear clearance, a second ring and a flag](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/world/BQCalculator.h#L157-L235) on six neighbours | Reserving a Large site immediately limits its eight neighbours to Medium. Special sites require extra space for wings. Doors turn independently. |
| When a road improves | A [busy carrier](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/figures/nofCarrier.cpp#L727-L752) using at least [80% of the observation period](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/figures/nofCarrier.cpp#L33-L35) triggers a [second slot for a donkey](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/RoadSegment.cpp#L289-L323). | [Wear](../../../game/core/relay.gd) follows the goods. Ten units make dirt and 32 make paving. A busy road takes one mule, or up to three when paved end to end. |
| How a flag fills | A [carrier](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/figures/nofCarrier.cpp#L393-L448) can swap a load at a full flag or deliver straight to a door. | Direct delivery skips the flag. Transfers [reserve space](../../../game/core/flag_store.gd) before departure to avoid overbooking the eight places. |
| Who equips a worker | A [warehouse](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/buildings/nobBaseWarehouse.cpp#L1186-L1216) can train a helper with a tool. Ordinary [returning workers](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/buildings/nobBaseWarehouse.cpp#L864-L878) retain their jobs in inventory. | The resident walks from home to the Hall, keeps the tool while needed and [returns it there](../../../game/core/residents.gd) before walking home. |
| How a survey reads | The [geologist](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/figures/nofGeologist.cpp#L304-L338) searches nearby reachable ground. [Signs](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/nodeObjs/noSign.cpp#L16-L55) distinguish three grades and expire. | Test the chosen site first, then up to three nearby. The sign and mine panel show the [remaining units](../../../game/core/geology.gd), including zero after depletion. |
| What a lost Hall means | [Destruction](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/buildings/nobHQ.cpp#L325-L331) updates the territory on a shared map. | The two towns have separate islands. The victor [sends a scout](../../../game/core/siege.gd) to the ruins to recover the stock and bring it home. |

## Planning and controls

- [x] [Plan disconnected](../../../game/interface/planning_test.gd) buildings and their individual entrance flags by default. Allow several orders before roads and construction, including after a save.
- [x] Compare the terrain survey and immediate reduction beside a new large foundation with the [construction aid](https://files.replacementdocs.com/The_Settlers_II_-_Manual_-_PC.pdf#page=10) and the [contemporary Mac account](https://www.atpm.com/4.03/page14.shtml). Check all neighbours, roads, clearance and demolition. Preserve existing towns.
- [x] [Space](../../../game/interface/sites_test.gd) toggles floating, distinguishable small, medium and large plot symbols. Move pause, update the key guide and test the interaction from the game.
- [x] [Special ground](../../../game/core/monuments_test.gd) supports two distinct landmarks per shore. Give each a visible design, effect, cost, footprint and clear explanation.
- [x] Remove passive world tooltips. Remove individual selection and following across all entry points. Keep building and cargo inspection.
- [x] Offer [persistent building labels](../../../game/interface/site_labels_test.gd) with a name and a short live status, including productivity, missing deliveries, full output and staffing.
- [x] [Rotate the island](../../../game/interface/orbit_test.gd) around the viewed ground. Check terrain, picking, facings, traffic, depth, camera, chart and resume.

## Work and travel

- [x] Measure [entrances](../../../game/view/yard_pace_test.gd), [groundwork](../../../game/core/levelling_test.gd), [crew journeys](../../../game/view/brigade_test.gd) and [consecutive batches](../../../game/core/benches_test.gd) at intermediate frames. Retest the road fleet when single-carrier sections replace groups.
- [x] Send idle residents from a home through the Hall to equip for work, including [scouts and geologists](../../../game/core/patrol_test.gd). [Migrate tools once](../../../game/storage/tool_returns_test.gd). Keep the role while needed. Return equipment at the Hall before going home, including on cancellation and demolition.
- [x] [One carrier](../../../game/core/posts_test.gd) per flag-to-flag stretch. Retire helper controls and sharing. Ensure all loads can travel and each flag still has eight places.
- [x] Use a [narrow path](../../../game/view/causeway_test.gd), dirt with one mule, then paving with up to three mules as traffic rises. Show no path for off-road walks. Check [stock and road changes](../../../game/core/convoy_test.gd), [three visible animals](../../../game/view/convoy_view_test.gd) and [migration](../../../game/storage/former_team_test.gd).
- [x] [Survey several nearby plots](../../../game/core/patrol_test.gd) per geologist trip.
- [x] [Show remaining ore](../../../game/core/reserves_test.gd), expend it on production and handle exhaustion.
- [x] [Replace shells with direct exchanges](../../../game/core/barter_test.gd) across the economy, controls, art, guidance and saves. Keep trade, upgrades and goals playable.

## Treasures and conflict

- [x] [Equip a resident for recovery](../../../game/interface/recovery_test.gd) through the Hall. Bring finds home before crediting them. List stored treasures at the owning Hall.
- [x] Support [Hall loss](../../../game/interface/challenge_test.gd) on either side of an opt-in Harbour Race conflict. Goods and treasures survive on site until the winner collects them. Check ownership, interrupted journeys and saves.

## Artwork

- [x] [Review all 83 buildings on each shore](../../../game/tests/building_review.gd) in pairs. Set the sawmill in a braced timber frame and match benches, soaking vats and fired copper pots to the buildings.
- [x] Refine [three stages of young growth](../../../game/view/growth_test.gd), mature trees and felling, [24 undergrowth forms](../../../game/view/understory.gd) and [wild game](../../../game/view/pursuit_test.gd), livestock and pack animals.
- [x] [Check the eight directions of travel](../../../game/view/headings_test.gd) through four rotations. Compare all 96 people, 48 laden carriers and their job-specific tools and outfits. Validate [hand placement and texture bounds](../../../game/view/frames_test.gd).

## Release evidence

- [ ] Run the local [test suite](../../../scripts/test), [spec check](../../../scripts/check-specs), [restore captures](../../../scripts/check-resumes) and [Mac packaging](../../../scripts/package). Check prior saves in isolation, the latest visuals and normal-speed gameplay. Keep one current build per save profile.
