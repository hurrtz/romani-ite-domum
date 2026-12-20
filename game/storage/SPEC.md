# Local saves — Spec

Store the complete island and camera on this Mac. An autosave, three manual slots and a previous-island checkpoint are independent. If the current copy is unreadable, a valid backup may be loaded with an explicit recovery notice. Never use player slots for automated verification.

**Decision · 2026-12-16.** Save journeys in progress, resident assignments and inventory. Resuming a voyage should not change who has a consignment or require simulating time spent outside the game.

Keep landscape, island size, natural resources and starting supplies with the settlement, including the opponent. An absent landscape means Meadow, even for an older campaign set on another shore today. Saves from before island settings use Medium, Balanced, Standard. Preserve the land, planting, wildlife, construction and stock that have already changed during play.

**Decision · 2026-12-17.** Preserve every resident’s address, current trade, any pending tool collection, return destination and exact trip. On loading an older settlement, put tools held by idle residents back in stock once. Preserve all active skilled jobs. A recovery keeps the scout and reserved bow, the return journey and the receiving Hall on deposit. Save each road’s mule limit, all waiting and reserved places, its driver, animals on the way, those carrying goods and those returning, and pending demolition. Older crews may finish an active lift. Clear their human quotas on migration. Reject inconsistent home rolls, duplicate appointments, impossible routes, unclaimed workers, overfilled flags or a second claim on the same tool. Check both islands in a race before replacing either.

**Decision · 2026-12-17.** Each site saves its one entrance direction. When loading an older settlement, keep the old flags and connect streets that used to meet through the Hall. Keep valid trips, reserves and parcels already waiting at a flag. Redirect trips using a retired gate. If that delivery cannot continue on the road, return the unit to its supplier with the same order. Check that the town loses no goods or people. A former manual foundation may lack space for a flag. Keep it until the player frees an entrance. Preserve unmarked roads and tell the player when placing a flag will help.

**Decision · 2026-12-17.** Keep the same places relative to the Hall when an old settlement moves to the larger grid. Preserve the camera, entrance directions, route progress, queued and carried goods, expedition reports, tree jobs and the opponent. Keep resident numbers, animal numbers and order numbers even when they happen to match an address.

## Session lifecycle

**Decision · 2026-12-18.** A new Free play island saves the twenty founders at the Harbour Hall. Preserve any previous founding homes when continuing an older game. Starting a new game or installing a new build never clears the player's saves automatically.

Start at the title without writing a save. Continue resumes the autosave at normal speed. Quitting from the title, cancelling setup and paging through the handbook leave the save files intact. Save every minute of real play outside modal pages, on Cmd+S or F5, and when leaving a played island for the title or quitting. A failed quit save restores hidden controls and offers an explicit exit without saving. If neither automatic copy is readable at startup, protect both by disabling automatic writes for the session.

Starting a new island with **Set sail** confirms the displayed checkpoint notice. Preserve the active settlement or last valid automatic record in the previous slot first. Leave an empty first-launch checkpoint alone. Stay on setup if writing a required save fails. In protected sessions allow manual saves and warn before leaving play. Require confirmation to overwrite a manual save or load a slot. Only activate a loaded island after validation. The [launch walkthrough](launch_test.gd) runs the real menu and exits without changing the last automatic record.

## Lantern Route

A victory opens the next island and stamps the finished one. Keep the fastest finish per island and per community, even after replacing an island or starting free play. Replaying a chapter is optional. A damaged chapter stamp cannot remove the other stamps. If a stamp cannot be saved, explain the problem and allow a retry. Loading a finished settlement can restore its stamp. On completing a chapter at any speed pause on that exact tick and save automatically unless protection is on. Keep the time unchanged when the player continues. The [session test](chapters_test.gd) follows a real charter through pause, resume, replay and record recovery.

## Visitors and equipment

**Decision · 2026-12-17.** An older settlement receives the 21 new tools once. Preserve all earlier tools, profession assignments and deliveries, including in the other town. A fair resumes with its hosts, supplies, visiting party and travel clock intact. Keep each first benefit after a pavilion is removed. Check [migration](fair_kits_test.gd) and [round trips during an event](../core/fair_test.gd).

**Decision · 2026-12-18.** Preserve optional challenge rounds, ruins, scout assignment and plunder in either direction of a harbour race. Reject ruins in a peaceful settlement, extra treasure on the losing island or a ship whose scout is working elsewhere.

**Decision · 2026-12-18.** Remember the camera bearing in each save. Older settlements and new shores start facing the original direction.

**Decision · 2026-12-18.** Version 12 preserves the exact tool being made and carried. **Decision · 2026-12-20.** Version 13 converts previous metal fasteners and tool crates into iron and wooden fasteners and kits into planks. Merge stored quantities, waybills and ledger histories in memory. Give no free equipment. Keep orders for named tools and earlier loans. [Check both towns](tool_stock_test.gd).

## Profile continuity

**Decision · 2026-12-20.** Romani ite domum opens each existing profile in place. The regular game keeps `Alderwake` and Preview keeps `Alderwake Preview` in Application Support. Never mix, rename or copy these folders when packaging. Exercise the [release executable](../../scripts/check-launch.gd) in an isolated home and check the title, version, application directory and initial settlement.
