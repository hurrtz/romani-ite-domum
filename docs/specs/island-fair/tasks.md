# The island fair

Continue the owner’s [playtest](../people-and-places/tasks.md) of [Romani ite domum](../../../SPEC.md). A small village should be able to sell the goods it makes too much of. A large town should have new opportunities after welcoming its neighbours.

## A village exchange

- [x] Watch a hunting and tanning settlement over a long run. Confirm whether surplus hides can stop meat production. At 38 hides in the Hall and hut, the hunter stopped. The tanner increased the number of hunts to 59 before its own leather store filled.
- [x] Give the player a low-cost stall. Wait for pairs of goods above a chosen reserve at the Hall. Pack and sell a pair only after both loads arrive. Protect the supply of homes, workshops and sites and prevent profitable resale of imports.
- [x] Check the merchant and customer on all four shores, their voices, stock changing hands, winter and night. Show the job, reserve and price on the stall. Link a full rack to the exchange.
- [x] Verify several seasons of play with living hunting grounds, household consumption, all stock accounted for, changes during transit, cancellation and reloading.
- [x] Release a clean signed Mac playtest with the exchange, [supply tracing](../../../game/core/supply_trace.gd) and the existing campaign.

## More ways to make a living

- [x] Extend the workshop districts. Grow reeds, make paper and ink, print pages and bind them with leather. Grow madder, dye cloth, make fine clothes and sew pennants. Smelt copper for compasses and chart the coast. Give the local baker a new honey and fruit recipe.
- [x] Add small firms and larger crews, distinct supplies, hand and machine motion, seasonal architecture, flags, sound and a place in the illustrated handbook. Check actual on-screen use across all four communities.
- [x] Give the fairs a pavilion. Each shore should have its own reasons to attend. Celebrate one locally and bring neighbours to town after return visits. Give rewards a lasting purpose in the settlement.
- [x] Make every product from village supplies and cover the fair without importing goods. Check the original race, five chapters, saves, recovery, controls and performance on a busy island. Consolidate the rules and decisions into their owners.

## Workshops and visitors

- [x] Fit the 15 premises to four local styles, front and rear. Give each a measured entrance, snow coverage, lamps and any flues. Check scaffolds, miniatures, flag placement, doorway motion and restored pictures.
- [x] Fit the new goods and tools into the existing inventory and transport. Keep a load of copper ore in the same two carriers’ hands. Test the icon, the resting load and the mule equivalent.
- [x] Open the reed beds, paper mill, ink works, printer and bindery. Connect the dye garden, dye house, tailor and signal loft. Add copper mining, smelting, compasses and chart making. Bake apple tarts. Include all the existing ways to get help finding a supply or a trade.
- [x] Use actual residents, tools, workplace actions and speech. Leave the appearance of residents unchanged. Preserve previous openings and older settlements. Add the new tools to the Hall of an older save exactly once.
- [x] Host a fair for your own community. Unlock the other invitations by establishing ties and returning to each shore. Show which deliveries, invitations and people are outstanding. Watch guests come and leave. Check interruption, cancellation, priority, rewards, repeated visits and reloading.
- [x] Prove every new good can reach a fair using the starting economy without imports. Follow work on the four shores and measure the full village at 1× and 4×. Verify the app, the walkthrough and the longer gameplay preview.

## Mac preview · 2026-12-17

- [x] Preserve the current app and saves while the owner tries the new districts. Export `preview-0.16.90` at `dcdc9d2` in a clean archive. Set the version in the archive to 0.16.90, bundle identifier to `local.alderwake.preview` and custom user folder to `Alderwake Preview`. Verify all nine launch captures. Open `dist/Alderwake Preview.app` and check the title at Retina resolution.
- [x] Supply three isolated samples on the development Mac under **Load island**. Slot 1 uses the [guard walkthrough](../../../game/tests/border_tour.gd) at tick 1763. Slots 2 and 3 resume the [united village](../../../game/tests/unification_test.gd) while the paper mill works and a group comes to the pavilion. Verify each one loads and runs past the event shown.
- [x] Inspect the five paper workshops on all four shores, two workers at the mill and print shop, all 16 [waterwheel orientations](../../../game/view/waterwheel_test.gd), paused machinery and exact rendered reloads.
- [x] Replace the remaining ten simple work scenes. The initial preview used the older voice library. The main release has all 21 new trade greetings, matching work sounds and four sets of fair music.

## Mac playtest · 2026-12-17

The local signed universal build `playtest-0.17.0` at `ea62f63` passed 178 test scripts from an isolated archive. [Four settlements](../../../game/tests/unification_test.gd) made all 54 goods and hosted all sixteen combinations of guest and host using starting supplies. In a separate three-hour simulation there were 10,734 deliveries, 49 ships, 104 orders, 209 drills, 250 road edits and 180 checkpoints. Replayed 48 historical fixtures from versions 0.1–0.16 and two groups of 146 in-transit examples. All 33 [rendered checks](../../../scripts/check-resumes) passed. The [audio test](../../../scripts/check-mix) measured a full mix peak of −6.0 dB and silence with all channels off.

On the M5 Pro, the 79-building fair town reached a median of 60 fps at 1× and 4× at 2880 × 1800, with occasional frames up to 32.1 ms. The fair profile preceded the pastry knife sound correction. The [tour](../../../scripts/tour) and [recruitment guide](../../../scripts/guard-tour) were recorded from the new game. The signed export produced all nine captures. The installed bundle opened to the title and census.

**Open question** · At ordinary speed, can the owner follow a load across a busy flag, find the right garrison and tell the four fairs apart? Automated runs establish timing and outcomes. Visual preference, perceived pace and enjoyment are for playtesting.
