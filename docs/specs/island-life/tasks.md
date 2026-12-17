# Island life

Work from the [playtest goals](../../../SPEC.md) and [living specs](../../../DOCS_INDEX.md). Keep a tested Mac build available during the work. Use isolated saves for verification.

## Craft and scale

- [x] Give the sawyer, brewer and tanner hand positions that stay with the equipment. Show the real changes of material and the helpers' contributions. Keep the existing tree work, ship crews and markets in view.
- [x] Refine people towards natural proportions and stances while keeping pixel-counted faces, clothes and gestures. Compare small, close, night and moving views in all four communities.
- [x] Add architectural depth and working details across the elevations, with consistent doors, roof thickness, windows, weathering, light and scale. Check the seven citadel stations, lit windows and winter views.
- [x] Give staffed workshops real crew requirements and visible supporting jobs. Verify connected, paused and understaffed operation.
- [x] Lift planks with two workers, raw timber with three, and other heavy consignments with a team. Suit the load to the animal on mule sections. Verify turns, handovers, split and merge, and a clear street at ordinary zoom.
- [x] Level new plots with a shovel before raising the frame. Allocate work by building volume and complexity. Show several builders sharing the work and give the player an accurate phase, timing and material count.

## Land, wildlife and trade

- [x] A felled tree leaves a lasting stump. Foresters select, plant and tend young trees. Provide a way to plant a new grove and to recover a timber shortage even on a bare shore. Test the computer player, restoration and interrupted work.
- [x] Introduce visibly roaming game. Have a hunter track animals and return with meat for household meals and hide for the tannery. Verify sustainable supply, competing hunters and save resumption.
- [x] Expand every building category with useful workshops or facilities. Connect outputs to consumers and local trade. Include the new elevations, layered original art, labour, audio, placement, inspection, rates, handbook and recipes.
- [x] Test long settlements for supply deadlocks, road congestion, new objectives and all four communities from ordinary inventory.

## Starting and resuming

- [x] Start on a dedicated menu. Preserve real play data on entry and exit. Provide continue, load, campaign, free play, sound, help and quit.
- [x] Give free play a reproducible island preview, size, resource richness, stock, opening, seed and cultural choice. Match terrain, simulation, navigation, discoveries, racing opponent and save data.
- [x] Provide a playable campaign with authored objectives, fresh islands, objectives for the new trades, chapter progression and persistent outcomes. Allow replay and continued settlement.
- [x] Test older save versions, interruption and recovery, normal session lifecycle and campaign progress in disposable storage. Check Mac launch, speed, graphics, dialogue and effects.
- [x] Refresh the player guide and local gameplay film. Confirm the final app, review and consolidate the spec chain and record the remaining owner playtest questions.

## Building plan

Keep each new business useful even after finishing the charter. New build orders must remain optional for existing islands. Use the same names in the handbook, production map, stock ledger, delivery view, architecture and tests.

- [x] Village. A storehouse for local supplies and a terrace for three households.
- [x] Craft. A free forester for replanting and a joiner for furniture.
- [x] Food. A hunter for meat and hides, and a salting house to preserve meat.
- [x] Guilds. A cooper, a saddler and a trading house for optional special orders.
- [x] Metal. Iron fittings and glass made in separate workshops.
- [x] Harvest. A sand pit, an olive grove and an oil press.
- [x] Watch. A single-person picket and a quartermaster offering another way to pack provisions.

The [complete economy](../../../game/tests/workshop_town_test.gd) ships six special orders on top of feeding the terrace, fitting the mules and supplying the storehouse. The [four island runs](../../../game/tests/unification_test.gd) produce every good, including packs from the quartermaster. The [crew checks](../../../game/core/crews_test.gd), [handwork](../../../game/view/craft_test.gd), [household scenes](../../../game/view/porches_test.gd) and [handbook](../../../game/interface/handbook_test.gd) cover the operating trades.

## The Lantern Route

- [x] Open a painted harbour with Continue, loading, read-only help and sound settings. Check the real export and leave saves alone during menu navigation.
- [x] Author five maps and story chapters. Vary opening industries and let the player choose the final community. Test every chapter from its initial inventory.
- [x] Persist results and unlocks across sessions. Keep replay, a damaged record and continuing a finished settlement safe.
- [x] Illustrate chapter selection and the captain’s log. Guide each task with a direct route to working controls and use original voices for story events.
- [x] Test resuming a chapter and a finished voyage, replay, reaching the final harbour and playing on afterward.

See the [local 0.17 verification](../island-fair/tasks.md#mac-playtest--2026-12-17) for the playthrough, Mac export, [tour](../../../scripts/tour) and remaining owner feedback.
