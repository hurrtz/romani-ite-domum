# Romani ite domum — Project spec

An offline island settlement game for macOS. Grow a coastal hamlet by laying paths, solving shortages and watching a community turn raw materials into finished goods. Aim for detailed, high-resolution pixel art, legible at a glance and rewarding up close.

## Experience

- Direct the settlement by placing buildings, connecting roads and changing priorities. Hall carriers take the roads. Residents staff the workshops. Flags collect deliveries for the next stretch.
- Every consignment has an origin, a destination and a visible journey. A stalled workshop should tell you what it needs.
- Campaign opens in a working village. Free play opens with just the Harbour Hall. Extend its timber and food supply, trade with visiting ships, and restore the island light. Keep building after the light is lit.
- Make the island interesting to watch when the player puts the mouse down. Keep the screen as empty as in Settlers II and the landscape readable.
- Use original art, world layout, audio, interface and scenarios. No external game files, account or network are needed for play.

**Decision · 2026-12-23.** Keep a settlement playable over a long session without asking the player to restart periodically. Each Mac build must pass the [drawing resource check](game/launch_check.gd) in isolation. Keep existing island saves readable across this engine change.

## People and time

**Decision · 2026-12-20.** Keep one ordinary clock. At 1× a game second takes three real seconds, matching the owner's Option+2 playtest in 0.24.0. This puts a carrier on a level unimproved road at about 66 pixels per second at default zoom. Keep delivery, production and demand in step. Pause leaves planning available. Optional playtest multipliers affect both shores equally. All island motion, production, daylight and competition follow that same clock. Controls and music stay responsive at every speed.

**Decision · 2026-12-18.** A resident has one home and at most one assignment. A trade lasts for the active job. A small home contributes four people, a medium home ten and a large home twenty. Fill the household on completion. Send real people along the road from home to each job and home again when released. An available resident walks to the Hall to collect the required tool. Keep the same specialist while the work continues. On release, walk back to a Hall to return the equipment before walking home. Carriers and water drawers can work without a tool.

**Decision · 2026-12-20.** Each connected section gets a dedicated carrier from a Hall. Keep the founding doorway clear while its flag stands alone. Call the Hall porter when a load or attached road needs that doorway. Carriers walk to their posts, stay when quiet and return to the Hall if released. Hall carriers are unlimited and separate from households. This keeps even a new settlement supplied while its few residents work. Road surfaces progress from a narrow trail to dirt with one pack animal and then stone with up to three. Pack animals carry loads without a handler. Centre the idle carrier on the road halfway along the section. Each surface improvement multiplies walking speed by 1.5, for 1× on a path, 1.5× on a widened road and 2.25× on stone. The Hall carrier stays at the road. Each journey respects the eight places at every flag.

**Decision · 2026-12-18.** Face the direction of travel across the landscape, including after a camera turn. Woodcutters and stonecutters carry their harvest home in their arms. Keep every outdoor product at its transported scale from the worker’s hands through the flag to delivery. One stone is one dressed slab. Omit rectangular shadows under stock. Keep each community recognisable by its clothing and each job by its equipment. Turning the camera changes the view of a journey without changing its duration.

**Decision · 2026-12-20.** Carry Aurelia’s reviewed designs through the entire Roman cast. Keep each person's silhouette across the map, the workplace, rest, hauling and the inspector. Preserve the existing shared wardrobe for the Torc Kindred until it has its own.

**Decision · 2026-12-20.** Let the walkers settle at heel contact and rise as the legs cross. Coordinate the push from the rear toe, the straightening of the support leg and the opposite arm swing. Move the face, hairline and costume together in whole pixels, keeping their shapes and colours stable. A two-handed load rises with the arms. Use broad areas of colour at the existing sprite resolution so the stride reads on the road. Reach down to lift and set down at the flag. Readable hands, knees and footwork matter at close range. For the forge study, the smith stands at a raised anvil and swings a hammer overhead. Keep both feet planted. Let the striking face meet the hot iron and rebound.

**Decision · 2026-12-20.** Give the Roman cast plain faces and a continuous black outer line. Distinguish them by their hair, headwear, beard, clothes and gait. Keep the same sprite size and reduce the contrast of the surface shading by one eighth. Separate arms and legs from the clothes behind them with a thin black line. Keep each limb continuous at the joint and preserve the shapes of hands, tools and parcels.

## Roads and flags

**Decision · 2026-12-20 · Moss Isle.** Show compact people who fit the doors. Keep hands, cargo and tools in contact, with the point of the stonecutter’s pick striking the rock. Use a civilian tunic and tied hair or headcloth for Roman porters. Give Medium its own L-shaped house. Keep plot markers unobstructed when Space is on.

**Decision · 2026-12-20.** Check terrain, elevation, adjacent obstructions, second-ring clearance, roads and the entrance flag before offering a foundation. The Hall occupies Special ground. Large and Special buildings reserve real adjoining space. Keep roads out of that space. Roads start at an owned flag, follow at least two links inside the border and end at an existing or newly placed flag. Keep the one-link doorway separate. A junction or branch requires a legal flag. A water crossing needs a continuous stretch of open water between its shore flags. Keep the authored districts and saved streets playable.

**Decision · 2026-12-20.** Remove a road immediately, even in use. Destroying a building also cuts its approach to the next flag, preserving branches serving other buildings. Recover people, animals and goods without keeping a road visible or available to dispatch. Walk to a reachable Hall, taking a direct route to the surviving network and using it from there.

**Decision · 2026-12-17.** Plan a district before laying streets. By default each order sets its entrance flag and waits for a connection. Automatic roads are optional. Roads run between two flags. Build a road from the flag inspector or with R. Choose bends one click at a time and undo individual links before finishing on a flag, joining an existing street or planting a new end flag. Only an explicit player choice adds another stop along a road, however long or winding it is. A short link from a door to its flag connects a building. Show a preview before adding or clearing roads. Let the player destroy a flag, taking out each attached stretch as far as the next flag, keeping those other flags and any roads beyond them. Return released carriers and mules to a Hall. Preserve every good in transit.

**Decision · 2026-12-17.** Give every building, including the Hall, a single entrance facing one neighbouring plot. Let the player turn a planned building to choose its front and see the flag and connection before ordering work. A second flag beside a wall cannot become a shortcut. Destroying the entrance flag also destroys its buildings by default. Name them in the preview. Protect Harbour Halls. If the player chooses to keep the buildings, reserve their original entrance for reconnection.

**Decision · 2026-12-20.** Each point in the interior meets six triangles and has six neighbours. Follow those same six edges for roads, doorways, waterways, work, exploration, wildlife and battle. Measure range on this grid. Use it on every new island, including the other side of a race. Start a fresh set of island saves. Preserve the campaign journal and preferences. Use the actual streets and doorways for all trips in the settlement. Use steady lanes even when a crowd is passing. Face the direction of actual travel, even when returning to the pickup flag. Keep the same carrier at each end of a shared load through every turn. Let people and pack animals walk through every entrance without a queue on the threshold. A worker gathering resources in the field still needs a trail from the workplace to the resource.

Each flag holds eight goods. Set them down before the next crew collects them. Keep them there until physically lifted. If the flag is full, wait for a free place before bringing in another good. Count a mule’s two parcels separately. When the current crew can finish the job by walking through the entrance, carry straight in without taking a place at the flag. Keep the same size and appearance for a load on the road and on the ground.

**Decision · 2026-12-23.** A good never floats. It stays in the carrier's hands until they have bent all the way down, and then lies where it was put. Every flag stands in a small trodden or paved place wide enough for the goods and for whoever hands them over. Roads run up to the real doorstep of a building, on every side of the map. The [rack check](game/view/rack_test.gd) follows both.

## Streets around the Harbour Hall

**Decision · 2026-12-17.** Make the Harbour Hall the largest visible civic store, with the scale and detail of a town centre. Keep its one door and existing roads. A person visiting an interior should pass through the door, disappear briefly and come back out at the same opening. Give people waiting outdoors real rests punctuated by walks at a normal pace. Use one fixed place for a parcel from the moment a carrier puts it down until another carrier reaches it. These [playtest notes](docs/specs/harbour-square/tasks.md) take priority over avoiding all overlap between passers-by.

**Decision · 2026-12-17.** Move each garrison up one step in reach. Use the former Watch post, Fort and Citadel radii for the first sentry at a Picket, Watch post and Fort. Continue the spacing for a Citadel. Extra guards still claim half a plot of radius each. Fly the garrison’s colours while it claims land. Keep recruitment and border duties separate.

## Homes and workplaces

**Decision · 2026-12-18.** The Harbour Hall accepts unlimited quantities of every good, including equipment. Keep farmers, woodcutters and other producers working however much the Hall already holds or has on the way. Supply local orders first and carry the rest to a connected Hall. **Decision · 2026-12-22.** A workshop has no output rack. Its worker sets each finished good down at the building’s flag, as in Settlers II, and waits inside while the flag is full. The player can pause a workplace to conserve materials.

**Decision · 2026-12-23.** Work looks like work. One picture of a workshop lasts about a tenth of a second at 1×, whatever the length of the job. A stroke that repeats is a run of pictures shown as often as the job needs, and its sound follows every stroke ([rhythm](game/core/batches_test.gd)). Whoever works holds the tool, moves the material and carries the finished piece to its place. No machine runs without somebody or something driving it. Draw dust, chips, sparks and steam as small pieces that fly, fall and lie, never as lines. Everything in a yard throws its shadow from the spot it stands on. Shrubs and flowers leave the ground to people who work there, and nothing tall grows in front of them. A yard leaves the plot of its flag to the goods ([clear yards](game/view/sightline_test.gd)).

**Decision · 2026-12-23.** Where houses stand close together, everything in front of a house is drawn after it in every picture. The order of two neighbours never depends on what somebody between them is doing ([depth check](game/view/depth_test.gd)).

**Decision · 2026-12-17.** Give the [opening village](docs/specs/old-town/tasks.md) the variety and craftsmanship of the fair district. Make the size of the household visible in the building. Roofs, materials and details should tell the player what happens inside and who lives here. Keep the larger Hall dominant and leave room for traffic, doorways and work. Judge alternatives in the game at ordinary size, by day and at night. Keep the residents’ appearance unchanged during this work.

**Decision · 2026-12-17.** Carry the same visual language from that street to the [rest of town](docs/specs/old-town/tasks.md). Distinguish the trades and military buildings even at normal zoom. Use the architecture of each shore and working equipment to make them recognisable. Preserve access to every workplace and save. Keep one current app per save profile. Verify progress through tests and Git without accumulating preview copies.

## Shared terms

| Term | Meaning |
| --- | --- |
| Hall | Main store and center of the initial territory |
| Site | A building awaiting supplies or construction |
| Carrier | A resident assigned to move goods between a flag and a neighbouring stop |
| Consignment | One unit ordered from a supplier, carried by successive residents |
| Territory | Land available for building, extended by staffed garrisons |
| Charter | Seven milestones guiding development through the lighthouse |
| Barter | Exchange a stated quantity of uncommitted goods for supplies |
| Barracks, guardhouse, watchtower, fortress | The four garrisons of Settlers II, for 2, 3, 6 and 9 soldiers. The code calls them picket, post, fort and citadel |
| Drill hall | Trains recruits for the watch. The code calls it barracks |
| Gullhaven | The independent settlement competing in the optional harbour race |

## Decisions

- **Decision · 2026-12-23.** A two-finger swipe across the island keeps the same on-screen travel at every zoom level. Preserve the Mac trackpad speed from Preview 0.25.105.
- **Decision · 2026-12-18.** Allow four camera bearings around a fixed ground point. Buildings turn to show their chosen entrance from the new side. Geography, assignment, travel time and construction rules stay independent of the camera. Keep the chart north up.
- **Decision · 2026-12-16.** Use high-resolution pixel art with an isometric projection and modern camera controls. Small moving figures make logistics readable while the player watches the village.
- **Decision · 2026-12-16.** A coastal charter gives production chains a shared purpose and an ending without forcing the player to leave a successful town. The charter also works as a standalone single-player goal outside the campaign. Multiplayer is out of scope.

- **Decision · 2026-12-24.** The game keeps the rules of Settlers II as its ground and gains an identity of its own through features beside them. The first is [seasons that matter](game/core/SPEC.md#seasons-that-matter): cold, heat, bathhouses and peoples who bear the weather differently.

## Ways to play

**Decision · 2026-12-18.** Every new Free play island begins with the Harbour Hall and its entrance flag alone. The founding household, garrison, pack donkeys and wares inside are those of a Settlers II headquarters (2026-12-22), so the player can choose every site and street from the first order. This applies to both sides of a Harbour race. Keep the [starting supplies](game/core/SPEC.md) selectable. Campaign districts and resumed islands keep their own layouts.

**Decision · 2026-12-18.** In an undecided race the player may explicitly stake both founding Halls on a guard challenge. The losing island becomes a read-only record of the defeat. The winner must send a scout and ship before the stores and treasures in the ruins can change hands. Each settlement still owns its own workshops, residents, equipment and outlying depots. All modes remain local single-player games.

**Decision · 2026-12-23.** Land battle is a Free play opening on one island. Choose one to four independent opponents, each with a civilization or Random and its own Easy, Medium or Hard command. Everyone starts with one Hall, and a town whose Hall is entered by an enemy soldier has fallen: the Hall and the houses around it belong to the victor (since 2026-12-26, before that they burnt down). Work, expansion, combat and weather use the same ground and time. Keep the peaceful openings, separate Harbour race, campaign and existing saves.

## After the lighthouse

**Decision · 2026-12-16.** Add a voluntary shipbuilding project after the charter. Build beyond the original boundary and send a vessel on the Long Crossing. This gives the player a reason to run a longer supply network while keeping the first seven goals and the race finish within reach of a small village.

**Decision · 2026-12-23.** Show the six planned civilizations alongside the five playable ones wherever a founder is chosen. Keep them unavailable to players and computer opponents until their buildings, people and rules are ready.

## The five shores

**Decision · 2026-12-16.** Extend the economic game with exploration. Add four playable communities with their own architecture, people and specialties. Use original fictional settlements drawing on Roman, West African Sahelian, Norse and Chinese design traditions. They share the same production rules and can each reach every ending. The setting is fictional.

- Each connected working road section has a permanent carrier from a Hall. A visible stack at a flag represents actual cargo waiting to change hands. Busy roads develop stone surfaces and attract pack mules.
- Follow a tree from a living grove to a trimmed log and on to a sawmill. Workshop motion must track work and inputs, including brewing and tanning.
- Make expansion depend on garrison strength. A completed building alone cannot claim land. Larger strongholds house more people and claim a larger area.
- **Decision · 2026-12-20.** Battle draws on every nearby connected garrison with a walkable approach. Choose the size and individual soldiers, even the last defender. An empty post is exposed until reinforced. An attacked community can march a soldier through its gate or strike it with a catapult. A successful takeover costs the owner control, supplies, sight and the land that post secured. Defeat or persuade the occupier to regain the post. Staffed forts and citadels can build a stone-throwing engine. Friendly games still require one sentry. A discovered cache requires only an ordinary carrier walking from the founding Hall and back.
- Reveal treasures and neighbours through expansion. Choose between persuasion and a contest for a settlement. Either route can bring new supplies and permanent advantages. A victory advances each participant. A 45-second drill spends a single coin to promote one guard from each eligible rank present. Let the player send an experienced guard to a new frontier without abandoning the old one.
- Preserve the peaceful charter, the economic race, the crossing, local saves and camera controls. Let the player control effects and music independently.

**Decision · 2026-12-19.** Add the Torc Kindred as a fifth playable community, drawing on the Iron Age Celtic peoples who lived alongside Rome. Give them round houses with conical thatched roofs and their own specialties, neighbour village, relic, fair and civic works. Keep standing stones to their Hall's ring and their stone circle, not on every building. Where their own art is not ready yet, show Aurelia's in its place.

## Life after unification

**Decision · 2026-12-16.** Let each neighbour remain a destination after joining. Use allied trade and friendly games to give late settlements a reason to run their roads, workshops and guard posts. Connect a new food and pottery branch to existing trades. Keep all new orders voluntary, protect the original charter and award each island's relics and unification bonus only once.

## Island life

**Decision · 2026-12-16.** The next playtest should make the work of the settlement visible. Keep pixel art, give people more natural proportions, and build more convincing structures. Level ground before assembling a scaffold. Larger, more intricate structures need more work. Let several builders work together. Keep the surveyor on the plot to level it. Have the other builders come up the road while supplies arrive. Show them walk home after they finish or when the player cancels. Use crews to operate larger workshops. A single road carrier can take their products.

**Decision · 2026-12-18.** Direct work through buildings, roads and flags. People stay visible and the census and crew lists explain what they do. Keep map clicks and the camera independent of individual residents. Mark the nearest point on the visible ground and show the action available there. A click must use the indicated target. Keep the pointer clear over controls and hidden ground.

Show wild animals and hunters at work. Meat goes to the salting house and hides supply the tanner. As in Settlers II a butcher turns the cattle farm’s animals into meat; ours also saves the hide. Expand every building group with useful trades and link their products to real needs.

**Decision · 2026-12-23.** Wild animals are shy. They keep four points away from houses and two from roads and from the huts of people who work in the woods. An animal that a new building has surrounded finds its way out; none are born in town. This differs from Settlers II on purpose ([wildlife check](game/core/wildlife_test.gd)).

**Decision · 2026-12-23.** The sea is water, not a pattern. Waves of different length cross on the open sea, the bed shines through near the coast, breakers build up, break in places and run up the sand, which stays wet behind them. All of it is computed from the village clock, so a loaded game shows the same wave ([tides](game/view/tides_test.gd)). Nothing that grows or marks the border stands in the sea, and a fisher stands on the beach. Ships and piers have a reflection under them.

Start at an island menu with a campaign and configurable free play. Offer a choice of landscape, island size, resource richness and starting stock. Give the five chapters distinct shores. Let each community settle any landscape in free play. Protect existing saves, including when leaving the menu without starting a game. The campaign adds authored goals and progression to the same economic game.

## Highlands, working ground and access

**Decision · 2026-12-17.** Give the island [rolling hills and mountain ranges](docs/specs/highlands/tasks.md). People climb more slowly and descend more quickly. The same ground supports the roads, feet, buildings and planting. The resident with a shovel changes the grade of the site before the frame goes up. Keep those earthworks after the job ends.

- Give new Large free-play islands at least five times the previous playable area. Count connected plots on land. Keep established settlements on their original coastlines.
- Give dirt paths worn tracks and soft edges. Lay individual stones in paved streets. Keep the two easy to distinguish on a slope and at crossings.
- Free the plot when a woodcutter removes a tree. A forester chooses vacant ground, walks out and plants a sapling. Each granite outcrop gets visibly smaller as stone is removed and ultimately leaves a usable plot.
- Show where mountain ground can be tested. Send a resident with the right tool to prospect it. The player learns the deposit in the field and can then build the matching mine. Keep that knowledge on the map.
- Size the guardhouse and the other buildings around the people who use them. Check doors, thresholds, work clearances and military sight lines together. Keep the existing appearance of the townsfolk.

## Building sites, scouting and the armoury

**Decision · 2026-12-20.** On Free Play islands survey the surrounding land as well as each foundation. Large sites need room beyond the footprint. Let new roads, trees, boulders and construction change the neighbouring choices. Retain the prepared terrain allowances on authored campaign charts so the prescribed buildings and scheduled races still fit.

**Decision · 2026-12-21.** The Settlers II rules hold on every island, the campaign and the prepared village included. Flags need a point between them; a building never stands beside another; trees, granite, slopes, water and mountain seams limit a plot as in Settlers II; a flag can stand on the shore wherever one of its triangles is dry. Border stones take no flag, road or building, and military buildings stand five edges apart. The Hall and the garrisons claim the Settlers II radii (9; 8 to 11), and the meadows are open so the start has room for workshops. The ground has equal edges, with rows straight across the screen, so flags along a street are as close as in Settlers II. The prepared village was re-laid to follow these rules. Start fresh saves.

**Decision · 2026-12-20.** Select open ground to act on a single plot. Lead with the flag and offer the sizes that fit. Open the full building catalogue only on request. During road planning offer to plant the final flag at every reachable new endpoint. Committing ends the draft.

**Decision · 2026-12-18.** Allow a road flag on ground too steep or confined for the smallest house. Space shows a single roof or flag per available plot. A player can also choose a flag on a larger site. Reserve untested seam marks for surveying and mine placement.

**Decision · 2026-12-17.** Carry the [new ground](docs/specs/highlands/tasks.md) through to [settlement planning and the frontier](docs/specs/frontier/tasks.md). Show the largest size that fits each site, small, medium, large or special. Smaller buildings fit a larger spot. Recalculate available space after levelling, forest clearance, quarrying and changes to roads or neighbouring development. Make it clear where an entrance can open and which mountain plots can be surveyed.

- Build two local civic landmarks per community on special ground. Each needs its own materials, crew and road, and improves four related industries while open. Use original architecture and labels for each shore.
- Reveal the country from the settlement, scouts and occupied scouting towers. Let people send a scout from a flag. Cover abandoned ground gradually as scouts move on or a tower is removed. Keep remembered terrain distinct from current knowledge.
- **Decision · 2026-12-20.** Buildings and furniture require no separate nails or pegs. Both tool shops address missing tools, then raise the lowest available stocks continuously while supplied and unpaused. Preserve explicit orders. **Decision · 2026-12-22.** The owner dropped the recorded voices. The same lines remain as captions with the name or role of whoever says them.
- Have the shield maker, swordsmith, armourer, shoemaker and bowyer supply the drill hall. Keep furniture making and give wooden tools their own joinery. A soldier needs a shield, mail, headgear, boots and the selected weapon. Recruit swordsmen by default or choose bowmen at the drill hall.
- Keep one permanent instructor per operating drill hall. Only a trained recruit becomes a soldier. Pair one bowman with one swordsman from the same garrison for simultaneous attacks. Allow the same support for the other side.
- Run at normal speed with pause. Typing `winter` enables optional playtest controls. F7 lifts the fog. Option with 1 through 6 selects that speed multiplier. Each suitable visible Large or Special site beyond the border offers another Harbour Hall with its own starting inventory. Keep the option available after every landing.

## Equipment supply

**Decision · 2026-12-18.** Issue a specific tool from the Hall for each skilled post. A vacancy can order a missing tool automatically. Give the player a way to commission a spare. Make it in a workshop and carry it to the Hall before any resident can collect it. Preserve tools on loan and their return journey. [Follow an axe and a fishing rod](game/core/bench_orders_test.gd).

## Following an order

**Decision · 2026-12-17.** Let people follow a shortage from a building through the workshops that supply it. Show the next practical step on this island. Keep the player in charge of where to build, change an order or import a good. When a delivery has already been arranged, let the player follow that particular load.

## From a village to a trading town

**Decision · 2026-12-18.** Trade goods directly. Remove the shell balance and its rewards, icons and prices. Ships, contracts and the trading house list the cargo and the actual goods that come back. A missing supply can be obtained at the Hall in exchange for free stock. Let the exchange handle surplus in pairs above a chosen reserve. Existing reservations take precedence. **Decision · 2026-12-20.** Widen and pave whole sections only through sustained use. No stone is charged and no manual paving command is offered. Minted coins still serve military training.

For a longer game, connect more local businesses to the five communities. Make printed books, dyed cloth and navigation instruments from local resources. Give these trades a purpose at a fair the neighbours can attend. Leave the existing charter, race, voyage and five campaign goals intact. Keep this optional economy playable without purchases.

## Domain ownership

- [Island rules](game/core/SPEC.md) define placement, the workforce, cargo, trade and the race.
- [Controls](game/interface/SPEC.md) define player actions, navigation and inspection.
- [World presentation](game/view/SPEC.md), [artwork](artwork/SPEC.md) and [sound](game/audio/SPEC.md) define how activity is shown and heard.
- [Persistence](game/storage/SPEC.md) defines the promises made when leaving and resuming a settlement.

**Open question · Owner playtest.** Does the starter charter give enough guidance and time to enjoy watching the village? Automated runs verify completion. The latest playtest established priorities for construction and crew scale. Further play will inform pacing.

## The Lantern Route

**Decision · 2026-12-17.** Make the campaign a voyage through five islands. Four settlements teach different trades and the last leaves the choice of community to the player. Each island has a local problem to solve and contributes to the same sea route. Keep the people, supplies, claims, journeys and workshops governed by the ordinary simulation. Leave an island running after the player meets its goal. Let the player replay an unlocked chapter or start free play at any time.

Start the first chapter in a guided village. Begin the second with a Hall and a founding home. Open later chapters in established districts to avoid repeating the same early building work. Make it possible to finish peacefully. Save chapter results independently of the current island and keep earlier progress when replaying.

**Decision · 2026-12-24** (owner). The campaign leaves something behind that lasts. Every chapter gives an artifact when its gate opens and hides another one on its island. All ten belong to the player for good and work on every island after that, in the campaign and in Free Play. Three go along at a time, so that the choice counts. See [artifacts](game/core/SPEC.md#artifacts).

**Decision · 2026-12-24** (owner). A town can find something out. An academy with one scholar turns parchment, goods and time into discoveries that hold for the rest of the island. Every island starts from nothing. The campaign opens what can be studied, step by step and for good; Free Play offers the player what is open, and opponents the whole tree of their people, which they have to study like everybody else. The tree is larger than one game: nobody is meant to finish it on one island. See [research](game/core/SPEC.md#research).

**Decision · 2026-12-18.** Occupation is visible at street scale. A staffed site must show the job, the preparations between batches, or the real worker out on assignment. Extend the [activity check](game/view/occupied_test.gd) when adding a role or building. Show a household's quiet hours only when someone is home.

## Fire and clearance

**Decision · 2026-12-23.** Destroy removes a finished building from service and from the scene at once. In dry weather flames last about two minutes at normal speed. Rain puts them out much sooner, with a downpour working faster than a light shower. Snow leaves the fire alone. Give the burnt rubble its full minute to cool in any weather before the plot opens. Cancelling a building site leaves no wreckage. See [fire and evacuation](game/core/DESIGN.md#fire-and-evacuation).

## Fishing boats

**Decision · 2026-12-20.** Every fishing hut has a basic rowing boat. Keep the early food supply independent of the late charter. Once a shipyard opens, let it build a faster boat for each hut as a second line of work.

**Decision · 2026-12-21.** Settlers II fishers fish from the bank within seven points of the hut; the hut has no skiff. A rowing boat from the shipyard is still delivered and taken into use after the next trip, but it no longer shortens the trip. The owner chose the Settlers II way.

## Regional woodland

**Decision · 2026-12-20.** Pick tree families for the whole island, then stands and matching ground cover for each locality. Keep a tree consistent as it grows, falls and is replanted. Map resources, reach and save compatibility do not depend on the picture.

## A quiet title page

**Decision · 2026-12-20.** Open Romani ite domum on one original, fixed harbour illustration. Keep people and machinery in motion on the island itself. The illustration stays still under the title, pointer focus, and front menus. Preserve keyboard commands and safe autosave handling.
