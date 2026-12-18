# Planning a town

Owner playtest of 0.19.0, 2026-12-18. Start from the [project rules](../../../SPEC.md), [design](../../../DESIGN.md) and [verification guide](../../../DOCS_INDEX.md). Keep this checklist until the permanent decisions and checks live with the relevant systems.

## Planning and controls

- [x] [Plan disconnected](../../../game/interface/planning_test.gd) buildings and their individual entrance flags by default. Allow several orders before roads and construction, including after a save.
- [x] Compare the terrain survey and immediate reduction beside a new large foundation with the [construction aid](https://files.replacementdocs.com/The_Settlers_II_-_Manual_-_PC.pdf#page=10) and the [contemporary Mac account](https://www.atpm.com/4.03/page14.shtml). Check all neighbours, roads, clearance and demolition. Preserve existing towns.
- [x] [Space](../../../game/interface/sites_test.gd) toggles floating, distinguishable small, medium and large plot symbols. Move pause, update the key guide and test the interaction from the game.
- [x] [Special ground](../../../game/core/monuments_test.gd) supports two distinct landmarks per shore. Give each a visible design, effect, cost, footprint and clear explanation.
- [x] Remove passive world tooltips. Remove individual selection and following across all entry points. Keep building and cargo inspection.
- [x] Offer [persistent building labels](../../../game/interface/site_labels_test.gd) with a name and a short live status, including productivity, missing deliveries, full output and staffing.
- [ ] Rotate the island around the viewed ground. Check terrain, picking, facings, traffic, depth, camera, chart and resume.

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
- [ ] Support Hall loss on either side of a conflict. Goods and treasures survive on site until the winner collects them. Check ownership, interrupted journeys and saves.

## Artwork

- [ ] Review every building and fit its equipment to the architecture. Start with the sawmill. Check idle and working frames across all four shores.
- [ ] Refine trees, growth stages, undergrowth and animals in pixel art.
- [ ] Check the eight actual directions of townsfolk and improve detail by community and occupation.

## Release evidence

- [ ] Run the local [test suite](../../../scripts/test), [spec check](../../../scripts/check-specs), [restore captures](../../../scripts/check-resumes) and [Mac packaging](../../../scripts/package). Check prior saves in isolation, the latest visuals and normal-speed gameplay. Keep one current build per save profile.
