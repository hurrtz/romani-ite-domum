# Village controls — Spec

- In Free play, show the Harbour Hall as the only starting building and direct the player to place the first woodcutters. The current goal opens its suggested building or finds an existing one. The charter lists all requirements. The build palette groups every site under Village, Craft, Food, Guilds, Metal, Harvest or Watch. Hover cards for descriptions. Hold Shift to repeat placement.
- Preview a single entrance flag before placing any building. Auto chooses an accessible side. Rotate with R, reverse with Shift + R or select any of the six arrows. Respect that choice even if a different side would connect. Hold Shift to reuse the same direction. Place the flag in both road modes.
- Place the entrance flag alone by default. Allow several orders with no connecting street. Let players opt into automatic spurs from the palette. Build road is the first flag action. R starts here or lets the player choose a start. **Decision · 2026-12-20.** A reachable unflagged tip offers Continue and Undo. Only offer Place flag where the road can finish. At an invalid split explain the spacing rule and keep the road inspector available. [Check both mouse and keyboard](road_plan_test.gd). Backspace, Command-Z, right-click or Undo removes one link. Escape discards the draft. Join an existing flag directly. Confirm a fresh flag with F, Enter or a click. Finish with its flag selected and no active draft. Follow the proposed turns on screen along the six edges of the terrain triangles. Join an existing street at a flag. Place an independent flag with F or from the road tool. With no loose links, right-click ends the chain or cancels an action. Plot previews show the boundary, candidate plots and the proposed road. The site map (Space) shows the maximum available class on each plot. Show a mark only where its ground is in view, never on the picture of a building. Automatic mode requires a valid connection. Manual mode also permits disconnected plots. Selecting ground opens compact site actions. On an unflagged street also offer its traffic inspector. A flag-only site has no building action. Choosing buildings opens a scrollable list with one tab per permitted size. Dim unsuitable buildings and show why. Confirm the preview on the chosen ground with Enter or click another matching plot.
- The toolbar controls planning, clearance and traffic. Click through moving residents to the ground, flag or building. Show a road’s deliveries in its inspector. Follow a parcel through flag handoffs to its destination. Inspect a building to see supplies, shortages and progress. Watch up close zooms to that workplace and fades obstacles. The same control restores the previous camera. Priority and pause are per site. Destroying a building requires confirmation.
- The top bar reports island totals for one ledger shelf at a time. Cycle shelves with the arrow or select Village, Country, Mining, Harvest, Trades or Arts in the ledger. Select a commodity there or in the ledger to see availability, current assignments and unmet needs. Follow each ingredient button to trace a processing step upstream, inspect a waiting site or plan a new producer. Open **Production map** for the whole recipe. Each arrow gives the input for one batch at its destination. On raw materials show where they go, with examples of construction for stone. The ledger also shows Hall stock, cumulative output, recent inventory, imports and the next ship. The minimap moves the camera.
- Pause the simulation during full-page dialogs. Ordinary inspections and placement leave the clock alone. **Decision · 2026-12-20.** Run at 1× for ten simulation steps every three real seconds. Keep accelerated clocks behind the playtest command. The explicit pause (P) freezes the island between steps. A paused player can still plan.
- F10 hides the interface. Escape restores it. Opening a tool or dialog by shortcut also brings the controls back.
- Offer mouse, keyboard and Mac trackpad entry points. Keep the controls guide in the game and the launch instructions in the repository.

**Decision · 2026-12-16.** Use a compact teal and brass interface with readable type and illustrated resources. Show guidance for an active tool or UI control only. Keep the ordinary world pointer clear of labels.

The Civic tab offers only the local pair of landmarks. Show a large illustration, an explanation of the benefit, its price and the Special symbol for each choice. At a finished landmark allow suspending and restoring its effect. [Test all four menus and their sites](civic_test.gd).

## Building info

**Decision · 2026-12-18.** Show **Waiting for pickup** when an output rack fills, even if a later batch also lacks an ingredient. A carrier collecting goods frees the rack. The Hall has unlimited storage. Show exchange sales as optional trades.

**Decision · 2026-12-18.** Offer Building info in the island menu and on I. Start off, remember the choice on this Mac and apply it on both shores. Show the building name above a short status or measured activity on a second line. Distinguish missing goods, full racks, missing tools, staffing, a disconnected entrance, levelling and construction. Leave the map clear during planning, a close-up and full-page menus. Respect fog, hidden controls and the player’s zoom.

## Window size

**Decision · 2026-12-18.** Show four digits on narrow stock shelves. Abbreviate larger quantities there, with exact counts in the tooltip and ledger. Count both Halls in the island summary and keep each Hall’s own inventory on its panel.

Open in a centered 16:10 window. Aim for 1440 × 900 points where the display allows, fitting smaller screens and leaving space for the title bar and Dock. F11 and the menu switch to full screen.

## Island menu

On launch, offer Continue when a readable automatic save exists, Campaign, Free play, Load island, How to play, Sound and captions and Quit. Use the up and down arrows and Enter to choose. Never expose a manual save button or a building shortcut on the title. In play, offer a return to the main menu with a save. Use the protection and error paths in [local saves](../storage/SPEC.md).

Escape cancels the top action or opens the menu. Offer a way back to play, manual saves, load, new island, help, full screen, sound settings and a save-aware exit. Allow separate music and island sound levels and mute buttons, and a switch for the captions. Show the seed, town and day. See [local saves](../storage/SPEC.md) for persistence rules.

## New islands and visiting

**Decision · 2026-12-18.** **Free play** shows the selected island’s full coastline, surface resources, name and initial border so each choice can be compared before setting sail. Keep buried ore, treasure and other discoveries secret. Start with normal sight on both islands. Choose a guided village, bare shore or harbour race. Set landscape, size, richness and starting stock independently. Update the coastline and terrain colours in the preview when the landscape changes. Show the real number of plots, trees, outcrops and animals along with the contents of the Hall. Choose a community with its specialties. Type a seed from 0 to 999999, roll a random seed or return to Alder Bay with 144. Escape while typing restores the previous seed. Keep the other choices when changing seeds. During the race the score counts completed charter milestones. Visiting Gullhaven allows camera control, inspection and traffic viewing. Construction and purchases remain disabled while visiting.

## Road inspection

Select a road to see recent traffic and the number of active trips still crossing it. Inspect a stop to see each of eight goods places and inbound reservations. Select a parcel to follow. Add a relay on an uninterrupted stretch. **Decision · 2026-12-18.** Select a road to see its single resident and the actual number of animals. Choose Auto or cap the mules from zero to the unlocked maximum. A flag lists all its roads by direction and length and offers the same limits, even for adjacent flags. A longer road opens at its middle. Keep the geologist and scout at flags. Confirm Destroy flag after reviewing the stretches in red, the surviving flags in mint and every building losing access in gold. When a flag serves buildings, identify each affected entrance and name the buildings before the player confirms Destroy & clear. Offer a separate way to keep them. Clearing the middle of a road preserves both flags. Confirm once and show the result immediately, even when paused. Explain that crews walk home. Show traffic and the utilisation responsible for automatic improvements. Visiting another town only allows inspection. Use Traffic to locate busy intersections.

## The Long Crossing

The completed charter links to the optional shipyard. Show all three loads, their work times, the current stage and a suggested next step. A suggestion centers a highlighted plot for the player to choose or ignore. If the last stretch of coast needs an intermediate stop, first highlight that flag. Let the player place it before highlighting a shipyard plot. Existing sites open for inspection. After launching, the page becomes a voyage record. The final reward can only be earned once.

## The watch

**Decision · 2026-12-20.** Use military titles throughout the roster, relief and party screens. **Decision · 2026-12-22.** One stud per coin that raised a guard shows the rank at a glance. **Coins and ranks** shows the coins in store and the empty places, the time to the next promotion and a button that stops or accepts coins.

At the drill hall, distinguish the instructor and active trainee, guards across town, guards currently at the Hall and the number trained here. While training, **Meet crew** follows the instructor and trainee through the drill. **Expand borders** opens the Watch building choices. Only a staffed garrison grows the border.

Select a completed barracks, guardhouse, watchtower or fortress and open **Staffing and ranks**. Change the requested guard count, inspect arrivals, volunteers, deployments and training, follow recruitment to the drill hall, or follow coins to the supply screen. A refusal to recall someone explains which constraint applies. The [watch walkthrough](watch_test.gd) places a guardhouse and operates the controls through the scene.

Choose **Change of watch** to exchange a guard on duty with someone waiting at the Hall. Show both names, origins, ranks and victories, with seven reserves per page. Confirm the pair before sending a replacement. Explain why an unavailable order must wait. Test the order, a full reserve, an empty reserve and an allied veteran in the [rotation walkthrough](rotation_test.gd).

## Council

Open Council with E or click a discovered landmark. Each rumour gives a bearing. Offer an existing garrison or a suggested site the player can choose to place. Show gifts, costs, strengths and specialty rewards. Review a proposed battle before committing. Selecting a good follows its supply chain. While gathering supplies, allow cancellation. On departure, the player can follow the party or return to ordinary work. The camera stops following on pan, Escape or return.

**Decision · 2026-12-16.** Visiting another island is read-only. Keep orders unavailable there, including keyboard commands and landmarks. The [Council walkthrough](council_test.gd) follows a rumour, places a post, opens a cache from the map, follows both types of mission and exercises the visitor restriction.

## Island handbook

Open **How to play** from the menu, press F1 or ? or click ? on the toolbar. The 23 chapters cover construction, transport, work crews, food, trades, metalwork, the watch, Council, shipping, the harvest, allied villages, woodland, terraces, food preservation, merchant orders, books, dyes, sea charts, fairs, harbours, the five peoples, voyages and controls. Link directly to production maps for meals, cider, furniture, glass, provisions and oil. From Merchant orders, allow a player to pick a storehouse or a trading house site. Browse with tabs or left and right arrows. Pause the simulation throughout. The first page offers the next charter building or the optional voyage. While visiting, explain which actions are available and offer a way home.

## Inspecting a work site

On a build card, show working time for ground preparation and assembly on hover. At a site, distinguish levelling, waiting for materials, the foundations, frame, walls and finishing. Count builders who have reached the site while the rest are on the road. Time remaining counts work and excludes delays for deliveries and travel. A crewed workplace lists how many people are on site and who is coming. Hover over the count for the job titles.

**Decision · 2026-12-19.** A [build card](hud.gd) shows every cost with its number clear of the next symbol. Where four costs or a cost in two figures do not fit the card at full size, set each symbol against its own number and shrink the row until it fits. Terraced homes had hidden three of its four numbers.

For each material, show units here, assigned (Due), required for a batch (Need) and still unassigned (Short). An extra buffer can bring stock above one batch. Cottages, courtyard houses and terraced homes accept any one of the listed foods. Show each without implying they need all of them. Fed counts the families currently fed by that food. Left shows seconds until the first of those families needs another supper. Leave both blank for a portion with no known source in an earlier save. Link a row to island supply and the output to the production map. At the Hall, offer the same shelves as the ledger. Keep construction, frontier deliveries and voyage stages visible as orders change. At the inn, distinguish the active bonus from the next menu. Show a recipe, benefit and any reset cost before changing the order. **Decision · 2026-12-22.** A mine eats fish, meat or bread. List all three, with **any** as the need. The production map joins them with **or**, and the stock page calls them **One of these**. A farm or forester without any free ground says so, even between two trips.

Choose **Meet crew** in a workplace or construction inspector, or press J. Keep the clock running. Show assigned residents by name, their roles and what they are doing, including those still on the way. Distinguish an open position or a missing tool from someone coming to work. Let the lead say a line when the [caption](../audio/SPEC.md) is free. Crew and census rows are read-only. J or Escape returns to the site. Visiting Gullhaven allows inspection only.

## Work trails

Survey a valid resource plot before placing the building. Show a count by the cursor and mark the sources in the world. The dotted work trail uses mint and the connecting road uses gold. While a tool legend is visible, stack the captions above it.

## Island treasury

Open **Relics** on a Harbour Hall to see its deposited treasures. Click a relic for its history and effect. Show an empty case or a carrier's progress until delivery. From Council, open the treasury to browse three caches and three neighbouring communities. Show a bearing for rumours, the identified relic in a muted colour after discovery, and the full object and its date of arrival once it is active. The seal records unification. Click an exhibit to see the benefit. The workshop links for a neighbouring community show the total work rate including any current feast.

## Island chart

**Decision · 2026-12-17.** Show the whole island even on the widest Free Play maps. Use compact symbols for settlements at this scale. Select a plot and choose **Zoom to plot** or press Z. Display nearby buildings and road segments individually. Selecting a nearby plot keeps the chart still. Keep a distant selection in view, including when using the arrows. **Whole island** or Z returns to the overview with the selection intact. Apply the same controls when visiting Gullhaven.

Open or dismiss the chart with M. The corner map also has an M button. While the clock is stopped, choose Settlements, Supply, Roads or Frontier with the tabs or 1–4. Select a plot or name, use the arrows to cycle places in this layer and press Return to travel. Keep an active building or road tool when travelling. Inspect a facility, stalled order, traffic, garrison or known landmark from the chart. The supply arrows visit only plots without a connection or with outstanding demands beyond booked goods. Show reachable ground and potential expansion around a selected garrison. Keep unidentified neighbours off the map. A visitor can travel and inspect without giving orders.

## Expedition review

Show **Assembling at gate** in the Council and on the island while a paid team is still at the departure post. In a battle review, check or uncheck any eligible guard across all nearby posts. Use plus and minus for single soldiers. Four shortcuts select quarters of the available force rounded down, ending with All. Below four soldiers offer each count directly. Veterans first or Recruits first fills the chosen number by rank and then distance. Both show exactly which guards will go. **Decision · 2026-12-22** (owner). Each garrison lets go only the share the military orders allow; the rest of its guards stay on the list, so any of them can take the place of another. Show the people staying behind, the strength of the travellers, provisions and the estimated chance of winning. Disable sending an empty party. **Most experienced** restores the strongest allowed party. Selecting guards and checking the odds never spend food or roll a result.

## Partners

From Council or the map, open a joined village. See how the village joined, its relic, completed trades and match victories. Show the post and switch departure points when more than one reaches the settlement. Choose a caravan for the next local commission, or tug-of-war for friendly competition. Link ingredients to their stock reports and show actual cargo on each leg. Review a team by name before departure. The [partner walkthrough](partners_test.gd) follows a delivery, a match and withdrawal of the last garrison.

## Marking woodland

**Decision · 2026-12-17.** Inspect the forester's hut and choose **Plant a grove**. This mode shows clear ground in green, clearings in gold and each requested planting with a sapling marker. Click the same spot again or use Clear to withdraw the order. Right-click stops marking. An ordinary click on cleared land opens construction. At the hut switch between **Automatic**, **Replant only** and **Orders only**. Finish an active planting before applying a change. The woodcutters’ inspector shows how many trees a working forester can replant. Choose **Visit forester** to inspect the serving hut, or start a **New hut**. If every reachable hut is inactive, explain why. A visitor can only watch. Exercise the same hit targets in [the nursery check](nursery_test.gd).

**Decision · 2026-12-17.** Mark game in reach when placing a hunter’s hut. Show the area a hunter can walk, the nearby animal count, the current animal and both racks. From the hut or the ledger, inspect all sources for hides. Keep the chosen source when switching between supply and the production map. A different view never reroutes deliveries. See the [walkthrough](gamekeeper_test.gd) and Woodland in the [handbook](handbook.gd).

**Decision · 2026-12-22.** The panel of a storehouse shows its shelves like the Hall's. **What comes and goes** opens the [settings of this store](storage.gd), for a Hall and a harbour as well: pick Collect, Send out or Refuse, then click the [goods or people](stores_test.gd) it holds for. A green arrow goes in, a gold arrow goes out and a red bar refuses. One button sets the rule for everything on the page, or clears it if everything has it. Next store walks through all Halls and storehouses. Keep the visiting town read-only.

At a full hunter’s rack, link to the exchange or plan one. Choose a good, then choose the number of uncommitted units to keep at the Hall. Show live free counts, a quote for a pair and the minimum needed. Editing the draft leaves deliveries and work untouched. Applying changed terms or stopping sales returns unused goods through normal deliveries. An exchange may pause work. Its trade always follows village orders. See [sale controls](selling_test.gd).

The trading house shows [all six merchant orders](merchants_test.gd), required goods, island totals and payout. Trace any item through supply. Allow a single shipment, repeated deliveries or cancellation. Show whether an order is active or already fulfilled.

## Campaign

Choose Campaign or press C at the title to open **The Lantern Route**. Select an island on the chart, select its keepsake, use the arrows or press 1 through 5. All five opening letters are visible from the start. Only an unlocked island can start. Keep a saved finish alongside the reply. Show the selected community's best time at the last port. Make the checkpoint policy visible before starting or replaying.

**Decision · 2026-12-22.** In a chapter, replace the small charter with a card that puts the [old gate](../view/gateway.gd) first and one open request of the letter below it. Before the gate is found, name only its direction from the Hall and never its place, on the chart or anywhere else. Afterwards show how many points the border still lacks, and lead there from the card, the log and the chart. A click on the arch opens its own panel. When it wakes, pause on the letter with the open gate and offer the next chapter. See the [walkthrough](gateway_test.gd).

V or Log shows the complete list. Show work already done and direct actions for finding or planning a workplace, checking an ingredient or following a particular rumour. Charter stages stay accessible through C. Upon completion offer continued play, a manual save, or the next island via the map. A completed entry remains available from the card. The [campaign walkthrough](campaign_test.gd) follows each path through to replay.

**Decision · 2026-12-17.** Name each tree under the pointer and on the island chart. Show its actual form, stump or growing sapling and the seconds left to maturity. A clearing on the chart inside the border leads to the hut covering it or the forester building tool if no hut can reach it. Keep visitors read-only. Verify the [life of a tree](tree_chart_test.gd) in all five landscapes.

## Trace supplies

**Decision · 2026-12-17.** Select a building waiting for construction or workshop materials. Choose **Trace supplies** or press **K**. The report pauses both islands. Choose any outstanding ingredient. Show the count needed, here, due and still short. Draw the relevant sequence of workshops from left to right with the requesting site on the right. Follow an assigned load for this site or visit one of its suppliers. A missing producer can be planned on the home island. While visiting, only allow inspection. Keep the existing ledger and production map accessible.

When several orders or ingredients are waiting, describe a useful next step. Do not promise that free supplies will go to this site. Priority and competing orders still matter.

**Decision · 2026-12-18.** When no logs or planks are available and no shipment can be followed, [show](pages.gd) the cost of the first sawmill. Keep its usual producer shortcut and put the missing steps next to it. Woodcutters and a forester require no materials, a quarry needs two logs. The [lean shore](../core/charter_test.gd) has to produce planks with no hidden reserve. [Check both supply pages](shelves_test.gd).

## Residents and equipment

**Decision · 2026-12-17.** Open the island census with N or the resident count. A home shows its own household. Give access to the full roll and the tool chest from the Harbour hall. Show where a person lives, their current task and any issued trade tool. Distinguish the walk to hand back equipment from the walk home. **Decision · 2026-12-20.** Count only households as population. Include Hall carriers in Transport so roads remain inspectable without suggesting these workers can be reassigned. List the usable, reserved and issued quantities of each tool separately. Show village and fair tools in separate drawers so the symbols stay readable. Click the drawer or use the arrow keys to switch. A shortage opens the right drawer at the missing tool. Show the maker, materials and delivery stage of a missing tool. Offer a visit to the workshop or a way to build it and an order for a spare. Visiting another island permits inspection only.

## The island fair

**Decision · 2026-12-17.** Teach the new trades through [illustrated chapters](handbook.gd) with playable links. The Work crews chapter opens Residents and Equipment. Printed books, Cloth & dyes and Sea charts link to the production maps. Island fairs offers the existing pavilion or the plan to build one. From a rival island, return home before issuing an order.

Open [the programme](invitations.gd) from a finished pavilion. Show all four events at once, their benefits, previous visits, supplies and guest requirements. A good opens its stock record. Link to Council for an unmet neighbour requirement. Distinguish an invitation from the arrival, the performance and the return trip. Until the goods are committed, allow withdrawal. Once the hosts welcome the guests, keep the performers at work. [Check](invitations_test.gd) the buttons in each phase.

**Decision · 2026-12-17.** Give the Hall two drawers, 42 village tools and 21 fair tools. Keep each shelf in the ledger and the Hall at up to nine items. Use each title’s measured length to share the narrow Hall panel. [Check](shelves_test.gd) all 59 goods, seven shelf names and every purchase area.

**Decision · 2026-12-17.** Show [pier duties](duties.gd) by role and project stage. Distinguish timber, raising the rig and loading provisions. Tell the operator drawing in the cart from the person guiding the cargo. [Check the wording](duties_test.gd) with actual crew assignments and the available panel width.

**Decision · 2026-12-17.** Show the work of the seller and the clerk separately. At the inn, use the actual menu to distinguish ale and honey from cider and two meals. [Measure](duties_test.gd) both sets of duties at the width of the crew panel.

**Decision · 2026-12-18.** Initiate a scouting trip or a soil test from a connected flag. One click sends either; neither asks for a target. Show how many steps the scout has left, and progress and recall at the flag. A geologist’s first dig starts a local survey of up to four seams. Keep active assignments, discoveries and survey markers legible at both chart scales. Explain staffing and sight in the scouting tower card. [Check the trip in play](exploration_test.gd).

## Reports and transport decisions

**Decision · 2026-12-18.** Press **Y** to [visit an event](reports_test.gd). Filter by Town, Land, Council or Watch, or use Workshops to visit the least active workplace. Select a good in the [ledger](shelves_test.gd) to give it alternate freight priority, switch to another good or cancel. In Equipment, order one missing implement or cancel before it is fitted. The next eligible kit at the Hall fulfils that order. Hide player-only actions while observing another settlement.

**Decision · 2026-12-18.** The ledger shows the payment in goods to obtain one unit from the Hall. Show both sides of each order, including returns in the next ship, exchange and trading house displays. Leave space for the stock of each item on the top strip.

**Decision · 2026-12-18.** In an undecided Harbour Race, open Challenge from the race card or the founding Hall. Show both sides, the chances, one-loaf price and the consequences of losing before a separate confirmation. Keep racing cancels with no cost. Display the round score, then offer a separate recovery order. The losing player can inspect both shores. The winning player can open the captured exhibits through the Hall shelf. See the [interactive check](challenge_test.gd).

**Decision · 2026-12-18.** Turn clockwise with Q, counterclockwise with Shift + Q, or use the arrows in the top right of the minimap. Keep R for roads or the placement preview. Keep the chart and minimap north up, with a viewport outline and travel commands that work from any angle.

**Decision · 2026-12-18.** Space shows one roof or a golden pennant per visible site and no mineral overlay. Offer **Place flag** in every selected plot menu. Show a short flag prompt on ground without room for a building. Place the flag only on confirmation and leave it selected.

## Statistics

**Decision · 2026-12-22** (owner: as close to Settlers II as possible). [Statistics](statistics.gd), opened with G, from the island menu or from the ledger, shows the eight figures of Settlers II over the last 15 minutes, 1 hour, 4 hours or 16 hours at normal speed: size of the country, buildings, inhabitants, goods, military strength, coins minted, productivity and enemies beaten. The list beside the chart gives today’s value and the change over the time shown. Point at the line to read an earlier value. In a race both towns run in one chart, with both values in the list. **Goods made** has one small chart for each of the fourteen goods of the original. Each has its own scale and names its peak. [Open every page](statistics_test.gd).

## Garrisons and town orders

**Decision · 2026-12-22** (owner: as close to Settlers II as possible). [Town orders](priorities.gd), opened with O, from the island menu or from a garrison, has four pages. **Goods** sets the shares of food, grain, iron, coal, logs, planks and water for every trade that takes them, from 0 to 10. **Carriers** lists the fifteen groups of goods in the order they are lifted; choose one and move it up, down, to the top or to the bottom. **Tools** sets the chance of each Settlers II tool and tells how many lie in the chest. Each page has its own way back to the defaults. **Military** holds the scales of Settlers II: who mans the garrisons, how many may attack, and how full garrisons are inland, near the border and at the border. Each row tells what its step means for a full fortress, and one button goes back to the defaults. A garrison follows these orders until the player sets a number for it; **As ordered** hands it back.

**Decision · 2026-12-20.** An occupied post names its captor and links directly to the appropriate Council meeting. Withhold staffing, destruction and drilling there. The catapult is a building with a card of its own (2026-12-22).

## Destroy

**Decision · 2026-12-20.** Name the destructive action and warn about the unusable plot before confirming. Clicking embers reports how long until the ground clears. A building flag also names the buildings it will destroy.

## Boatbuilding

**Decision · 2026-12-20.** Order from a specific fishing hut or let the shipyard choose the nearest eligible one. Name the cost and benefit, indicate the order on both panels, and allow cancellation at the yard.

**Decision · 2026-12-22.** The shipyard's panel offers [Boats or Ships](quay.gd) and shows the step of the ship on the slip.

## Harbours and ships

**Decision · 2026-12-22.** The panel of a [harbour](quay.gd) shows its shelves and offers **Expedition** and **Exploration**. While one is in preparation its line says what has arrived and the button cancels it. A ship that waits for orders replaces both buttons with **Give orders**.

Click a ship to open [its card](skipper.gd): name, task, harbours and hold. The view follows it. With an expedition on board the card has the six arrows of the Settlers II window. An arrow without a free harbour point is dark. **Found colony** is offered where the ship lies at a free point, **Sail home** everywhere else than at home. The arrows point the way on the screen, also after the island has been turned.

Harbour points show an [anchor](../view/site_mark.gd) with the plots, wherever the land is known, and as goals of a ship that waits for orders. Ships at the same mooring lie at anchor beside each other. Check [all of it](harbour_panel_test.gd).

## Plot visibility

**Decision · 2026-12-20.** Space shows the site symbols without a hover message on the landscape. Toolbar hints, the size legend and click actions remain available. A building selected for placement still explains its cost or a failed site. Check [both modes](sites_test.gd).

## Plot explanations

**Decision · 2026-12-20.** On the [site card](site_actions.gd) give the player the actual reason for a flag-only opening, including granite or a temporary route home. If all usable entrances face unclaimed land, [explain the border constraint](sites_test.gd) even when the centre can take a flag. The Space overlay stays quiet. [Moss Isle](../core/building_sites_test.gd) checks a worked-out seam with two remaining outcrops.

## Mountain sites

**Decision · 2026-12-22** (owner). Every free mountain point shows the [mine badge](../view/site_mark.gd), a snowy peak with an adit, beside the badges for small, medium, large and special plots. Any mine may stand there without a survey; a geologist's sign on the point stays legible beside the badge. Space is a setting, as in Settlers II: the plots stay on show while the player builds, lays roads and moves flags, until Space hides them. Check [both](sites_test.gd).

## Boat road orders

**Decision · 2026-12-20.** Show Boat road on owned flags with a clear launch. Share the road controls for bends, undo and cancellation. A bend in open water offers Continue. A legal shore offers the end flag. Connect immediately to an existing shore flag. Selecting a buoy shows a freight crossing and its rower, with no land flag or mule controls. [Click through the crossing](boat_road_test.gd).

## Point under the cursor

**Decision · 2026-12-20.** Keep the mouse free for menus. On the island, six marks meet at the nearest visible point on the raised terrain. Hovering and clicking target the same point. Show the largest available site symbol and a pennant when both are possible, just the pennant beside a granite outcrop and a road symbol beside an existing flag. An unflagged street can offer both inspection and a split. A coral cross means blocked. A mint mark means the active tool accepts this point. In road mode, pointing at a building targets its entrance flag.

Let Space show the map of available plots without a second copy of each icon or a hover tooltip. Keep the lower marks beneath the hovered plot symbol and its silhouette clear. Leave buildings, menus, hidden controls, observation mode and camera dragging clear of the normal cursor marks. [Check real clicks and turns](point_cursor_test.gd) in all four camera views.
