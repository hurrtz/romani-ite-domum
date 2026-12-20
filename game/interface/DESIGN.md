# Controls — Design

`island.gd` owns input, current mode, transient selection, clock and camera. World coordinates come from the inverse canvas transform. Use footprint picking during placement and a facade hit area during inspection. Gestures and keyboard shortcuts feed the same commands as the HUD.

```mermaid
flowchart LR
    Event --> Hit{Topmost hit}
    Hit -->|Panel| Command
    Hit -->|Terrain| Pick
    Pick --> Intent[Current tool]
    Intent --> Model
    Command --> Model
    Model --> UI[Status and drawing]
```

`paint.gd` owns primitives and the per-frame hit list. `pages.gd` draws modal views. `hud.gd` composes the active frame. Register panels before their controls. Resolve hits back to front and clear underlying hits for a modal. A click must begin and end on the same command. Panning consumes the click. `view/plans.gd` draws world-aligned previews and route pressure.

**Decision · 2026-12-16.** Keep the screen-space HUD in a CanvasLayer above the moving landscape. Mouse targets derive from the same rectangles as button drawing, so camera zoom cannot change control size. The interaction test exercises the resulting commands with real input event objects.

## Supply view

**Decision · 2026-12-18.** Use the [same short quantity](paint.gd) in narrow slots on the top bar, in a Hall and when choosing stock for trade or local storage. Keep the underlying count and ledger exact. Five digits ran into the next icon at 1440 pixels. [Check the shelf labels and exact totals](shelves_test.gd).

**Decision · 2026-12-16.** Selecting a good pauses the clock and requests the displayed town's [inventory breakdown](../core/economy.gd). Follow a recipe input to refresh the page, or jump straight to map inspection or construction. The report remains a transient snapshot. A visiting player can inspect but cannot order new workshops.

## Retina displays

**Decision · 2026-12-16.** Scale the preferred client size by the current display’s backing scale. Fit whole multiples of 16 × 10 into the usable rectangle and retain its origin for secondary displays. Keep the 1440 × 900 canvas and expandable aspect, so HUD layout uses logical coordinates. Isolated captures normally retain their requested pixel dimensions. `--fit-window` exercises the real launch geometry during verification.

## Viewing another town

`shown()` selects the village presented by both the world and the HUD. Entering a visit clears outstanding tools and preserves the home camera. Read-only behavior is enforced in command handling as well as button visibility. A save taken while visiting still restores the home camera and both simulation states.

## Road and site selection

**Decision · 2026-12-17.** [Placement](../island.gd) remembers the side that Auto last offered so the first turn advances from the visible entrance. Use the same [entrance plan](../core/entrances.gd) for the road guide, candidate plots and order. Clear the override on cancellation or after a single build. Cycle through the six edges in clockwise order. Project each arrow and label using the active camera and leave the chosen world direction fixed between views. R draws a road outside building mode. Check [both input methods](facing_test.gd).

**Decision · 2026-12-18.** [Road and flag cards](road_card.gd) show one carrier and a limit on animals. Bind each row to its road even when there is no intervening plot. Resolve available tiers from the simulation. The [shipment](shipment.gd) follows a waybill in its own pair of baskets. Label loads with the actual worker or pack animal. A waiting load points to its road for inspection.

**Decision · 2026-12-17.** Give the flag cloth precedence over nearby people on click. The [road inspector](road_card.gd) reads the actual people assigned at that pole, including anyone still coming up the road. Use the same temporary clearance plan for the world highlights, warning count and destructive action. [Walk through](road_card_test.gd) planting, adjusting the crew, adding a branch, cancelling and confirming with pointer events.

**Decision · 2026-12-16.** Use the same decaying pressure for the traffic map and road inspector. Count active trips from the remaining consignment path. The current tool can select sites and roads. Player clicks pass through everyone walking on them. Only the matching inspector is active.

**Decision · 2026-12-17.** The [census](census.gd) filters a household or the island-wide population by current assignment. Paginate in resident order. Derive held tools from pending collection and issued tools from personal equipment. The selected tool reads its production and delivery state from [equipment](../core/equipment.gd). An order can be cancelled until a workshop begins it. The [resident record](citizen.gd) retains an ID across work, travel and leisure and finds the active section afresh. [Check](census_test.gd) every step from a vacancy and a missing axe to a return to the Hall and the next tool reservation, including read-only visits to the other island.

**Decision · 2026-12-18.** Expose the [load manifest](carrier.gd) in the context of a road or parcel. Keep the road selected while shifts change. Use the same activity text in the census and on a shipment. Check [occupancy and receipts](carrier_test.gd) with a stationary camera.

**Decision · 2026-12-20.** A carrier’s portrait has its own magnification. Compose it with the screen transform before applying the [walker’s pixel adjustment](../view/porters.gd). Move the complete portrait together so the parcel stays between the same hands at either card size.

**Decision · 2026-12-16.** Survey when the player opens the crossing page. The modal pauses simulation, so the suggested site cannot change before the player starts placement. If every in-range coast is cut off, [look for an optional flag](../core/crossing.gd) on a connected road the coast can reach. Surveying and dismissing have no simulation effects. After the player chooses that flag, recheck access before offering the shipyard. From there it is a normal build command. Clear the gold highlight on placement, tool changes or cancellation.

## Automated input

**Decision · 2026-12-16.** Captures and scripted tours disable live input. Still captures advance exactly the requested number of ticks and freeze the interpolation phase while the first frame renders. A followed carrier is centered immediately. The world and HUD resolve the same pointer position, so typing in another window or moving the mouse cannot move the camera or change tooltips in recorded frames.

[Council pages](council.gd) read the simulation and the temporary selection in [orders](orders.gd). Only the simulation owns a committed journey. Planning pages pause the clock and can discard their selection. The HUD shows a live status and a shortcut back to the current journey, including the selected supplies or the running score.

**Decision · 2026-12-16.** Build the [production map](recipes.gd) on demand while the clock is paused. Walk the catalogue from finished item to raw materials. Give each leaf its own row and centre the next workshop vertically over its inputs. Show repeated goods on every branch and share their actual stock report. This avoids crossing links without introducing a second inventory. If the drawing needs over six generations or leaves, show the direct suppliers and give each intermediate product a **Trace inputs** button. Keep the chosen workshops in order so the player can go from sea charts to a compass to glass and back one level at a time. Opening a separate map starts a new path. For gathered materials put downstream workshops on the right. The [recipe walkthrough](recipes_test.gd) checks every good, the layout, quantities, paths into supply, construction and inspection, and visiting another town.

**Decision · 2026-12-16.** Use the [handbook](handbook.gd) as an entry point to real actions. It reads the current charter hint, opening, culture and visitor state. Its shortcuts reuse the ordinary order and supply commands. Remember the last page for this session only. Exercise the tabs, arrow keys, pause, visitor and every opening with the [handbook walkthrough](handbook_test.gd).

**Decision · 2026-12-16.** The [site panel](inspection.gd) updates while the world runs. Reuse the dispatcher's input counts and reservations. Do not double-count assigned deliveries when showing a shortage. Keep returning goods at a frontier post separate from the next party's supplies. The [site walkthrough](inspection_test.gd) checks an actual shipment and draws every site, including the four-material citadel, Hall shelves, all orders and a visit.

**Decision · 2026-12-16.** Keep [treasury](treasury.gd) selection in the council's cell field. Derive the shelves, seal and workshop shortcuts from existing landmarks, the return report and production state. This avoids another inventory in saves. Re-enter council through its normal landmark action to recompute the available garrisons. The [treasury walkthrough](treasury_test.gd) plays from opening stock through a return, all six finds and the last workshop link.

## Cartography

**Decision · 2026-12-16.** Use [one projection](cartography.gd) in the dashboard and the island selector. Sample the same elevation function as terrain generation and engrave woodland and outcrops at the actual cell centres. Draw the 464 × 272 coastline when the seed or size changes. Engrave a fresh copy when the landscape or stump register changes so the player can see harvested areas and new groves. Keep previews independent. On acceptance reuse the coastline and apply live visibility before showing the corner map. Cache border segments by board revision, draw roads and pins above the terrain and invert the same projection on click. The [map checks](cartography_test.gd) cover all land plots on 256 islands and camera movement after selection.

**Decision · 2026-12-18.** The [island selector](free_play.gd) draws surface geography without the live chart’s fog mask. Applying that mask here hid most of the choices on large islands. Keep the override local to drawing. The [cartography cache](cartography.gd) includes visibility mode in its signature. An accepted preview keeps the terrain image and replaces its texture on the first frame of play. [Check both maps](free_play_test.gd) against the same distant plot.

**Decision · 2026-12-16.** Snapshot the [chart](chart.gd) classifications and section membership when the dialog pauses the game. Project each plot into the existing map space. Fit known names in order of length, trying successively wider positions that avoid crossing icons, labels and the compass. Use the same calculated rectangles for drawing and hit testing. [Chart navigation checks](chart_test.gd) exercise all four layers and a real journey. They test label collisions and click targets separately from the rendered dense settlement.

**Decision · 2026-12-18.** The Hall's [Relics tab](inspection.gd) uses the receiving Hall on each completed discovery. Keep its selection independent from the common goods shelf. Display the carrier’s route to the founding Hall. For previous saves route party tracking through the worker's final walk and switch to the [treasury](treasury.gd) for an exhibit.

**Decision · 2026-12-16.** Use a fixed display order in [expedition review](muster.gd) and keep the selected IDs at the front of a separate list. This prevents a second click on a row from selecting a different guard as the player makes changes. Only the committed list persists. **Decision · 2026-12-20.** Page pooled companies seven at a time, showing home station and exposed posts. Test the final sentry, an empty party, the default roster, a custom selection and individual experience in the [council walkthrough](council_test.gd).

**Decision · 2026-12-17.** [The stock panel](pages.gd) and [production map](recipes.gd) use the same preferred source. Begin from an existing producer if available. A workshop link prefers its own recipe. For each dependency, choose an available producer. Keep the list of workshops specific to the source under inspection and supply totals island-wide. Show an alternative with a named button.

**Decision · 2026-12-17.** Keep seven generations of production and eight downstream workplaces legible at the base window size. A larger tree shows one batch with an entry into each ingredient's full diagram. Remember the chosen workshop when coming back. Test the [quartermaster](quartermaster_test.gd) in both directions. Keep a single button per product when more than one workshop can make it, and show both names in the list of uses.

**Decision · 2026-12-17.** Build a disposable day-one settlement for the [free play page](free_play.gd). Reuse its map, counters, opening supplies, name and border. Keep its clock stopped and animate only the display figures. On confirmation, regenerate from the choices so that the live town owns its settings. The [input checks](free_play_test.gd) exercise number entry, undo, all three switches, direct launch into a race, matching terrain and cancellation.

**Decision · 2026-12-17.** Route normal startup through [Welcome](welcome.gd). Keep the title layer independent of the island view. Allow only the visible page's navigation, setup, audio and restore commands there. Stop stepping the game, filter input, leave manual slots read-only and show Continue from validated metadata. Re-read and validate the autosave when chosen. The [session checks](../storage/session_test.gd) exercise startup, write failures and recovery. Tests that need a live game start an isolated scene directly. Use `--title` with an isolated capture to check the opening page.

**Decision · 2026-12-18.** Use the [same Free play opening](../core/voyage.gd) for the island sample and Set sail. Announce woodcutters first. The first job and the supply choice must agree with the preview. Exercise [both towns and all modes](free_play_test.gd).

## Campaign

**Decision · 2026-12-17.** Compose a [chart](route_map.gd) from the authored sea and five small projections of the actual island elevation. A [page](campaign.gd) holds preview state only. Use separate actions for selection, letters and embarkation. Validate access again in the island controller and use the same checkpoint operation as free play. Display a locked chapter's letter without creating its world.

**Decision · 2026-12-17.** Resolve the next [task](logbook.gd) from current stock, planned workplaces and standing orders. Recompute the action on click. Use existing build, inspection, recipe, council and voyage commands. Keep the clock running on the small card and pause it for the complete log and the letter at journey's end. Record the outcome and stop consuming simulation steps before rendering that letter. Save the finished settlement before returning to the route selector and confirm replacement only upon departure.

**Decision · 2026-12-17.** [Shipment tracking](shipment.gd) follows a consignment by its serial. The supply page chooses the longest remaining journey. A road offers a separate button for each load on a paired delivery. Read the current carrier, stop and final workshop from the active order on each frame. Once it leaves the delivery list, select its destination. Drop the camera on a manual pan, tool change or island change. Keep this temporary inspection out of the save. The [shipment walkthrough](shipment_test.gd) follows a log through a split, a merge, two flags and a delivery, then a second pannier and a visit.

## Building info

**Decision · 2026-12-18.** Check the same local rack as the crew scheduler in building labels, the inspector and supply traces. Leave the hunter’s exchange shortcut available for trade. For a blocked production chain, link to the goods awaiting pickup so the player can check deliveries. [Exercise a full rack and a busy Hall](site_labels_test.gd).

**Decision · 2026-12-18.** Keep the display switch in the view section of the same local preferences file as the sound controls. The [screen overlay](site_labels.gd) reads current site blockers in order of action, then the rolling share of working samples already used by the workshop report. Before the first active sample show that a shift is starting. Place labels from measured roof positions in screen pixels and reserve the actual control rectangles and notification area. Keep the selected site first, omit a label if there is no uncluttered placement, and leave all input to the map. The [scene test](site_labels_test.gd) checks the setting, production samples, blocked states and the winter command.

## Meet the crew

**Decision · 2026-12-17.** Read [workshop names](crewbook.gd) from the IDs in the actual work order. Show the equipment needed to fill a vacancy. Use the same cast as the [illustration](../../artwork/people.mjs) and local name order. Preserve identity through tool pickup, a walk to the plot, a shift change and the trip home. The [roster check](crewbook_test.gd) checks identities, names and the art for each job across all communities.

**Decision · 2026-12-17.** Derive [work descriptions](duties.gd) from the current batch or building stage. Use separate descriptions for helpers. Gate them behind arrival, supply, storage and pause states. When a gesture has no corresponding simulation event, derive its position from the same clock as the illustration. Keep the text thresholds in step with changes to the illustrated batches. Check the [trade states](duties_test.gd), including both trips to the Hall and every change of construction activity.

**Decision · 2026-12-18.** [Meet crew](workforce.gd) observes a site while play continues. Track the transition from construction crew to operating staff. Release the panel if the site closes or is removed. Route mouse input through the ordinary site and flag picker and omit individual commands from every panel, including the visiting census. The [crew walkthrough](workforce_test.gd) checks the camera and read-only rows through a shift change and visit.

**Decision · 2026-12-17.** The [chart](cartography.gd) and [campaign inset](route_map.gd) use the island generator’s profile and regional colours. Include landscape in the cached paper’s identity. Changes to supplies or abundance affect the decorations, so the existing paper is reusable. Reuse the preview when setting sail for the same island. The [headlands check](../view/headlands_test.gd) switches between regions on the same seed.

**Decision · 2026-12-17.** Take a paused [snapshot of the order](inquiries.gd) on demand, separate from the complete production map. A direct load uses the actual origin, destination, person, road flags and fraction travelled on its current section. A parcel left at a flag stays at that distance during the next carrier’s approach. A slower upstream ingredient can have its own load. Keep the link to any partial delivery for the selected site as well. Use the same [grips and cargo](../view/freight.gd) as the road for the small portrait, keeping the drawing transform of its parent while rendering a load. The [walkthrough](inquiries_test.gd) tests construction, visiting, the keyboard, mouse, road handoffs and a six-stage tool order.

**Decision · 2026-12-17.** Share the [shelf layout](trading.gd) for two choices with different semantics. A storehouse can draw on the island. The [exchange](selling.gd) sells from free Hall stock alone. Reset its uncommitted offer on every open. Only a confirmation or Stop selling changes the simulation. A full rack can suggest a good at an unused shop. Visit an existing listing without changing it.

**Decision · 2026-12-17.** Project the [eight flag places](../core/flag_store.gd) in order on the [road card](road_card.gd). Goods in hand on the way to the stop have a pale green rim. Goods on the ground have a plain dark border. Either opens the corresponding waybill. [Select each parcel](flag_store_test.gd) and check when a free place reappears.

**Decision · 2026-12-17.** Keep recruitment and border defence separate in the inspector. Read town strength and its limit from the watch, reserves from the Hall roster after arrival, graduates from the barracks output and instructor and trainee from the assigned residents. Keep those numbers visible during a shift change. [Follow one graduate](recruitment_test.gd) with a guard already away at a picket, including the walk to the Hall and the link to border buildings.

**Decision · 2026-12-17.** Share a world centre and extent between each chart and its inverse. Redraw the local chart around the chosen cell with its own cached coastline, independent of Free Play and the corner map. [Clip](cartography.gd) roads and territory segments where they cross the frame, including a road which exits and re-enters. [Check both scales](district_test.gd) in five regions and visit the farthest coast and the other town. Show the closest chart at a consistent scale so a single building remains legible on a large island.
### Choosing a site

**Decision · 2026-12-18.** Default the player’s road option to off across the palette, site choice, charter suggestions and repeated orders. Keep the optional automatic spur for a quick start and for the scripted player. A disconnected [entrance](../core/entrances.gd) uses the ordinary marker without street edges. Let reachability admit work when the player joins the network. The [planning check](planning_test.gd) plays through two disconnected orders, a reload and a staged connection.

**Decision · 2026-12-18.** The [planning layer](../view/plans.gd) caches eligible plots by board revision, chosen building, entrance, unlocks and road mode. A well provides the ordinary small-site test. Subtract active field paths each frame. Render [size markers](../view/site_mark.gd) as floating pixel silhouettes in the same colours as the palette. The shadow sits on the plot. Test the icon bounds as well as the ground for clicks at low zoom. Space toggles the map and P controls pause. Leave out the marker of a plot whose ground lies behind the picture of a building in front, so no badge seems to stand on a roof. Use the Hall's exact outline and the body of other pictures from the [measured bounds](../art/sockets.gd). With the Build panel open a click there selects the building. The plot stays valid for an order. The [site selection test](sites_test.gd) checks that the preview retains a selected ground position until cancellation or a successful order and always rechecks permission before placing.
### Clock and playtest commands

**Decision · 2026-12-18.** [Island](../island.gd) owns pause, the latest rate, and a per-island playtest switch. Let the active page handle keys before the game. Recognise `winter` only over the game with a 1.7 second gap limit. A mismatch immediately goes through to ordinary shortcuts. Read physical digit keys as well as key codes because Option can change the typed character on Mac. Reset the switch and resume normal time when replacing an island. Keep the unlock out of saves. Check all six rates and the rival in [tempo](tempo_test.gd), and sync in [music playback](../audio/dance_test.gd).
**Decision · 2026-12-18.** Share the seven supply slots and weapon choice between the inspector and recruitment simulation. A pending change has its own next-class label. Show weapon, contribution and pair counts in [Muster](muster.gd). [Test repeated landings](landing_test.gd) through actual key events, cancellation, confirmation and the new Halls’ own shelves. Sum stock across every Hall for island totals. Keep the override session out of saves.

**Decision · 2026-12-18.** [Reports](reports.gd) reads the current island and keeps only the open tab and page in the view. Seven rows fit without scrolling. Resolve a click against the current list, then centre the camera on the reported plot. Inspect a building there if one survives, otherwise mark the location. A workshop’s displayed activity is calculated by [the simulation](../core/reports.gd). Its last minute is measured in game time.

**Decision · 2026-12-18.** The [challenge panel](siege_panel.gd) reads the owner of the race even during visits. Only a confirmed offer on the home shore can commit a challenge. The ordinary step loop drives the contest. Reuse the visitor restrictions for both the duel and a defeated home island. A stored capture can open the treasury independently of local discovery.

**Decision · 2026-12-18.** [Camera actions](../island.gd) turn the current, prior close-up and visiting centres on the flat plane. Lift a point only after projection and invert both transforms for ground picks. Convert at the chart boundary. [Exercise](orbit_test.gd) key and mouse input, flags, site marks, chart travel and save/load, then compare against a parallel unturned simulation.

**Decision · 2026-12-18.** Keep [flag-only sites](../view/plans.gd) in a separate cache so they never pass a building filter. Route the [two plot actions](sites_test.gd) through the same flag command as the road inspector. Only the mine and geology tools need markings for untested seams.

**Decision · 2026-12-18.** Keep an uncommitted polyline on [the island screen](../island.gd). The pointer extends only the forecast. A click accepts that leg and Undo peels off one link, including links inside a long leg. The [flag card](road_card.gd) and R start at the selected pole. F or Enter commits open ground. Existing roads commit on contact. [Walk through](road_plan_test.gd) a bend, undo, cancellation, placing the end, splitting another road and a stale plan.

**Decision · 2026-12-18.** Use the [same set of doors](../core/roadworks.gd) in the removal dialog, red map highlights and removal command. Put the combined order on the primary button. Keep the former disconnect operation available as a separate choice. [Verify](road_plan_test.gd) both cancellation and confirmation.

## Siege controls

**Decision · 2026-12-20.** The [garrison panel](council.gd) opens the engine order or a four-target page with range, defence, cost and retaliation warning. Selection invokes the same eligibility check again before spending ammunition. Command handling refuses closed sessions and occupied posts. [Click through the order and launch](catapult_test.gd).

## Acting on one plot

**Decision · 2026-12-20.** [Site actions](site_actions.gd) owns only transient plot and scroll choices. A plain click and a Space badge lead to the same decision. Use the small-site check in manual road mode so a player can turn automatic spurs off before placement. Suppress buildings on a flag-only site. An unflagged street also leads to [its inspector](road_card.gd). Populate tabs up to the surveyed limit and show available cards first, preserving order within each group. Scroll two cards per row by touchpad, wheel, arrows, Page Up or Page Down. Revalidate on selection and on committing the oriented preview. Keep the independent category browser on B. [Exercise both catalogues](sites_test.gd).

## Draft endpoints

**Decision · 2026-12-20.** [Road card](road_card.gd) presents an unflagged end at the last accessible cell, keeping the route and preview visible. A new junction can finish or undo, never bypass the intersection. Continue leaves a free tip in the draft. Only a confirmed flag or an existing flag commits the route through the simulation and selects the stop. [Check input and stale routes](road_plan_test.gd) and [both screen axes](../view/avenues_test.gd).

## First screen

**Decision · 2026-12-20.** Draw the [title](welcome.gd) in two rows of Roman capitals over the shaded part of the fixed illustration. Reserve the full-width choices for the last settlement, campaign and free play. Smaller rows share the existing hit registry and advertise their keyboard shortcuts. Long save labels are shortened on screen without changing the saved name. Verify fresh, continued and protected starts with the [launch scenarios](../storage/launch_test.gd).

## Hall shortcut

**Decision · 2026-12-20.** The [camera toolbar](hud.gd) uses the existing house artwork for Find Hall. This keeps the symbol readable on systems whose font lacks the house glyph. The shortcut and mouse target stay the same.

## Pick and preview the same point

**Decision · 2026-12-20.** [Island](../island.gd) uses one picker for motion and click. Visible badge rectangles, flag cloth and selectable silhouettes take precedence over ground behind them. For the ground, [Lens](../view/lens.gd) gives [Grid](../core/grid.gd) the current camera and heights. Search the nearby projected columns, extending the vertical search by the maximum rise. Compare squared screen distances to actual vertices and break ties with the smaller cell address. The search stays bounded as the island grows. Independent rounding of the map coordinates gave the wrong neighbour on slopes and even some level plots.

[PointCursor](point_cursor.gd) draws in screen pixels and borrows the [site menu's](site_actions.gd) check for size and flags. Test the chosen direction when placing a building. The [road preview](../view/plans.gd) shares a forecast with the toolbar and resolves a building to its flag before showing the destination. Evaluate current orders again at the click. No cursor state enters the save. The [scene test](point_cursor_test.gd) compares a full scan of all vertices to the fast picker, exercises changes of tool and verifies actual clicks at three zooms.
