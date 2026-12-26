# Island simulation — Spec

## Land and movement

- The landscape, seed, size and resource choice determine the outline, forests and stone outcrops. Every island provides an eastern cove, starter timber, granite and clear ground by the Hall.
- **Decision · 2026-12-20.** Each point has six possible neighbours along the edges of the terrain triangles. Roads, ferry lanes, doors, paths across country, sight, claims and work areas use these same points. A road can meet another road only at a flag. Each building has a single entrance flag on one of its six edges. A road behind a house does not serve it. Routes cannot cut through a building or a reserved foundation.
- An automatic spur starts at the chosen front and seeks a connected flag. Keep unmarked stretches intact even if they run beside the proposed building. With automatic roads turned off, place just the entrance flag and wait for the road. Tearing down a flag also retires every ordinary building facing it. **Decision · 2026-12-22** (owner; replaces the choice to keep the buildings). Only a Hall outlives its flag and keeps an opening for a new road.
- Widening and paving come from sustained traffic. Each improvement multiplies travel speed by 1.5. Clearing a road removes its improvements.
- **Decision · 2026-12-20.** In Free Play, start at an owned flag and keep one clear point between any two flags. A one-link doorstep remains possible. Reserve existing roads for junctions. Recheck the whole [draft](streets.gd) at commitment, including both endpoints. [Verify splits and staffing](roadworks_test.gd). Prepared districts and existing streets may retain earlier, shorter sections.
- **Decision · 2026-12-20.** All six level edges have the same base travel time. A carrier keeps one pace between flags. Residents and guards keep one pace for a whole walk. Slope, road upgrades, meals, the mule, harness and Wayfinders' Day affect travel time.

**Decision · 2026-12-20.** Sample a continuous shoreline around the triangular grid to keep coasts smooth. [Check the six neighbours, second ring, bounds and travel costs](grid_test.gd).

## Planning

- A village begins with a Hall, woodcutters, a forester, stonecutters, farm, fishing hut and all three sizes of home. The initial radius is 9 plots, the Settlers II headquarters claim (7.25 until 2026-12-21). A finished garrison extends the boundary only after a guard arrives. **Decision · 2026-12-22** (owner: as close to Settlers II as possible first). From then on the land is held with or without a road to the building; only new guards and coins need one.
- **Decision · 2026-12-20.** In Free Play, all six terrain faces must allow a foundation. Water excludes flags too. Six mountain triangles take any mine, with no survey. A mountain fringe, a boulder or a fire on an adjoining edge leaves only a flag. A tree or a sapling on that edge leaves room for a small building. A shoulder of steep terrain can reduce even a level footprint. Keep buildings two steps away from a new large centre and leave three contiguous spaces clear for its wings. The road can reach the front. Check both players in a Free Play race the same way.
- Each building requires a small, medium, large or special foundation. Allow smaller buildings anywhere a larger foundation fits. **Decision · 2026-12-22** (owner). Every building Settlers II knows [costs](catalog.gd) what it does there, in planks and stone; nothing is built from logs or for free. Our own gatherers cost two planks like a Settlers II hut. The usable size follows the Settlers II rules (2026-12-21): no building beside another, at most medium within two points of one, small beside a tree and on steep second-ring ground, a flag only beside granite, fire or water. Sizes follow Settlers II (2026-12-21): huts such as the woodcutters, forester, stonecutters, fishing hut, well, barracks, guardhouse and lookout tower fit a small plot; workshops, gardens, salt pans and the watchtower need medium; the fortress, farms, stables and kiln require Large. The Harbour Hall and civic landmarks take Special ground. Large and special ground keeps the points behind the flag clear for the wings. Preserve existing structures when neighbours change.
- A build order can wait for supplies. Automatic connections are optional. When clearing a road disconnects a building, leave it in place and let the player reconnect it.
- Any building may stand wherever its size fits (Settlers II, 2026-12-21). A gatherer far from its resource simply finds nothing to do; the apiary needs trees and the gold wash granite within three points to work. Place an iron, coal, gold, granite or copper mine on any mountain point (Settlers II). Mountain points hold 0 to 15 units of ore; a shift takes each unit from the nearest point within two that holds the mine's ore. The mine panel shows the ore left in reach. When none is left the mine idles and its miner stays, as in Settlers II. Only the trading quay needs coastal ground. The shipyard works with a coast within eight points of its flag, the sand pit and salt pans within seven. The quay and light are unique. Three fulfilled orders unlock the light.
- `catalog.gd` owns all costs, recipes, barter offers and labels. The forester and woodcutters need no materials. A walkable plot of land is enough to restart timber production.

## Housing

Nobody lives in homes (Settlers II, 2026-12-21). Every resident lives in a Harbour Hall or a storehouse. Every Hall starts with 52 helpers and 46 guards and raises one more every 25 to 28 ticks while it has fewer than 100 idle helpers. The cottage, courtyard house and terraced homes remain in the catalog for old records only and cannot be built.

## Supply and residents

**Decision · 2026-12-21** (replaces 2026-12-17). Each resident has a permanent identity and lives in a Hall. A job goes to a worker of its trade, otherwise to an idle helper, who takes a new tool from the stock of the Hall he lives in. The tool is used up: the worker keeps trade and tool for good. Stopping production keeps the crew inside; giving a building up sends its workers to the nearest Hall, where they move in. Count the founding guards among the Hall's residents. Only a Hall with an unbroken road to the job can send somebody.

- Send an idle resident from a nearby connected home to collect the required tool at a Hall. Order the exact tool from its maker when the Hall runs short. Water drawers and carriers require none. Keep the crew for consecutive batches when their work can continue. Pause, cancel, exhaust the job or destroy to release a crew. A full local output rack also releases a production crew, even partway through a batch. Keep the work and supplies for when there is room again. Return tools at the Hall, then walk home without a profession. The Hall can issue a returned tool immediately. A resident becomes available after getting home.
- **Decision · 2026-12-20.** Staff every connected stretch and doorstep from a reachable Hall even before the first order. A Hall with only its own flag keeps its porter inside until the first connection or delivery. A disconnected Hall calls its unused porter back. Give each a dedicated carrier independent of household capacity. Between calls a carrier waits on the road halfway along the section. **Decision · 2026-12-19.** While its road has more to carry, a carrier does not walk back to the middle. After putting a load down they lift the next load of their road at the flag just reached, stepping back to it from the door after a delivery indoors. With loads at the other flag only, they walk straight there. A load at the flag where the carrier stands goes before an older one at the other end. **Decision · 2026-12-22.** As in Settlers II there is no pause at the flag and no queue at its pile: set the load down on arrival and set off for the next one at once, at the full pace. A carrier on the way back to the middle takes a new load from where they are. Quiet carriers keep their assignments. A flag is still a place to dispatch a geologist or a scout.
- **Decision · 2026-12-22** (replaces oldest first). A carrier lifts the most urgent good in the Settlers II [transport order](haulage.gd), which the player may change group by group: coins and donkeys, weapons, ale, iron, gold, ore, coal, hides and leather, boards, stone, logs, water, food and our own goods, tools and boats. In Settlers II a donkey walks to its road by itself; ours is led and must not wait behind freight. Within a class take the oldest load. Alternate a selected priority good with ordinary pickups. A newly inserted flag splits the road at that point. The current carrier remains with the occupied stretch.
- **Decision · 2026-12-22.** A Hall and a storehouse hand out their goods in the order they were asked for, as in Settlers II. Only at the flags does the transport order decide. Otherwise a harness or a compass would never leave a busy Hall. So that no load stays at a busy flag for good either, every road serves its oldest load for one spell in eight. This spell is our own: Settlers II has far fewer kinds of goods and no such rule.
- Carry one item per trip on foot. Each mule has two baskets. Up to six goods can travel together when pickup and drop are identical. A train takes the whole trip by itself. At a flag lift the first basket of each animal together, then the second a beat later. Reserve and release each of the eight ground places independently.
- Stock is either free at a supplier, reserved for pickup, in a carrier’s hands, resting at a flag or held at a destination. Outstanding requirements exclude promised deliveries, extra workshop buffers, paused sites and optional meals.
- Fulfil priority requests, construction and normal demand in that order. Treat a party packing at a garrison as a priority request until it leaves or the player recalls it. **Decision · 2026-12-22.** When operating workshops cannot all have a good, divide it by the Settlers II [weights](shares.gd), for grain mill 5, brewery 3, cattle farm 3 and stable 2. Every other good goes to the trades that want it in equal turns, so no workshop goes without because another stands nearer. The player may set each share of food, grain, iron, charcoal, logs, planks and water from 0 to 10. Building sites take fresh planks as one more trade, with 10 against 4 for each toolmaker and 2 for the shipyard. A trade set to 0 gets no fresh goods, only what lies in a store, as in Settlers II (`GamePlayer.cpp:700-755, 1041-1174`). Within a trade the emptiest workshop comes first, then the nearest. A finished good picks its buyer by the same rule as it leaves the workshop. Otherwise within a priority level rotate service after the last order to give later workshops a turn when supplies run low. **Decision · 2026-12-20.** When at least half the manifest is occupied, reserve a turn in four for unclaimed output bound for a Hall. Fill unused space with the remaining surplus. Producers keep local inventory and stop when full.
- **Decision · 2026-12-18.** Accept every unclaimed product at the connected Hall, including gear and by-products. A delivery to the Hall never interrupts a shift. **Decision · 2026-12-22.** The person who made a good carries it to the building’s own flag, one at a time, and sets it down there. While that flag is full they wait inside and make nothing new. There are no output racks. Flags retain eight places. An exchange's reserve controls only what it may sell.
- Goods under way are not limited (Settlers II). Nobody sits down to meals; bread feeds the mines. Food gives no transport bonus. Shortages never remove the last carriers.
- Keep new foundations clear of a current field trip or expedition until the return. A party leaves through the staffed building’s entrance and follows roads and clear ground when possible. A blocked land route prevents departure.
- Only foresters replant trees. A stonecutter takes a random free rock face in the nearest ring within eight points that has one. Each outcrop holds 32 to 40 blocks. Settle the yield once per completed delivery to the yard. At zero expose the ground, move to the next face or release the worker. A new stonecutters’ workshop costs two logs so the island can recover without a stone reserve. A workshop stops while paused or disconnected. Let a surveyor walk to the site, then level the plot while supplies arrive. Wait for level ground, a full construction crew and every material before assembly. Keep materials on site until completion and return them to the Hall if the project is cancelled.
- The trading quay collects orders in sequence, loads each ship for ten seconds and leaves a shipment of goods on the quay. Record its departure only once the order is consumed. Count the walk along the quay before loading begins. Let the crew go home along the same planks. The sequence repeats after four voyages.

**Decision · 2026-12-22.** Goods are shared out as in Settlers II. Sites are supplied in the order they were placed; a later one goes first only if it lacks clearly less (30 points for each place in the queue, 20 for each missing piece). A priority site still precedes them all. A workshop keeps up to six of each input. When a Hall and the storehouses hold ten planks or ten stones or fewer and there is no woodcutter or no sawmill, both goods go only to these two buildings until both work. A message marks the start and the end of this [emergency rule](emergency.gd). See the [check](mine_food_test.gd).

**Decision · 2026-12-16.** Let players plan beyond current inventory. A string of sites can wait for a shortage to clear while the player extends supply.

### Order tracing

Account for stock at the requesting site and parcels already assigned there. Trace only the current batch or building, excluding optional buffer stock. Distinguish units already in transit from a likely source for the next delivery. A workshop on hold can still supply goods it made earlier. If no stock is free, check what the producers themselves need to open and to work. A courier already carrying the good to a different workshop cannot satisfy this request.

## Road traffic

- Mark the two ends of a road. Carry each load from flag to flag over every intervening bend, whatever the length. Add an intermediate flag only by player choice. A branch begins or ends at a flag. Touching streets stay separate unless the player connects them. A door opens onto an adjacent flag.
- Destroy a flag to clear all its incident roads until the next stop in each direction. Keep the surrounding flags. Remove the road immediately, even while paused. Return displaced people and mules with their loads to the nearest Hall. Rejoin a surviving road at the first opportunity. Destroying a building leaves its flag and roads.
- At most eight goods fit on the ground at each flag. Put each parcel down there, then have the next crew walk back for it. Keep the place occupied until that crew picks it up. A crew must have a place for each parcel at the receiving flag before setting out, including the second item on a mule. A full stop holds up goods that would come to rest there. Other roads can keep moving. **Decision · 2026-12-22.** The place a worker sets out for with a finished good stays free for them.
- If a building is the next step from the receiving flag, the same people walk through with the load and deliver inside. This includes two buildings sharing an entrance flag. Pass through even a full flag. Use no storage place there, record only one trip and walk back to the assigned post. A mule may combine two through orders when they enter the same building.
- Count every good once and keep it booked to its destination. Changing flags preserves all loads. **Decision · 2026-12-18.** The carrier of a road collects from both of its flags. A stationed pack animal and the carrier both wait by the road between calls.
- Measure each flag-to-flag stretch independently. At normal speed, 80% active time over five minutes widens it for one donkey and makes walking on it 1.25 times as fast. A four-window average of at least 80% paves it: 1.5 times as fast, still with one donkey (Settlers II, 2026-12-21). Set the donkey limit to Auto, none or one. Idle animals and trained stock at the relevant Hall determine whether one is available.

## Charter and exchange

The charter counts milestones in order. Progress can accrue before a chapter is reached. Produce six planks and six loaves, draw six buckets of water, trade once, weave four cloth, complete three trades and light a coastal beacon. Each completed milestone advances the charter. The settlement remains playable after victory.

The Hall exchanges a specified number of free goods on its shelves for one requested supply. Goods already reserved for delivery remain on the shelf. **Decision · 2026-12-22** (owner; replaces the refund of half the cost). [Destroying](fire_test.gd) works as in Settlers II: nothing is given back, everything inside is lost, also in a storehouse, and goods still on their way turn off to a warehouse. A building site goes without a fire. The flag and its roads stay. The Hall cannot be destroyed. Preserve occupied territory when withdrawing guards. A destroyed garrison stops granting land immediately.

**Decision · 2026-12-23.** In dry weather or snow the [ruins](fire_test.gd) burn for 410 ticks and cool for 206, about 185 seconds altogether at normal speed. Falling rain quenches a blaze up to twelve times as fast so a steady shower can put out a fresh fire in 10–18 seconds. The effect builds with the rain and subsides with the last drops. A brief shower still shortens the blaze. Rubble keeps the plot closed for the same 206 ticks in any weather.

## Starting choices

**Decision · 2026-12-23.** A Land battle gives each player a founding Hall with the chosen stock, the same complement of people and a distinct claim. The five existing communities keep their specialties. Planned civilizations never take part.

- **Landscape** sets the coast, vegetation and terrain (2026-12-21): desert on the savanna, swamp in the wetlands, snow on high mountains and lava on the savanna's, all kept ten points from the Hall. Choose Meadow, Fjords, Savanna, Wetlands or Strait. The starting harbour is on the eastern shore in each. Keep access to timber, stone, game and coastal trades. The two towns racing each other must see identical terrain. The five chapters introduce the landscapes in this order.
- **Size** changes the coastline while keeping a navigable bay and the same claim distances. [Large](large_islands_test.gd) in Free Play gives at least five times as many connected land plots as the earlier Large setting on the same shore and seed. Keep the land of older saves, hand-set campaign openings and Small and Medium islands. Scale wildlife on new Large islands with both land and resources.
- **Decision · 2026-12-20.** In Free play group new granite into outcrops with adjoining faces. Keep the starter quarry and reduce scattered stone even at high abundance. Clearing a face never moves the others. Campaign districts retain the quarries and passes used by their routes.
- **Resources** changes how many trees, stone outcrops and roaming animals are on the island. Sparse still gives access to starting timber, a grove and a stone source. Even abundant forests need a forester to replant them.
- **Decision · 2026-12-22.** Trees, granite and shrubs stand on green ground only: every triangle around their point is meadow or water ([terrain.gd](terrain.gd), `green`). A mountain has ore inside and no boulders on top. Granite the terrain takes away is made up for only where an island keeps less than three fifths of its share, at the foot of the mountain first. The Hall’s first granite always lies on meadow.
- **Supplies** sets the stock of the Hall. Lean, Standard and Generous are independent of the island size and natural resources. In a race give each town the same settings. The [opening table](island_options.gd) specifies the quantities. **Decision · 2026-12-22.** The founding Hall opens with the wares and tools of a Settlers II headquarters: Lean, Standard and Generous follow RttR's Low, Normal and A lot starts (Standard: 24 logs, 44 boards, 68 stone, 8 bread, 4 fish, 6 meat, 16 iron ore, 16 charcoal, 12 boats, 6 ale, 6 swords, 6 shields, and 16 hammers, 6 axes, 8 sickles and further tools). Goods only this game has keep their own amounts. RttR's specialists live in the Hall with their tools (Standard: 8 woodcutters, 4 foresters, 4 sawyers, 4 stonecutters, 2 hunters, 10 iron miners, 2 tool joiners, 2 swordsmiths, 2 shield makers, 10 builders across our construction trades, 6 surveyors, 6 geologists, 2 scouts), and its 4, 8 or 16 pack donkeys. A Hall founded later opens with the same again: the opening amounts, not what the first Hall has left.
- **Free play** starts with one Harbour Hall and its flag. It houses 52 helpers and 46 founding guards.
- **Decision · 2026-12-24** (owner). Free play has [nine advanced settings](#advanced-settings) on a page of their own.
- **Guided village** starts with the village supplies and the charter. **Bare shore** starts with the same headquarters wares. The first woodcutters and forester are free.
- **Harbour race** gives both towns just a Hall on separate copies of the same island with the same supplies. The first town to complete the charter wins. Matching finish ticks result in a draw. Both economies continue after a charter win or draw. On an island filled to its shores, Gullhaven pulls down one hut to make room for its beacon and rebuilds it afterwards, as a player would.

**Decision · 2026-12-18.** Allow one optional [guard challenge](siege.gd) before either town wins. Spend one free loaf at the founding Hall. Retain one sentry on each shore and field up to six available guards per side. **Decision · 2026-12-24** (owner). They fight one pair at a time until one side has nobody left, and the dead stay dead. The losing Hall falls and its town burns down. Its stores and relics lie in the ruins, accessible to the victor. Both economies wait for the verdict. The winner's economy resumes. Outlying Halls, issued gear, personal tools and goods outside the Hall stay with their original island.

The player orders recovery on victory. Gullhaven orders it five game seconds after winning. A resident collects a bow from the Hall and accompanies a recovery ship from the entrance flag. Only when it reaches the ruins do the goods and relics leave them. Goods in transit are visible in stock reports. The scout walks the chest inside, returns the bow and releases the cargo, then goes home. Repeated relics count as separate finds and apply their effect once. Captured objects leave the local exploration and unification record untouched.
- Choose a fictional community for any of the three starts. Aurelia specializes in iron mining, smelting and toolmaking. The Saffron League specializes in gold, coin and leather. The Fjord Clans specialize in fishing, timber and planks. Jade Rivers specializes in grain, cloth and water. The Torc Kindred specialize in cattle, ale and stone. Each specialty advances work 25% faster. The two sides of a race share the same specialties.

**Decision · 2026-12-16.** Make competition optional. Use an economic race so both players pursue the same visible goal without changing the quiet village mode.

## Advanced settings

**Decision · 2026-12-24** (owner). A new free island can be opened with other rules. The [settings](island_options.gd) belong to the island, are saved with it and never change afterwards. They hold for every town on it. With the usual ones, in bold, an island is the same as without the page. The campaign does not offer them.

| Setting | Choices |
| --- | --- |
| First season | **spring**, summer, autumn, winter |
| Length of a season | 7½, **15** or 30 minutes at normal speed |
| Cold and heat | only to look at, a quarter slower, **half speed**, quarter speed |
| Map | **explore it**, land known, all in sight |
| Mines | **run out**, never run out |
| Research | **for everybody**, for nobody |
| Soldiers at the start | 20, **46**, 92 |
| Ground and weather | **each people differs**, all fight alike |
| First attack | at once, **by difficulty**, after one hour, after two, never |

- **First season.** The year is entered at that point. A town opened in winter begins in the snow. The first summer still has no heatwave. On an island opened in autumn the letter about the bathhouses comes half a season ahead.
- **Length.** Winter, heatwave, orders and letters stretch with the season; day and night do not. A log lasts as long as ever, so a long winter burns twice as many. The length also counts where the seasons are only to look at.
- **Strength** changes the pace of work and of walking. What cold and heat mean to soldiers stays the same.
- **Land known** puts the coast and the land on the map as if seen long ago. Towns, soldiers and villages there stay unknown. RttR has this as a map already explored under the fog. **All in sight** shows everything to everybody, opponents included. Villages are found from the start; treasure still needs a scout.
- **Mines.** A mine with food never uses up what lies in the mountain (RttR's inexhaustible mines). It still needs ore of its kind within reach.
- **Research** for nobody: no town has an academy, and buildings, roads and soldiers stay as they are.
- **First attack** is the time before opponents set out on an attack or build a catapult. They always help a neighbour's garrison and defend themselves. "By difficulty" is 45, 30 and 18 minutes for Easy, Medium and Hard.

[Check every setting, wrong values and a reload](advanced_test.gd).

## Seasons that matter

**Decision · 2026-12-24** (owner; our own, Settlers II has no seasons). In winter and in a heatwave people who are neither warmed nor cooled [get half as much done](climate.gd). This holds for craftsmen, carriers and builders. Nobody falls ill, dies or stops, and food, harvests and buildings take no harm. New free islands begin this way and can be opened without it, or with [milder, harsher, shorter or longer seasons](#advanced-settings). In the campaign only Winter Stores has it. Islands begun before keep their old rules.

- **When.** Winter is cold from its first to its last day. The second day of summer is a heatwave without rain, except in the first year. The Fjords turn cold a day earlier, on the second day of autumn, and have no heatwave. The Savanna has no cold and no snow, and is hot all summer from the second year on.
- **The bathhouse** is a medium building for three planks and three stones, with one keeper and no tool. It warms or cools every place within nine points, the reach of a guardhouse's land. In the cold it burns logs or coal, whichever the stores hold more of; a share of nothing in the distribution rules one of them out. In the heat it uses water. One piece lasts 45 seconds of the island clock and it holds six. It orders them one season ahead and rests for the remainder of the year.
- **A fire of one's own.** Bakers, smiths, brewers, glassmakers and others who work at a fire are warm in winter without a bathhouse. In the heat they suffer like everybody else.
- **One letter** comes a season ahead, and only if workplaces lie outside the reach of every bathhouse. It says how many.
- **Rivals** live by the same rules. They put a bathhouse in the middle of at least three uncovered workplaces before the season comes.

**Decision · 2026-12-24** (owner). The weather also tells the peoples apart in a fight. Whoever suffers lands a quarter fewer blows, whoever is at home in it a quarter more. Hits, ranks and healing stay as they are. [The ground](#the-ground-of-a-fight) adds to it, and the same limit holds for both.

| People | Winter | Heatwave |
| --- | --- | --- |
| Aurelia | suffers | unaffected |
| Saffron League | suffers | stronger |
| Fjord Clans | stronger | suffers |
| Jade Rivers | suffers | unaffected |
| Torc Kindred | unaffected | suffers |

A garrison near a working bathhouse does not suffer and keeps its advantage. Attackers stand outside and are never sheltered. A village fights before its own hearths and counts as sheltered. [Check the calendar, the reach, the pace, the letter and the odds](climate_test.gd).

## Harbours and ships

**Decision · 2026-12-22** (owner). [Harbours](harbours.gd) and [ships](ships.gd) follow Settlers II.

- A map has harbour points on its coast, one for each 64 points of shore and usually at least two, eight or more points apart. They show as anchors. A harbour stands only there, needs a large plot and costs four planks and six stones.
- A harbour is a [storehouse](#local-industries) with land of its own: a hexagon of eight points.
- A [shipyard](#the-long-crossing) builds boats or ships, as its panel is set. A ship takes ten planks and ten steps, six seconds each. A half-built ship stays on the slip while the yard builds boats.
- A ship carries 40 goods and people. The nearest idle ship comes to a harbour that has a load for it.
- An **expedition** takes the cost of a harbour and its building crew aboard. The player sends the ship to the nearest free harbour point in one of six directions, again and again, founds the colony or sails home. The colony holds its land from the first day and needs no road.
- An **exploration** takes three scouts along points nobody has seen. The ship turns for home after 100 points and sees twelve points around it.
- Harbours without a road between them supply each other by sea: goods for sites, workshops and garrisons, soldiers for the garrisons, people whose tool is missing, and whatever a store collects. Harbours joined by a road trade by road.
- A ship whose harbour is gone sails to another one, or waits at sea for a new harbour. What lay on the quay burns with the harbour.

A map holds one island, so a colony is a harbour on another stretch of its coast. Villages and their guards never attack by sea, and no soldiers land from ships.

## The Long Crossing

A shipyard can be built anywhere its size fits; it works only with a coast within eight points of its flag. Before the charter it builds boats and [ships](#harbours-and-ships). After the light is lit, a yard set to boats builds the Skylark first. It receives actual deliveries for the hull, rigging and provisions, in that order. The hull takes 18 planks and 6 logs. Rigging needs 8 cloth and 4 logs. Supply 12 bread and 8 fish for the voyage. Pause, priority and the ordinary rules for a workshop apply throughout. Each worker walks through the one gate, around the yard and along a slipway to a separate position beside the hull. The length of that walk contributes to the time needed to staff the yard. Completing the project launches the Skylark once and brings two harnesses to the yard. The town keeps its charter and its original race result.

**Decision · 2026-12-16.** A remote yard makes the player choose how to extend the village. It competes with the quay for supplies. Extra workshops and better roads can shorten the wait. Only unspent goods can be returned by clearing a yard. The player can rebuild an unfinished project and start its stages over.

## Woodland

Gatherers work in the Settlers II radii: woodcutter 6, stonemason 8, forester 6, fisher 7, farmer 2 and hunter 19 points, on a walk of at most 20 edges (50 for the hunter). They walk through trees and flags; buildings, granite, grain fields, water, pure swamp and the edge of lava and snow stop them. Each rests inside before every trip. Fish and granite do not grow back. A fishing hut or quarry with nothing left in range reports it once, as in Settlers II (RttR `nobUsual::onOutOfResources`), and its status says so instead of naming a rest. A building may be placed on any trail except one a worker is out on.

A lodge sends one woodcutter to a random unclaimed grown tree among the nearest two rings with one, within six points. Watch the outward trip, cut, fall, trimming and loaded return to the flag. The supplier gains one log when the woodcutter is back at the flag. An abandoned cut yields nothing. After felling, the worker takes the timber away. The clearing immediately becomes usable again for a road or building. A full, disconnected or paused lodge does no work.

**Decision · 2026-12-21.** There are no marked planting plots or planting policies. The forester plants a random free meadow point within six points: on vital ground, not on a road, with no building beside it. Stumps get no preference and are ordinary meadow at once. **2026-12-25.** Trees and grain grow only where all six triangles around a point are meadow (`isVital`). Until then the foot of the mountains, sand and swamp counted as well, about a quarter more ground than Settlers II gives. A growing town needs a second forester sooner; the hut says when it finds no free meadow.

Stay within the border. Leave roads, doorways, other buildings and busy trails clear. A job reserves one point; if it is taken meanwhile, nothing is planted. Walk, prepare the ground, set the tree, water it and return. A tree takes three times 850 game frames (about 42 seconds) from planting to maturity. A paused crew retains its job. Destruction releases unfinished orders. Planted trees keep growing. Count each tree or clearing once across all connected working huts. For visits prefer an active forester already tending the grove, then the hut reaching the most of its plots, then the shortest walk. See the [forestry checks](forester_test.gd) and [land reuse checks](clearings_test.gd).

Pausing a woodcutter, forester or hunter sends the worker home along the same trail, through the workplace and onto the street. Resuming the job takes a real walk back to the place work stopped. If the building is cleared, leave the trail open until the worker reaches the street. [Exercise all phases and directions](../view/outing_test.gd).

## Workshops and market

The [catalog](catalog.gd) owns recipes, barter terms, quantities and durations. Trace ingredients from any good's supply view. Ordinary supplies can still support the whole charter.

| Branch | Uses |
| --- | --- |
| Well and wheat farm | The farmer sows grain fields within two points, harvests ripe ones first (one sheaf each) and leaves unharvested grain to wither. Supply the brewery and cattle farm. Hides and more water yield leather. |
| Cattle farm and butcher | One grain and one water raise a head of cattle. The butcher makes a cut of meat and a hide from it. The butcher needs a cleaver. |
| Stables | Grain and water raise a donkey, as in Settlers II. When a reinforced section needs one, take a free mule from the Hall. A mule assigned to a section leaves trade stock. |
| Hunter’s hut | Pick a random unclaimed animal within nineteen points, reachable in fifty. Stalk it, shoot from four points away, walk to the kill and gut it. Any animal gives one cut of meat, as in Settlers II, and one hide. Deliver them at the hut, where a carrier collects them for households, the tannery or the Hall. The animal is gone. |
| Apiary | Work near trees. Honey and ale at the inn give workshops 20% faster production for 45 seconds. |
| Kiln and mines | The kiln burns logs into coal. Iron, coal, gold, granite and copper each have a mine, which needs its ore within two points of its mountain site. **Decision · 2026-12-22** (owner: as close to Settlers II as possible). One trade, the miner, works the four mines of Settlers II with a pick. Copper is ours and keeps its own miner. The kiln and the gold wash stay beside the mines as a second way to coal and gold. **Decision · 2026-12-22.** As in Settlers II, every mine takes fish, meat or bread, keeps up to two of each and eats one of whatever it holds most of. The foundry combines ore and coal into iron, which the toolsmith pairs with planks. |
| Gold wash | Work near rock with fish and water. The mint strikes one coin from one gold and one coal. Coins promote guards. |
| Pottery | Cut blocks of clay in a pit on any meadow. The potter fires them with charcoal. |
| Dairy | Supply grain and water to cows. The creamery cures milk with salt, gathered in coastal salt pans. |
| Orchard | A well waters the apple trees. The press stores cider in pots. The kitchen needs pots, cheese and apples for meals. |
| Market | Four recurring orders for country goods and metalwork. Merchants leave the listed return goods when an order is packed. These trades are independent of ships and the charter. |

**Decision · 2026-12-17.** When changing an order that is underway at an inn, trading house or exchange, send the crew home from the interrupted work. Let the new order call for people when the materials are ready. Keep everyone in place if the order is unchanged. Check [both changes and repeat requests](../view/homeward_test.gd).

A ready inn repeats its selected menu. A feast uses one ale and one honey for a 20% work bonus lasting 45 seconds. A banquet uses two meals and one cider for 40% lasting one minute. Both require six seconds of preparation. Workers supply the next order during the final ten seconds. Changing menus restarts preparation and sends unused ingredients home. Once served, the bonus runs for its whole duration. It multiplies a community's speciality and never stacks with another meal.

The [garden settlement](../tests/harvest_test.gd) produces all eight harvest goods without imports or territorial growth. The [full town](../tests/workshop_town_test.gd) leaves every road on Auto. Its scripted player keeps the toolsmith first in line until four tools are made and the sword forge closed until the first tool is made. It produces all ordinary goods, operates the inn, fulfils the four market orders, fits harnesses and trains mules from starting stock. It also feeds a terrace, supplies a storehouse and ships all six commissions from a high-priority trading house.

## The watch

| Building | Guards | Reach from the first guard |
| --- | ---: | ---: |
| Barracks | 2 | 8 |
| Guardhouse | 3 | 9 |
| Watchtower | 6 | 10 |
| Fortress | 9 | 11 |

These are the Settlers II buildings (2026-12-21), under their Settlers II names since 2026-12-22. The code calls them picket, post, fort and citadel, and calls the drill hall, where recruits train, barracks. Reach counts steps along the lattice, so a claim is a hexagon; the Hall claims 9 and each further landing 8. Military buildings stand at least five points apart.

- A barracks can send an envoy or a caravan. Battles and friendly games leave at least one guard at home. Companies assemble at their own gates once every post has its provisions. A garrison keeps its claim until it is captured or pulled down.
- **Decision · 2026-12-22** (owner: as close to Settlers II as possible). Every garrison fills itself to the number the [military orders](command.gd) set for its place: full where its claim could touch that of an enemy, two of nine within marching distance, one inland (RttR `nobMilitary.cpp:425-707`, defaults `GamePlayer.cpp:99-110`). Enemies are the villages not yet united and the posts they hold. The player moves the five scales for the whole town, or sets a number for one building, which then stays until handed back. The last guard never leaves. Soldiers go to unoccupied buildings first, then to the border, then inland. Of a garrison only a share of all but one attacks, three fifths by default, and one fewer for every step beyond 21.
- **Decision · 2026-12-22** (owner). Any garrison can be pulled down, and its guards walk home. Whoever is still on the way turns round where they are, even on the last step before the door. Whatever stands on land that is lost with a garrison, or that becomes the border, burns; flags and roads there go too. Since 2026-12-26 finished houses on land that [falls to an opponent](#land-battle) go over to them instead. The question before pulling it down says how many other buildings burn. A Hall and a manned garrison hold ground of their own.
- **Decision · 2026-12-22.** Start with 46 guards at the founding Hall, as a Settlers II headquarters does (RttR normal start). The number of guards is not capped: as in RttR, gear and an idle helper are all a recruit needs, and spare guards wait at the Hall. Pause the barracks to keep its goods. A permanent instructor teaches one resident in 22 game seconds. A class takes one each of bread, ale, shield, mail, helmet and boots, plus a sword by default or a longbow on request. The instructor stays between classes without using a guard slot. Changing the weapon after the trainee leaves the Hall affects only the next class. The recruit joins the town watch and walks to the Hall before deployment. Barracks have no garrison or territorial reach. Guards walk on real roads. A lower staffing order sends people back to the Hall.
- Swap a specific guard with a reserve at the Hall. The guard stays on duty until their replacement walks in. Keep territory and the original bed count throughout. The outgoing guard walks home and can serve elsewhere. Finish a change of watch before another staffing order or departure at the same garrison.
- Reach is a radius in steps. Recalculate it for existing garrisons when an island loads. The first arrival claims all of it; later guards only defend it. Reducing the staff or destroying a building must preserve territory used by roads and other buildings.
- Each guard has a name, a rank and a count of victories. **Decision · 2026-12-22** (owner: as close to Settlers II as possible first). Coins work as in Settlers II. Every garrison takes them from the start, until the player stops them for that building; a barracks has room for one, a guardhouse for two, a watchtower for four, a fortress for six. Five to twenty seconds after a coin is there it [promotes](garrison_test.gd) one guard of each rank below the highest who is in the building. The building with most guards who can still rise gets the next coin, less for every coin it has or expects and for a longer way. Stopping sends back coins on their way; those in store are still used. While a party packs, its post spends no coins. Only coins earn a rank: a [victory](expedition_test.gd) or a medal is remembered, but promotes nobody. Use [Private, Private First Class, Sergeant, Officer and General](https://github.com/Return-To-The-Roots/s25client/blob/ae98f3f488e688a8d0826e9306087fd374a3c23e/libs/s25main/gameData/JobConsts.cpp#L40-L44) in Aurelia. **Decision · 2026-12-22.** The other peoples keep the same five steps under names of their own: Levy, Shield Bearer, Medjay, Standard Bearer and Pelmos in the Saffron League, Karl, Drengr, Huskarl, Hersir and Jarl among the Fjord Clans, Foot Soldier, Leader of Five, Leader of a Hundred, Commandant and Grand General in the Jade Rivers, Kern, Spear Bearer, Champion, Chieftain and Warlord among the Torc Kindred. A volunteer from another shore serves in the ranks of the town. Keep the coin when no one can advance.

**Decision · 2026-12-16.** Give the settlement enough people for an early expedition and a second frontier. Larger forces draw on the domestic economy. A shortage delays recruitment without evicting current guards.

## Civic landmarks

**Decision · 2026-12-18.** Each community can build one of each of its two designs on Special ground. Reserve the right to build the moment a foundation is ordered. Release it once the site has cleared. A completed landmark raises the work rate of its four trades by a quarter while connected to a Hall and open. A stop in deliveries still stops production. No extra residents, goods or deliveries appear.

| Community | Landmark | Workshops |
| --- | --- | --- |
| Aurelia | Grand Cistern | Well, brewery, mill, pottery |
| Aurelia | Bronze Forum | Shield maker, swordsmith, armourer, foundry |
| Saffron League | Court of the Sun | Gold washer, mint, smithy, tannery |
| Saffron League | Indigo Palace | Weaver, dyer, tailor, pennant maker |
| Fjord Clans | Hall of Tides | Fishery, butcher, salt pan, smokehouse |
| Fjord Clans | Keel House | Sawmill, bowyer, cabinet shop, tool joinery |
| Jade Rivers | Sky Archive | Paper mill, printer, bindery, chartroom |
| Jade Rivers | Jade Granaries | Farm, mill, bakery, kitchen |
| Torc Kindred | Stone circle | Stonecutter, cattle farm, sheepfold, dairy |
| Torc Kindred | Sacred grove | Brewery, apiary, hunter, forester |

## The island council

The charter and the race have separate endings from exploration. Every new island has three buried caches and settlements of three of the other four peoples, the next three in the order of the communities. The council gives compass directions. Scout a landmark or extend a staffed border to reveal its name, rewards and exact position. A revealed landmark stays known when the border retreats. An envoy, caravan or games team needs a garrison covering the landmark. Battle has its own wider muster.

| Journey | Cost | Result |
| --- | --- | --- |
| Search | The founding Hall sends an ordinary carrier directly to the cache. | The same carrier walks back with the chest. Only delivery activates the relic, supplies and cleared plot. |
| Persuade | Deliver the community's requested gifts to the departure post | The community joins and shares its specialties. A new guard accompanies the envoy home, keeping their own name and colours while serving the island. |
| Battle | One pack of provisions per participant. Select any number from the pooled roster. Each post packs its own provisions. Taking the final guard exposes that post. | Beat every soldier of the village to unite the towns. Whoever falls is dead, on both sides, and the village keeps its losses. A defeat spends the packs. Try again or send gifts. |

Only one journey runs at a time. Cancel during packing to return goods. Parties already in the field finish their journey. Both routes to unification bring a relic and supplies home. Each landmark pays once. Unite all three neighbours for the council's seal.

**Decision · 2026-12-16.** Let players explore without fighting. The costs favour different supply chains. Persuasion adds a person, victory gives practical experience. The peaceful charter remains playable on every seed.

The [unification playthrough](../tests/unification_test.gd) runs the full economy on the original seed, on the large island, with each community in a file of its own. It builds the charter industries and light, runs barracks from domestic production, brings home three treasures, wins two battles and makes one agreement. No test inventory or site completion shortcuts are needed.

## Return visits

After either an agreement or a victory, the neighbouring settlement remains on the map. All visits still need a connected post that covers its courtyard. Send one party at a time. Recall is possible during packing. No repeat visit can award the initial relic, supplies, recruit or unification payment.

A caravan takes the two listed goods and borrows one mule. The post has first claim over automatic road assignments on a mule at the Hall. Its cargo counts as moving until the exchange, when the returning cargo replaces it. The mule comes back too. The post receives the listed goods and the borrowed mule on return. Ordinary carriers transfer the stock to the Hall. Each neighbour rotates among three [orders](exchange.gd) in response to completed exchanges.

Friendly games cost a provision per traveller plus a meal and a cider for the team. Pick the guards and leave a sentry. The first team to three rounds wins. Hosts start at the original village strength and field a team two points stronger after each of the first three visiting wins. Winners each earn a medal. A loss consumes the supplies. Keep medals and battle wins separate. See [the games checks](games_test.gd).

**Decision · 2026-12-21.** Stags, hinds and hares roam the island freely as in Settlers II, pausing after every 5-19 edges. They walk only where all six triangles are meadow, so never over swamp, sand, mountain or lava (2026-12-22), and avoid buildings, granite, water and other animals; one whose way leads onto a road dies and lies as a carcass for 300 game frames. One tree in twenty sends out a new animal every 6,000-8,000 game frames. Settlers can still build in their range. All towns of an island hunt the same animals.

**Decision · 2026-12-22.** A village that has joined, by agreement or by battle, works for the town. It flies the town's flag, holds the land eight steps around it and puts up a road flag at its yard. Once a road links that flag to a Hall, a villager carries out one of its [goods](allies.gd) every 45 seconds: coins and leather from Banta, fish and planks from Skeld, cloth and grain from Linhai, stone and ale from Dunbarra, iron from Vela. Ordinary carriers take it on. The villager waits while the flag is full or no store or workshop takes the good. A village won in battle also sends a recruit every five minutes, three in all. Its houses take room like any building: nothing may be built directly beside them. A joined village whose Hall is lost stops working. The [allies test](allies_test.gd) covers all five peoples.

## Local industries

**Decision · 2026-12-17.** Give each branch another reason to use the others. All new trades are optional for a village completing the original charter. Use existing roads, inventories and construction clocks. Avoid locking the first ship or the market behind an advanced industry.

- **Decision · 2026-12-22.** Provisions are made of meat, bread and ale. The smokehouse packs three from one of each, the quartermaster ten from three of each. The salting house, the cooperage, salted meat, barrels and the hoop driver are gone (owner). Their numbers in the building and goods sheets stay empty. [Check both recipes](../tests/provisions_test.gd).
- Sand from the beach and charcoal make glass. Water the olive grove and press its crop into oil, bottled in clay pots.
- An ironmonger makes fittings. Joiners use them for furniture. A saddler combines leather with cloth to make harnesses.
- A storehouse is a second Hall for goods and people, without land of its own. The trading house lets a player choose special orders for new products independently of the market.

Each free harness reaching the Hall fits one donkey. It adds no speed: everybody walks at the one Settlers II pace (2026-12-21).

**Decision · 2026-12-22** (replaces eight units of one good). A [storehouse](warehouses.gd) works as in Settlers II. It opens as soon as it stands, without a keeper, and has the same rules as a Hall:

- It takes in and gives out every good, helpers, trained people, donkeys and soldiers. It raises helpers of its own. Tools stay one common stock.
- A good without a buyer and a person without work go to the nearest warehouse by road. Sites, workshops, roads and garrisons are served from the nearest one that has what they need.
- Collect, Send out and Refuse can be set for each good and each trade, in every storehouse and Hall. Collect stands alone, Send out and Refuse can be combined. A spare good goes to a warehouse that collects it, otherwise to one that neither refuses nor sends it out, otherwise to any that does not refuse it. While all refuse it, its maker keeps it. One piece or person leaves every 4 ticks and one is called every 13 ticks.
- A storehouse without a road to a Hall keeps its part of town going. Torn down, its goods are carried to the next warehouse and its people move there. If no road leads out, the goods are lost and the people look for a way across the land.
- Land, landmarks, treasures and voyages belong to a Hall alone.

The trading house offers [six commissions](catalog.gd) in any order. Request one shipment or a standing order. Keep food, containers and finished work in the order until packing ends after 14 seconds. Credit return goods once. The Harbour bell adds one extra unit to each shipment from a trading house, market or quay. Changing merchants restarts packing and sends unneeded stock back. Switching between one shipment and repeat preserves progress.

## Selling surplus

**Decision · 2026-12-17.** A village [exchange](surplus.gd) is a standing order for one good. Keep 4, 8, 16, 24 or 30 units at the Hall. The shopkeeper and packer wait for two free units above that level. Book them together after homes, construction, workshops, stores, outfitting and returns. Each parcel travels from the Hall. The reserve protects stock from this stall at the moment of booking. Other customers can still use it.

Both loads must arrive before the shop serves a customer. After nine seconds of work the customer takes both units and leaves one different good at the exchange. Ordinary carriers collect it. No trade bonus applies. This sale counts separately from the market, quay, trading house, charter and neighbouring villages. Changing goods or the reserve restarts work and sends unused goods home. Pausing protects the current sale. Closing returns the supplies through ordinary salvage.

The [surplus checks](surplus_test.gd) exercise all offers, competing sites, returning goods, an interrupted sale and bad records. In a [longer village test](../tests/overstock_test.gd), the hunter keeps feeding families while hides accumulate at the Hall, before and after the exchange opens.

## Campaign

The Lantern Route gives five settlements a linked story.

**Decision · 2026-12-22.** A chapter is won the way a mission of Settlers II is won. An [old stone gate](gate.gd) sleeps somewhere in the fog. Once a scout, a lookout or the border's own sight reaches it, a report names the place. Once the point it stands on lies inside your border, it wakes and the way to the next island is open. Nothing else ends a chapter, and losing the ground later does not close the gate. It takes its own point and the six around it, blocks building, flags and walking there, and stands in a clearing three points wide. Each chapter's gate lies further from the opening border than the one before, and all five islands are large. The [gate check](gate_test.gd) covers all five.

The letter's requests are optional. Every chapter has a permanent record of completed work on that island. Credit work in any order, including production already used or sold. Buying a finished good does not count as making it. Retiring a building leaves past accomplishments intact.

| Chapter | Community | What the letter asks for |
| --- | --- | --- |
| First Light | Aurelia | Finish the seven charter goals at Alder Bay |
| Winter Stores | Fjord Clans | The one chapter with [seasons that matter](#seasons-that-matter). Begin among three clearings from the old jetty. Saw planks, plant saplings, bring back meat, tan hides and salt meat |
| A Shared Road | Saffron League | Recover a cache, welcome a neighbouring settlement and complete a caravan or win friendly games |
| Lantern Fair | Jade Rivers | Blow glass, press oil, ship a Lantern festival commission and host a banquet |
| The Open Strait | Player’s choice | Light the coast, welcome all three neighbours and launch the Skylark |

Start each chapter on its own chart with fixed opening conditions. Later districts may include workshops, staffed streets and supplies at the start. Give no production or journey credit for them. The story is separate from the local charter. A solved chapter stays playable. A victory in battle and an accepted offer both qualify as a welcome.

## Artifacts

**Decision · 2026-12-24** (owner). The player keeps ten [artifacts](artifacts.gd) for good: the keepsake of each chapter, which comes when its gate opens, and one buried find on each of the five islands. Up to three go along to an island, chosen in the treasury on the title screen, and stand there beside the founding Hall. Opponents have none.

| Chapter | Keepsake | Find |
| --- | --- | --- |
| First Light | Keeper’s lantern: the land within 30 points of the Hall is known from the start | Groma: plots are levelled twice as fast |
| Winter Stores | Juniper sprig: the Hall keeps everybody within nine points warm in winter and cool in the heat | Sunstone: scouts see six points far instead of three |
| A Shared Road | Envoy’s seal: villages join for half the gifts, rounded up | Gold scales: every fourth bar of gold gives two coins |
| Lantern Fair | Festival glass: feasts and banquets last twice as long | South-pointing spoon: ore inside the border is known without a geologist |
| The Open Strait | Skylark pennant: the first harbour opens with a finished ship | Carnyx: help for an attacked garrison comes from 21 points away instead of 14 |

They help and decide nothing: none makes soldiers stronger or a trade produce more than it takes in, apart from the coins. The [effects check](artifacts_test.gd) sets every one beside the same island without it.

**Decision · 2026-12-24.** An old [cairn](cairn.gd) marks each find, about as far from the Hall as the gate but on another side. The chapter’s letter says where to look. A report tells when it is seen. Somebody from the Hall digs it up as soon as the point lies inside your border, and it counts once they are home. It takes its own point, which is a meadow again afterwards. An island whose find is in the treasury already has no cairn. The gate alone ends a chapter; the find is optional. The [check](cairn_test.gd) covers all five islands.

**Decision · 2026-12-24.** Donkeys walk a quarter faster on an island whose treasure is the caravan ledger. Its old effect had been lost with the donkey trains.

## Research

**Decision · 2026-12-24** (owner). Each people has a [tree](research.gd) of discoveries in columns of five. Five subjects are shared by all, one for each chapter, and a sixth column belongs to one people alone. That makes thirty for each people and fifty in all. **Decision · 2026-12-26** (owner). An academy taken from another people teaches their own column too, all five at once and without waiting for the campaign. It is studied in that academy alone, everything else in any academy. What is discovered stays when the academy is lost; what is not, can no longer be studied. Two discoveries that change the same price or the same recipe hold side by side.

| | Roads and building (everybody) | Aurelia’s own |
| --- | --- | --- |
| 1 | Salvage: pulling down a building gives back half its planks and stone | Concrete: large and special buildings need a third less stone |
| 2 | Roadbed: roads get wider and paved at 60% use instead of 80% | Tread crane: buildings go up a quarter faster |
| 3 | Pack saddles: a donkey carries two loads instead of one | Camp walls: every garrison has room for one more soldier |
| 4 | Switchbacks: slopes slow carriers only half as much | Tortoise: the first blow that would hit a soldier in a duel glances off his shield |
| 5 | Hypocaust: a bathhouse reaches 12 points far instead of nine | Ordered roads: a road can be paved for stone, without waiting for traffic |

| | Woods and sea (everybody) | The Fjord Clans’ own |
| --- | --- | --- |
| 1 | Tree nursery: foresters plant up to eight points away instead of six | Turf walls: guardhouses and watchtowers need no stone |
| 2 | Game reserve: twice as many young animals grow up inside the border | Settlers’ ships: a new colony starts with twice the goods |
| 3 | Closed season: fishing grounds near a fishery slowly fill up again | Shield wall: two soldiers instead of one come to help against each attacker |
| 4 | Canal boats: a waterway can be nine links long instead of five | Furs: the cold does not slow anybody who works outdoors |
| 5 | Clinker hull: ships sail a quarter faster | Stockfish: the smokehouse takes fish as well as meat |

| | Mountain and fire (everybody) | The Saffron League’s own |
| --- | --- | --- |
| 1 | Survey marks: a geologist’s signs stay for good instead of seven minutes | Mud brick: small and medium buildings need one plank less |
| 2 | Miners’ rations: one meal lasts for two loads | Sluices: the gold wash works without food |
| 3 | Deep galleries: a mine that is worked out goes on at a quarter of its pace | House of manuscripts: every further discovery takes a quarter less time |
| 4 | Tight kilns: four loads of coal from a log instead of three | Quilted armour: a recruit can wear cloth instead of mail |
| 5 | Bellows: two loads of ore with one load of coal | Caravanserai: trade with a village brings one more of each good |

| | Fields and water (everybody) | The Jade Rivers’ own |
| --- | --- | --- |
| 1 | Manure: every fourth harvest brings a second sheaf of grain | Paddies: farms also sow beside water and swamp |
| 2 | Field channels: farms work fields three points away instead of two | Ever-normal granary: the exchange gives one more good for every pair |
| 3 | Sourdough: every third sack of flour gives a second loaf | Paper: every further discovery needs no leather |
| 4 | Hay meadows: cattle farms and stables need half the grain | Trip hammers: two tools from one iron bar |
| 5 | Grafting: orchards and olive groves need no water | Crossbows: the first attacker at a gate arrives wounded |

| | The watch (everybody) | The Torc Kindred’s own |
| --- | --- | --- |
| 1 | Signal fires: garrisons see six points beyond the border instead of three | Coppicing: trees near a woodcutter’s hut grow back from the stump |
| 2 | Supply train: garrisons join an attack from seven points further away | Mead: honey can take the place of ale |
| 3 | Shared forge: swordsmith and armourer get two batches from one iron bar | War paths: soldiers march a quarter faster |
| 4 | Field surgeon: wounds heal twice as fast | Hill forts: garrisons beside a mountain claim one point more |
| 5 | Battle honours: whoever wins a duel rises one rank | Cattle raid: a garrison you take has two cattle in its yard |

- A town has one **academy** with one scholar and studies one thing at a time. The scholar needs no tool.
- The first discovery takes 6 minutes at normal speed and 3 loads, every further one 2 minutes and one load more, whichever it is. Half of the loads, rounded up, are leather for parchment; the others are named by the discovery. Ten take two and a half hours, all thirty would take 17.
- Each load lasts two minutes. Without the next one the scholar waits. Turning to something else loses nothing. A discovery stays when the academy goes.
- Every island begins without any, for every town.
- **What is open.** In the campaign the letter of a chapter opens the first option of its subject, every wish fulfilled one more, and the gate all of them, together with the own branch of the people played. That holds for every later island. In Free Play the player studies what is open. Opponents have their whole tree open.

**Decision · 2026-12-24.** A road is paved to order by somebody with a spade from the nearest warehouse. They bring one stone for every two links that have none, lay it half a link at a time while the road stays in use, and go home. What is not needed goes back into the store. A road that is pulled up under their hands sends them home too.

**Decision · 2026-12-24.** Opponents think of an academy after about 10, 20 and 27 minutes on Hard, Medium and Easy and begin to study some minutes later. They choose the wider bathhouse first when a winter is coming and they have one, then the branch of their people, then the rest, and leave for last what needs a workshop they lack. Then they build that workshop and everybody who supplies it. They never study what they do not use: ordered roads, ferries, ships, the smokehouse, the gold wash, the exchange, orchards, mead and trade with villages. They pull down an empty mine and dig elsewhere, so they do not go deeper either.

**Decision · 2026-12-24.** How the second pair works in detail:

- The **reserve** lets time run twice as fast for the young animals of every tree inside the border. The [limit of the island](wildlife.gd) stays.
- In the **closed season** one fish comes back every half hour to every point within reach of a fishery that was fished. A hut can catch about 25 in that time. A usual place on the shore has 11 to 15 such points and goes on at half its pace, where it would otherwise be empty after an hour.
- **Furs** keep carriers, builders, woodcutters, foresters, stonecutters, farmers, fishers and hunters warm, on their own ground and on the roads. Workshops still need a bathhouse, and the heat stays as it is.
- **Settlers’ ships** wait for twice the cargo. What the harbour does not need for itself is the first store of the colony. A ship already loaded sails with what she has.
- With **stockfish** the smokehouse keeps three of each and uses what it has more of. A batch stays with what it began with, and a cod turns on the spit instead of the joint.

**Decision · 2026-12-24.** How the third pair works in detail:

- With **rations** and **bellows** every second batch does without the meal or the coal. The workshop goes on ordering both.
- In **deep galleries** a load takes four times as long. The miners strike as fast as ever, only more often, and eat one meal for it.
- A **sign that stays** shows what was there when the geologist dug. It goes where a building or a flag is put or a tree grows.
- **Mud brick** leaves out the mines, which need planks for their shafts.
- With **quilted armour** the barracks take mail as long as there is any, and cloth where only that can be had.

**Decision · 2026-12-24.** How the fourth pair works in detail:

- **Paddies** lie where a point touches swamp or up to two triangles of water and otherwise nothing but meadow. Still water stands in them behind a low bank. Most islands gain 10 to 27% more ground for grain, a large one in the wetlands 58%, one on the savanna only 4%. Without them farmers and foresters keep to points with meadow all around, as in Settlers II. Until now they also took swamp and desert.
- With **paper** all loads of a study are the good that the discovery names, as many as before.
- With **trip hammers** and **hay meadows** every second batch does without the iron or the grain.
- **Crossbows** hit whoever steps forward first, once in every fight for a garrison, a Hall or a harbour, also when a village strikes back. It costs one hit and never the last one.

**Decision · 2026-12-25.** How the last pair works in detail:

- With **battle honours** the rank comes at once and the strength that goes with it only as the winner heals, so nobody gets tougher from one duel to the next.
- The **shared forge** leaves out the shield maker, who works in wood and leather here.
- A stump rests for eight minutes in **coppicing** and then becomes a young tree, only within reach of a working hut and only where a forester could plant. Close the hut, and the clearing stays open.
- **Mead** goes for the drill hall, the smokehouse and the quartermaster. Each takes what it has more of.
- **War paths** count for attacks, for help to another garrison and for battles with villages, there and back.
- **Hill forts** stand no more than one point away from ground that touches a mountain.
- The two **cattle** are led to the nearest store once a road leads to the garrison. If the enemy takes it back first, they are gone.

The effects checks for the [first](research_test.gd), the [second](woods_test.gd), the [third](mountain_test.gd), the [fourth](sowing_test.gd) and the [fifth pair](muster_test.gd) set every discovery beside the same island without it.

## The island fair

**Decision · 2026-12-17.** Keep the fairs optional. Each one uses materials made in nearby trades. A town can prepare its own and its three neighbours' fairs with its starting inventory, local production and exchanges with neighbours. The original chapters and race have the same finish conditions.

- Water a reed bed and pulp its reeds with water at a paper mill. Grind coal with oil for ink. Print two sheets with a pot of ink to make three prints. Bind two prints in leather to make two books.
- Water madder and combine its roots with cloth and salt in the dye house. A tailor can make two outfits with dyed cloth and wool. A signal loft can make two pennants with dyed cloth and fittings.
- Supply ale for copper mining and coal for smelting. Fit two compasses with copper, iron and glass. Draw three sea charts with a compass, paper and ink.
- Send fruit, honey and flour to a pastry shop for three apple tarts. Like the other workshops it needs its own specialist and a connected entrance.

Build a pavilion to host one event at a time. Your own community is ready to attend. For another, discover its village, bring it into the union by treaty or victory, then complete a return trip for trade or friendly games. Keep a road to a staffed post within reach of the village. Let the player change plans until the guests set off or the local fair opens. Preserve their way home until the last guest returns.

| Gathering | Supplies used on opening | Permanent benefit on first completion |
| --- | --- | --- |
| Guild Fair | 3 books, 2 compasses, 3 tarts | 20% faster sawing, joinery and toolmaking |
| Dyers’ Parade | 3 outfits, 2 pennants, 3 tarts | 4 more consignments at once |
| Wayfinders’ Day | 2 charts, 3 ingots of copper, 1 pennant | 10% faster freight |
| Lantern Nights | 3 books, 1 chart, 2 tarts | 20% faster milling, baking and cooking |
| Feast of Fires | 2 outfits, 3 ingots of copper, 2 tarts | 20% faster smelting, tool joinery and ironmongery |

Each celebration lasts 20 game seconds and brings one bar of iron to the pavilion at the finish. The benefit is unique to the settlement and survives the replacement of the pavilion. Exercise invitations, cancellation, repeat visits and awards and [all twenty combinations](../tests/unification_test.gd) from ordinary village openings.

## Field trips and sight

A connected flag can send one scout, geologist or [paver](#research) at a time. Equip an idle resident with a bow or chisel at the Hall. Return the equipment there after the trip. Follow the streets to the flag. **Decision · 2026-12-22** (owner: as close to Settlers II as possible; replaces the chosen destination). A scout picks the way alone: from the flag to one random reachable point after another, each within 16 of the flag, for 80 to 99 steps, then home (`nofScout_Free.cpp`). Recall brings the scout back at once. A geologist goes to the flag itself and places up to 15 signs at random reachable points within 15 of it, digging 100 game frames at each (Settlers II). A sign shows iron or copper and the amount, or nothing, and fades after 8,500 game frames. Signs are information only. Recall walks him back to the flag; placed signs stay.

The Hall and manned garrisons see beyond their claim. **Decision · 2026-12-22.** The distances are those of Settlers II, counted in steps: three beyond the claim of a Hall, a garrison or an allied village, twenty around a lookout tower with its scout inside, three around a travelling scout. A geologist sees two. These sources can reveal encounters. Only manned border buildings extend the Hall’s claim. Both competitors keep their own knowledge. Mist takes twelve game seconds to return to previously seen ground after the last source leaves. A playtest reveal does not record discoveries.
## Arms and new landings

**Decision · 2026-12-18.** Six new workshops draw on existing supplies and professions. Keep the cabinet shop’s furniture trade. A tool joinery cuts a wooden implement from one plank in 13 working seconds. A toolsmith uses one iron and one plank in 16 seconds. **Decision · 2026-12-20.** Every batch makes one named implement. **Decision · 2026-12-22** (owner: as close to Settlers II as possible; replaces filling the largest shortage). Manual orders come first. Next come tools for trades that Settlers II lacks, once somebody waits for one. Otherwise the shop draws one of the twelve [Settlers II tools](tool_orders.gd) by lot, with the player’s priorities as chances: pickaxe 7, saw 5, hammer 4, tongs 3, axe, sickle and bread peel 2, the others 1 (`GamePlayer.cpp:85-96`, `nofMetalworker.cpp:119-209`). With every priority at nothing it draws any of them. The rival town orders what its people wait for, as RttR’s computer player does. This continues until paused or blocked by supplies or rack space. Use planks and fittings directly for furniture. Cancel an advance order up to the start of work. Finish a started tool even if someone else returns a loan. [Exercise all six workshops and orders](armoury_test.gd) and [both classes](recruits_test.gd).

### How soldiers fight

**Decision · 2026-12-24** (owner; replaces the rounds and the rule that nobody dies). Every fight follows the same [rules](clash.gd), those of Settlers II: against a village, at the gate of an enemy, in a raid and between the two Halls. One soldier meets one other. Every blow is even odds unless [the weather](#seasons-that-matter) or [the ground](#the-ground-of-a-fight) favours one side, and a rank only stands more hits: three for the lowest, then four, five, six, and seven for the highest (`MilitaryConsts.h:76`). Whoever has none left is dead. The winner keeps the wounds and meets the next one; one hit heals every 500 to 1,000 game frames inside a building. Bows give no advantage. Each pair takes open ground of its own near the gate, clear of the dead as long as there is room, and never where another pair is fighting: they need a link of clear ground around them for their blades and for whoever looks on, and stand closer only where that is not to be had.

A [duel](duel.gd) takes eight seconds: the two walk up, then strike seven to nine times, warded off with the shield, parried, dodged or a hit. **Decision · 2026-12-25** (replaces strict turns every 0.8 seconds). Either may strike twice running but never three times, quick exchanges change with spells of circling, and every duel has its own first and last moment, so that pairs side by side do not move in step. Each people prefers its own strokes: the short sword stabs, the long one cuts. All of that is only the picture of a duel decided by the odds. Two pairs fight at once before a village; at a gate it depends on the size of the building, and the others wait around them. That is our own; Settlers II lets one pair fight at a time.

The dead stay where they fell. A body lies there for 15,000 to 25,000 game frames, then its bones for 10,000 to 20,000 (`noSkeleton.cpp`). A dead soldier leaves the roster for good. The odds in the attack window come from the same rules, wounds included. A victory is remembered but promotes nobody. [Check the odds, the wounds and the dead](war_test.gd), [a village, both sides, the sentry and the return](expedition_test.gd).

A playtest landing requires a visible Large or Special site beyond the border with a free flag. The new Hall opens exactly as the first one did at the start of the game: the same goods, tools, 52 helpers, specialists, 46 guards and donkeys (owner, 2026-12-22). **Decision · 2026-12-20.** Allow repeated landings without a count limit. All districts share an equipment inventory. A helper takes a new tool from the Hall he lives in. Each Hall supplies its own streets until a road joins them. Protect every Hall from removal. [Check nine openings, repeated landings, a bridge and a working sawmill](landing_test.gd).

### The ground of a fight

**Decision · 2026-12-24** (owner; our own, in Settlers II all soldiers are alike). Each people fights best on one kind of ground and worst on another. There a soldier lands a quarter more or a quarter fewer blows. This holds on every island, in the campaign and against villages, for attackers and defenders alike. Rain does not count, because it comes and goes too fast to plan with.

| People | Stronger | Weaker |
| --- | --- | --- |
| Aurelia | open ground | forest |
| Saffron League | open ground | forest |
| Fjord Clans | coast | mountains |
| Jade Rivers | wetland and coast | open ground |
| Torc Kindred | forest | open ground |

- [What lies within four points](footing.gd) of the building under attack decides, 61 points in all: twelve grown trees make a forest, ten points of water a coast, ten of mountain, lava or snow make mountains, six of swamp a wetland. Where several apply, the one furthest beyond its number counts. Everything else is open ground.
- Wetland is rare outside the Wetlands: on a Meadow the Jade Rivers would be strong on 2 and weak on 38 percent of the plots. Every shore suits them for that reason.
- Trees count as they stand. Felling a wood or planting one changes the ground. A sapling is no cover.
- Ground and weather add up. The stronger side never lands more than three blows to two, so between equal ranks the weaker one still wins about one duel in four.
- A duel keeps the odds it began with. The contest between two Halls on two islands has no ground.
- Rivals reckon with the ground when they judge an attack. They do not choose their building sites by it.
- An island can be opened so that [all fight alike](#advanced-settings), as in Settlers II.

[Check the kinds of ground, the table, the sum and its limit](mettle_test.gd).

## Reports and freight

**Decision · 2026-12-18.** Record the last 64 local events with their plots and game times. Include completed sites, survey findings, exhausted stone, contacts and changes to the watch. Report the share of the last 60 game seconds during which a ready workshop made progress. Show the most common reason for lost time, including blocked output and missing staff. Use only observed seconds for a new workshop.

**Decision · 2026-12-22** (owner: as close to Settlers II as possible). Take down the eight figures of the Settlers II statistics every thirty seconds at normal speed, along with everything made so far of its fourteen goods. Keep thirty entries for each of four spans, 15 minutes, 1 hour, 4 hours and 16 hours; each longer one takes every fourth entry of the one before (`GamePlayer.cpp:1571-1660`). A soldier counts one point for each rank. An enemy counts as beaten when one of ours kills them.

One good can receive an early dispatch and early pickup on alternate turns. Keep existing site priorities, reservations, physical crews, flag limits and the usual transport order. Never recall a parcel in flight to switch priority. Check the [actual pickup order](priority_test.gd).

**Decision · 2026-12-18.** A turn changes what the player sees. It cannot change the path to work, which entrance flag belongs to a building, how long any action takes or which shore a vessel uses.

**Decision · 2026-12-18.** Allow a road flag when steep or fully enclosed ground has no room even for a well. Recheck the footprint at placement. Any larger open plot can serve as a flag too.

**Decision · 2026-12-18.** New islands have no trees on mountain ground (since 2026-12-21: on any triangle other than meadow). Keep the ten guaranteed timber plots outside the mountains. Existing islands keep their original resources and accepted orders.

## Counterattacks and siege engines

**Decision · 2026-12-22** (owner; replaces the rule of 2026-12-20 that allowed the last guard to leave). A village that has come under attack sends one soldier, a private, against the nearest garrison within marching distance, and the next one five minutes after the last has gone home. A building nobody has manned yet is left alone. Reserve that route while the soldier is on it. At the gate the guards come out one after the other, the highest rank first. Every blow is even odds; a rank only stands more of them, three for a private up to seven for the highest (RttR `noFighting.cpp`, `MilitaryConsts.h:76`). Whoever is beaten is dead (owner, 2026-12-24), and the village has one soldier less for every raider it loses. The post falls when nobody inside is left. Until the fight is over that garrison takes no other orders. Capture removes control of the post, its reach and its supply requests, and what stands on the lost land burns. Supplies still in the building fall to the occupier. Guards returning to a lost post retreat down its road to the nearest connected Hall. The village relinquishes its posts and their supplies on defeat or agreement.

**Decision · 2026-12-22** (owner: as close to Settlers II as possible; replaces the engine on a watchtower or fortress). The catapult is a building of its own on a medium plot, for four boards and two stones, worked by a plain helper without a tool. Carriers keep four stones in it. While it has a stone and sees an enemy within 13 steps it waits 1,300 game frames, picks one of the visible targets by lot, turns the arm and throws. Seven throws in ten hit (`nofCatapultMan.cpp`). A hit kills one soldier inside. With the last one the building burns and its land is lost. A village is an enemy until it has joined or signed a treaty, and keeps its last defender: only a battle or a treaty decides it. A garrison in enemy hands is destroyed. In a Land battle it also aims at the military buildings of the other towns, never at a Hall, and spares a building your own soldiers are storming (2026-12-24). The catapult asks for no orders; pause it to spare a village. Villages throw back once they are attacked, from a limited pile of stones. The last guard of a garrison whose party is away holds out.

## A second order on the slipway

**Decision · 2026-12-20.** Order a rowing boat for one connected fishing hut from either end. Set aside the current stage of the Skylark and resume at exactly the same progress afterwards. The same three people use two logs and four planks over twelve work seconds. Since 2026-12-21 the fisher fishes from the shore, so the light hull no longer shortens his trip. One boat per hut. No orders or material use without the player.

## Boat roads

**Decision · 2026-12-20.** Build a freight crossing between two owned shore flags. The far end can gain a new legal flag. Require two or more links, continuous open water inside the claim, and room around each buoy. Buoys mark bends and cannot hold parcels. Each crossing has one Hall rower. Hand off loads at the flag on either shore. Keep household journeys and mules on land. Each trading district still needs foot access to a Hall. [Test the bay](waterways_test.gd) in both directions and remove a loaded crossing.

### Land battle

**Decision · 2026-12-24.** Every commander spends the same wares, employs the same people and needs the same roads, tools, plots, working buildings and posted soldiers. Easy provides more time to develop a town. Hard builds a watchtower early, maintains fuller garrisons and commits a larger share to battle. A commander may see the starting positions on the island chart but needs sight of a Hall or finished garrison before attacking. Rivals can fight one another.

Choose an enemy military building to send soldiers from reachable garrisons. Military settings still determine the available share. Several attacks can be under way at once. Each column walks to the gate, and whoever arrives while others fight there waits nearby. Everybody inside comes out and fights man against man. **Decision · 2026-12-24** (as in Settlers II). Garrisons within 14 steps send help, the nearest first: one soldier for each attacker, as far as the Military settings allow, and the last one always stays. A founding Hall sends nobody. The helpers walk to the gate, fight there and go home. The attack window counts those from garrisons in sight. A garrison with nobody left changes hands as it stands, with its coins and its flag, and the attackers who are left move in as far as there are beds. The others walk home.

**Decision · 2026-12-24** (owner: conquered land as in Settlers II). Land belongs to the nearest manned military building of all players, whoever built first; at equal distance it stays with the one who has it.

**Decision · 2026-12-26** (owner; our own, replaces the rule that everything on conquered land burns, as it does in Settlers II). Whoever wins the land also wins the [finished houses](charter.gd) on it, as long as house and flag stand inside the new border stones. This holds for every player.

- **What goes over.** The house as it stands, with the goods in it, and its flag. It keeps the look of its builders. Building sites burn, and so does whatever stands on the border itself. All roads of the loser there end.
- **Its people** run out. Whoever still has a road home goes home; the others flee across country, and they do not survive it.
- **Taking it into use.** It stands empty until you lay a road to its flag. Then the worker comes from your Hall with a tool of yours, as for a new house. A report names the most valuable houses. An opponent lays such roads as well.
- **What only others can build.** A foreign landmark speeds up its workshops in your town too. A drill hall goes on training soldiers of its builders, with their strengths and weaknesses in cold, heat and on each ground. An academy also teaches [the branch of its builders](#research). You cannot build any of these yourself.
- **A garrison** changes hands as before. If its flag also serves a Hall or a harbour, it burns instead, because those are not won along with a garrison.

[Check](conquest_test.gd).

**Decision · 2026-12-24** (owner). [A town falls](downfall.gd) when its player gives up, or when an enemy soldier enters its founding Hall, even if other military buildings still stand. Settlers II waits for the last garrison and the last warehouse instead.

**Decision · 2026-12-26** (owner; replaces the Hall and the town that burn down). A Hall that is taken stays, with everything in it: goods, tools, donkeys and coins in its store belong to the victor, who holds it like a further Hall of their own with room for nine soldiers. The finished houses inside the land it holds go over as well; the rest of the town burns, house after house from the Hall on. Its people run out of the doors one after the other, flee for a while, slow down, collapse and die. Their bodies turn to bones like those of soldiers. Artifacts beside a Hall that falls are lost for this island only. Whoever gives up still loses the whole town to the flames.

You can give up under Options. Once your own town has fallen you see the whole island and may watch the others. The last player may keep building.

A rival attacks nobody for the first 45, 30 or 18 minutes at normal speed on Easy, Medium and Hard. Settlers II has no such rule. Here the Halls lie so close together that a Hard rival would otherwise come after five minutes. Afterwards rivals keep the pace of Settlers II: they rest 2,500, 750 or 100 game frames between two attacks, and take an undefended Hall first. The harder a rival, the better the odds it asks for. A defended Hall it wears down in waves of at least a third of the defenders. Whoever has six posts and fifty stones to spare builds catapults (`BuildingPlanner.cpp:361`). [Garrisons taken and held, the fallen Hall and giving up](war_test.gd), [autonomous play and mid-battle recovery](invasion_test.gd).

**Decision · 2026-12-24.** A rival builds what its town lacks by now, as in RttR (`BuildingPlanner.cpp:121-371`): wood first while planks are short, then every link from the farm to the drill hall, then second workshops, with a new garrison in between. New garrisons go towards ore it has no mine on, otherwise towards the enemy. It also keeps house: a flag on every second point of its roads, a second road where the first is a long detour, a new mine for a worked-out one, and a rest for wells, farms and woodcutters while plenty lies in store. Left in peace it [trains its first soldiers after about a quarter of an hour](planner_test.gd). **Decision · 2026-12-26.** From about 45, 35 and 25 minutes on, on Easy, Medium and Hard, it also sets up one landmark of its people, once planks and stone are left over and its workshops make the rest. For the pots in its landmark the Jade Rivers build a clay pit and a potter first.
