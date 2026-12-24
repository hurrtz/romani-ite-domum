# Local saves — Spec

Store the complete island and camera on this Mac. An autosave, three manual slots and a previous-island checkpoint are independent. If the current copy is unreadable, a valid backup may be loaded with an explicit recovery notice. Never use player slots for automated verification.

**Decision · 2026-12-16.** Save journeys in progress, resident assignments and inventory. Resuming a voyage should not change who has a consignment or require simulating time spent outside the game.

Keep landscape, island size, natural resources and starting supplies with the settlement, including the opponent. Preserve the land, planting, wildlife, construction and stock that have already changed during play.

**Decision · 2026-12-17.** Preserve every resident’s address, current trade, any pending tool collection, return destination and exact trip. Preserve all active skilled jobs. A recovery keeps the scout and reserved bow, the return journey and the receiving Hall on deposit. Save each road’s mule limit, all waiting and reserved places, its driver, animals on the way, those carrying goods and those returning, and pending demolition. Reject inconsistent home rolls, duplicate appointments, impossible routes, unclaimed workers, overfilled flags or a second claim on the same tool. Check both islands in a race before replacing either.

**Decision · 2026-12-17.** Each site saves its one entrance direction. Check the saved routes and the flag that serves each opening.

**Decision · 2026-12-20.** Start fresh island slots under `saves/triangles` in each profile. Reject all pre-triangle islands and backups. Keep the journal and preferences across this change.

**Decision · 2026-12-23.** Keep opponents, orders and their shared ground in the same island save. Each worker returns to a warehouse of their own town. Earlier saves remain playable without opponents.

## Session lifecycle

**Decision · 2026-12-18.** A new Free play island saves the founders at the Harbour Hall. Starting a new game or installing a new build never clears the player's saves automatically.

Start at the title without writing a save. Continue resumes the autosave at normal speed. Quitting from the title, cancelling setup and paging through the handbook leave the save files intact. Save every minute of real play outside modal pages, on Cmd+S or F5, and when leaving a played island for the title or quitting. A failed quit save restores hidden controls and offers an explicit exit without saving. If neither automatic copy is readable at startup, say so on the title, and tell an island from another version of the game apart from a damaged file. **Decision · 2026-12-22** (replaces a session without autosave). As soon as the player starts or loads an island, both files move to another name, such as `auto.v15.wake`, and the new island is saved as usual. Nothing is deleted. Until then the files stay where they are.

Starting a new island with **Set sail** confirms the displayed checkpoint notice. Preserve the active settlement or last valid automatic record in the previous slot first. Leave an empty first-launch checkpoint alone. Stay on setup if writing a required save fails. If the unreadable files cannot be moved, leave autosave off, allow manual saves and warn before leaving play. Require confirmation to overwrite a manual save or load a slot. Only activate a loaded island after validation. The [launch walkthrough](launch_test.gd) runs the real menu and exits without changing the last automatic record.

## Lantern Route

A victory opens the next island and stamps the finished one. Keep the fastest finish per island and per community, even after replacing an island or starting free play. Replaying a chapter is optional. A damaged chapter stamp cannot remove the other stamps. If a stamp cannot be saved, explain the problem and allow a retry. Loading a finished settlement can restore its stamp. On completing a chapter at any speed pause on that exact tick and save automatically unless protection is on. Keep the time unchanged when the player continues. The [session test](chapters_test.gd) follows a real charter through pause, resume, replay and record recovery.

## Treasury

**Decision · 2026-12-24.** The [treasury](treasury.gd) outlives every island. A keepsake belongs to whoever has finished its chapter, so the chapter stamps vouch for it, also for chapters finished earlier. A find is written down the moment the carrier is home. Loading that island brings back a find whose record was lost. A damaged file falls back on its copy and is kept under another name before it is replaced. If it cannot be saved, say so, offer a retry and ask before quitting. The [check](treasury_test.gd) covers all of it.

**Decision · 2026-12-24** (owner). The same file remembers how much of each subject the campaign has opened for [study](../core/SPEC.md#research). It is written within a second of the wish that opened it and never goes back. A finished chapter opens its whole subject and the own branch of the people who finished it, also for chapters finished before there was an academy.

## Visitors and equipment

**Decision · 2026-12-17.** A fair resumes with its hosts, supplies, visiting party and travel clock intact. Keep each first benefit after a pavilion is removed. Check round trips during an event.

**Decision · 2026-12-18.** Preserve optional challenge rounds, ruins, scout assignment and plunder in either direction of a harbour race. Reject ruins in a peaceful settlement, extra treasure on the losing island or a ship whose scout is working elsewhere.

**Decision · 2026-12-18.** Remember the camera bearing in each save. New shores start facing the original direction.

**Decision · 2026-12-18.** Preserve the exact tool being made and carried, orders for specific tools and loans.

## Profile continuity

**Decision · 2026-12-20.** Romani ite domum opens each existing profile in place. The regular game keeps `Alderwake` and Preview keeps `Alderwake Preview` in Application Support. Never mix, rename or copy these folders when packaging. Exercise the [release executable](../launch_check.gd) in an isolated home and check the title, version, application directory and initial settlement.

**Decision · 2026-12-24.** A saved Land battle resumes on the same tick with the same resolved seats, surviving Halls, victories, marching columns, routes, defenders, duels, wounds, bodies and burning towns. Saving a restored battle again gives a valid copy. Reject overlapping settlements, unknown soldiers, mismatched targets or inconsistent clocks. [Mid-battle reload](../core/invasion_test.gd).

**Decision · 2026-12-24.** Check a battle before saving exactly as loading does: pack the record, unpack it and look at that copy. What a town works out again on loading, such as the ground the others have taken, is never part of the check. A game can be saved on every tick, also on the one on which a town falls or a building with a worker on the doorstep is torn down. [Fights without a target](../core/war_test.gd), [called away on the way](../core/errands_test.gd).
