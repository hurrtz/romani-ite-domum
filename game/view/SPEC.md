# Landscape — Spec

Render the world from the settlement state. Sea, groves, fields, roads and houses share the same projection. Keep the land grid hidden during ordinary play. Show real residents and cargo at the correct leg of a trip. Carriers work from their own road. **Decision · 2026-12-20.** When both ends are quiet, centre the carrier on the road halfway along its length. **Decision · 2026-12-22.** Carriers and donkeys walk at the even pace of the road from the first step after a call, also round a sharp bend. Bend to the pile on the last strides, set the load down and straighten up on the first strides away. Whoever delivers at a door walks in at that pace and spends the rest of the step inside. When a new duty begins a little away from where somebody is drawn, they walk on from there and catch up; nobody jumps. **Decision · 2026-12-19.** While its road has more to carry, the carrier stands at the pile instead: at the place of the next load, or where the walk to the other end sets out. There is no step out to the road and back between two loads. Neighbours in a file or queue overlap by a third at most. Everybody on road duty walks at the pace of the road: nobody is drawn faster than that pace, whatever they were doing a moment before. A walker who reaches a stop early stands there. **Decision · 2026-12-20.** Open the leaves before the last step. Keep the walker moving up to the threshold, then hide them inside. At a flag the carrier walks to the particular place in the pile, lifts or lowers the good there, then walks back out along their own street. Nobody steps aside for another road. Keep the same people at the front and back of a heavy load through every turn. Match the shoulder grip and foot cycle to the load. Lead carriers and helpers gather, stoop, lift a shared physical load in step and lower it at the next flag. Let the whole team step clear before the next pickup. Show a parcel once during a transfer. Open delivery tracking from a road or supply panel. A resting worker breathes and blinks. Between loads, a carrier on foot can check the route, take a drink, look down the road or wipe their brow. Any new job takes priority. A planned building displays stakes and a sign for its future trade. Stack each delivered item on the plot until the builders use it. During assembly show actual loads moving up on the crane. Coordinate the winding handle with the height of the platform and reverse its turn on descent. Put a roofer on the receiving platform throughout every winch trip. A thin line tracks supplies and a gold bar tracks construction. First, a shoveller turns and levels the earth. The other builders leave home, collect any new tools from the Hall, follow the road and wait at their own stations. Only show scaffolding when the ground is level and all materials and workers have arrived. Send everyone back home after the work. On cancellation recall incoming workers from where they are. Show a pair lifting a frame while another builder climbs and works at height. The pair turn it into the near face of the building and put it down together. Crews of four or more install two sections, one on each face. Let both be seated before adding the upper floors. Add the crank operator, a mason and another upper builder on progressively larger jobs. Show each roofer climb to a deck and back with individual grips and footfalls on their own ladder. Pausing the site holds the structure and sends the crew home.

**Decision · 2026-12-16.** Use a continuous, shaded shoreline and pixel-textured meadows to soften the placement grid. Carriers meet buildings at the near edge of a path so they stay clear of walls.

Lift the site map symbols above the plot they describe, leaving a shadow on the ground. Use a mint cottage, a taller gold guildhall, twin violet towers and a coral dome for special sites, with the same silhouettes in the build menu and the legend.

**Decision · 2026-12-20.** The three trial carriers in Aurelia rise and fall slightly with each step in both the landscape and the carrier portrait. A parcel in both arms follows that same motion, with no change of grip. Keep the reach all the way to each assigned place at a flag.

## Sky and seasons

**Decision · 2026-12-18.** Flowering shrubs, bilberry, ferns, juniper, irises and aloe grow in [distinct habitats](understory.gd). Keep the same plant and outline as the seasons change. Reserve larger clumps for woodland margins and roughly one in nine open plots, leaving roads, flags, farms and building sites clear. Undergrowth is scenery and never occupies a building plot. It grows on green ground only, never on a mountain, sand, swamp or lava (2026-12-22).

A day lasts 150 simulation seconds. Seasons change every two days. Rain becomes snow in winter, which falls without a sound. Fireflies belong to dry nights in spring and summer. Dusk warms terrain and buildings before lamps, fireflies and the lighthouse glow at night. A window, fire or roadside lantern glows behind anyone walking past. Its light diffuses softly into the street. Meals and active batches change the smoke from household and workshop chimneys. Lighting never changes the HUD or pauses production.

**Decision · 2026-12-23** (owner). [Shadows](shade.gd) follow the sun. It rises in the east, stands in the south at noon and sets in the west, so shadows point west in the morning, north and short at noon and east and long in the evening. They lie farther north in winter, fade in rain and are gone at night. North is the top of the chart, so they turn with the view. Buildings, building sites, trees, shrubs, boulders, people, animals, flags and mountains cast one on the ground. It does not climb a wall or darken a person.

**Decision · 2026-12-23** (owner). Weather belongs to the island. Rain, snow, leaves and fog stay with the ground while the view moves, stop with the game's clock and return unchanged with a saved game. They never change routes or what is in sight. How cold and heat slow people down is a [rule of the island](../core/SPEC.md#seasons-that-matter) (2026-12-24).

- One wind blows for everything. It comes from the west-north-west on the map and turns with the view. A gust lays trees and smoke over, slants rain, carries snowflakes, combs the meadow in light bands and roughens the water. Between two gusts the air is quiet.
- A gust picks up leaves in autumn, petals in spring, a few seeds in summer, loose snow in winter and dust on dry, bare ground. Dust and loose snow stay behind walls and people; leaves fly in front.
- Rain falls near and far and starts and ends drop by drop. Some showers are heavier than others. Drops splash on land and draw rings on the water. The ground turns darker, puddles gather on roads and bare earth, never on a mountain, and dry within half a minute of the clock.
- Snow falls in flakes of three sizes that sway on their way down. A shower that begins as rain ends as rain.
- On some mornings, most often in autumn, fog lies over the water, along the shore and in hollows. It rises before sunrise and is gone by the middle of the morning. Hills stay clear, and buildings, flags and people always show through it. A new island starts with a clear first morning.
- The veil over undiscovered land is slow fog with light on its billows. It hides exactly what it hid before.

**Decision · 2026-12-24.** Where seasons matter, they can be seen without opening a window.

- The [keeper](bathing.gd) fetches a log from the pile, carries it in both arms and lays it into the furnace, once for every piece. In the heat a jar of water goes from the door to the pool instead. In between the keeper tends the fire.
- The fire burns only while there is something in it and dies down towards the end of a piece. Steam rises from the roof while it burns.
- People walk from the houses in reach along the road to the bathhouse, stay a while and go home again.
- The walls of a workplace that is too cold have a tinge of ice blue. In a heatwave the [air trembles](swelter.gd) over the land and lies still around a filled bathhouse. No rain falls.
- The window of a bathhouse and the plan of a new one show the border of its reach on the ground and outline the workplaces inside.

[Check the keeper's round for five peoples from every side, the fire and the way of the bathers](bathing_test.gd).

## Watching a shift

Show one entrance, facing its flag, in the preview, as the walls rise and after completion. For a rear entrance the door is out of sight. Keep the lamp glow, visible leaves, bell, chimney smoke, roof flags, washing line and snow aligned with the chosen side.

**Decision · 2026-12-18.** Show the person walking in the direction of travel, including head on, directly away and in profile. The same applies to a walk with a tool, a heavy load, a sapling, a hunting parcel or a lead. Keep the feet on the path through every camera turn. Use trade headwear, aprons, belts and local colours on the person at work and in transit.

Walk each new hire from their home, calling at the Hall only when they need a tool. Follow the road to the workplace entrance. Show the lead and helpers waiting at their stations until the other workers and materials have arrived.

Farms, woodcutters, stonecutters, sheepfolds and fishing huts show their gathering phase while producing. Workshop figures portray the recipe cycle. At the sawmill, roll a log into the guide while the other worker checks the outfeed. **Decision · 2026-12-22.** In every trade one worker carries each finished good to the building’s [flag](doorstep.gd) and sets it down there like a carrier. No drawing goes on to stack or lay aside goods. The brewery pours, stirs and serves. Let the beekeeper smoke the hive, lift a comb and fill two honey pots. Bees keep flying between shifts. The fish smoker turns a fresh catch on a spit, brushes it with the same honey and wraps three rations with bread. The tannery stretches, scrapes and rolls a hide. Keep a paused batch visible when a crew leaves. Bank the brewery fire and leave the hide soaking, stretched or rolled until the work resumes. The carrier count refers to actual road assignments. Once a ship has been paid for and loaded, it departs and a replacement approaches the quay.

Track a selected delivery through each flag and aboard the correct animal. In Traffic, highlight only the remaining legs of each delivery. A shared stretch brightens for each parcel in either direction and fades as loads pass or are cancelled. A carrier, builder or other resident has no individual selection control.

At the joinery, steady the piece before using the plane or mallet. Show the finished furniture ready for pickup. Work the bellows while the ironmonger forms fittings. Show glass change colour as it cools, then leave it for a carrier. Tie the joint and hang it up. Stitch a harness before fitting the brass buckle.

At the [exchange](../../artwork/bazaar.mjs) the packer ties two parcels to a cart. Both show the good that arrived. The customer hands a sealed receipt to the shopkeeper and pushes both away. Only the residents are on the staff list. A paused or disconnected exchange holds its pose.

Sift sand into a shared basket. Water and shake the olive branches over a net. Grind the olives, then collect oil from the press in the same glazed vessel the potter made. At the trading house weigh the chosen cargo and seal the agreement. At the quartermaster's tent pack bread, meat and ale for the road.

When a carrier approaches a finished building's visible door, open it as they arrive. Open the main gates for a change of watch and for an expedition leaving or coming home. The Hall bell swings at dusk and dawn, with a matching sound audible nearby. Bring one resident out of the home's one doorway after supper and have them go back inside when done. Show the bowl with the actual portion, followed by reading or knitting. Use a simple bowl if an older save has no record of the meal. Move the household washing and cloth in the wind. Hang one piece per bolt at the weavery until it is collected. Show the storekeeper recording deliveries and the chosen stock on the shelf. When homes are close together use Watch up close to see through the foreground.

Use the same entrance for a change of shift, a private visit and a delivery. Follow the street between buildings. Keep a steady course even through a crowd. Passing a resident can briefly obscure them at the flag. Never dodge or jump sideways to compensate. Walk along the edge of the yard to a work station on another wall. When a batch ends, start home at the last work position. For a paused workshop, leave and return at the place the work stopped. A field job or expedition can cross open land. Leave the grass intact. Only real roads show worn grass and footprints.

At a farm, show a worker sowing, watering, raking and carrying sheaves. A sheepfold shows grazing animals, the shepherd removing the fleece and an armful of wool. At a cattle farm, fill both sides of the manger, tend the cow and lead out a calf. At the butcher’s, chop, trim, tie and hang the joints on the rail; show the folded hide on the bench. Cattle keep grazing between orders. At a stable the keeper fills the trough, brushes the mule, fits a basic pack and takes the halter. A trained animal goes to the Hall on a lead. Reserve the red harness for animals fitted by the saddler’s trade. Match the stonecutter's hammer to the stone face. Pause during a shift to stop the tools and the progress of the crop. Small animals remain free to move.

**Decision · 2026-12-22.** Everybody who works outdoors goes through the real movement with both hands. The reaper takes a bunch of ears, cuts low and lays it down. The sower takes seed from a basket and throws it in an arc. The fisher casts, waits, feels a bite and hauls the fish in; whoever fishes away from the viewer is seen from behind. The geologist kneels and taps the stone. [Activity](activity.gd) places them so that the tool meets the thing it works on.

At the clay pit, show the digger working wet earth into blocks. Let the pot rise under the seated potter's hands. Brush crystals across the drying pools. The dairy worker fills a pail, the cheesemaker adds salt and stirs the curds, the apple picker climbs a ladder, the cider maker turns the screw to fill a pot and the cook serves a steaming dish. Each job ends with the worker carrying its product back.

Let the stonecutter walk from the sill to reachable granite. Face the stone for four pickaxe strikes, then carry the block in both hands to the quarry’s flag and set it down there like a carrier. **Decision · 2026-12-22.** There is no crane, sling or platform. Walk out and home at one even pace. While the stonecutter rests indoors nobody is seen and the door stays shut. The selected worker stays in view on the trail. Cut the largest shelves away first and show the same remaining rock on the chart. The final block leaves clear ground.

At the lodge the worker leaves through the doorway, follows the saved path, steps clear as the crown falls, removes branches and carries the trimmed timber in both hands to the lodge’s flag, sets it down and goes in. Leave clear ground where the tree stood. Show the forester carrying a new sapling to a meadow or clearing. At the plot, turn the earth, set the tree and water it. The tree grows where the worker set it. Follow the selected cutter or forester away from the door in close-up. Moving the view by hand releases the camera. Each woodland plot has one visible tree. Soften any foreground branches that would cover a close-up of a building, a crew or a party. Use the actual size of each growing tree.

The fisher walks to the shore, steps down to the water, casts a line and carries the catch home to the hut’s flag. The farmer sows and cuts on the chosen field in the same way. Pausing work holds this trip. The two people at the trading quay walk along the jetty to draw a trolley down from their store. Show one marked crate per commodity. Lift each in a sling, set it down once and leave it in place on deck through departure. Leave unfinished work in place when a shift is interrupted. When the crane is waiting over a load it must be possible to see which goods are still on the trolley. Watch up close includes the water alongside the selected workplace.

At the shipyard the rigger works the windlass while the shipwright drives pegs and the carpenter cuts wood on a trestle. Fit the frames over the keel, lay planks and close the deck. Replace the benches with hauling lines. Pivot the spars into place and hoist the bundled sails. Once provisions are aboard, open the sails and launch the Skylark.

Place a fluttering standard at each flag. **Decision · 2026-12-18.** Lay up to eight waiting goods in one pile in the middle of the flag's plot. Every place is a spot on the ground. Keep every unit in the same place until pickup. Carry and store it at the same size, with the same materials. **Decision · 2026-12-20.** A train of one to three mules works independently. Draw no travelling driver or dangling rein. Each animal shows the goods actually loaded into its own baskets. Resting mules can turn to their keeper and lower their head. Paved roads have a staggered stone surface. Reinforced lanes have contrasting stone borders. Show the extent of the upgrade even with the traffic overlay off.

## Frontier

Carve boundary stones in the settlement’s colours with the same crest as its flags. Place one on each unclaimed land edge of the territory. Check the [change of border](picket_test.gd) before arrival, on duty and after recall. A build preview outlines existing territory. A garrison preview marks newly reachable plots in mint for the first arrival and gold for the rest. Marching guards follow the saved route. Leave an empty mast and a shield at a vacant garrison. Fly the colours as soon as the first stationed guard secures the ground. Lower them on the last recall. Keep each guard visible at a gate, balcony or patrol station. Show only those present, with a matching row of pips. Show paid drills where the pupil is posted. Leave the other guards in place. Follow each chosen guard to the gate and use the stairs for tower duty. A [muster check](parade_test.gd) follows a full fortress through departure and return.

At the drill hall show one instructor coaching one resident in bow practice or sword work according to the current class. Show that same trainee once, going inside to change into service kit before marching to the Hall.

Draw discovered locations, people and party movement at their actual coordinates. Show one Hall carrier walking to a chest and returning with the find. Show the carrier at the chest, an exchange for an offer, or the duels of a battle. During travel show each company walking from its own gate. Show only remaining defenders at home. A settlement flies both colours after unification.

**Decision · 2026-12-24.** The find under a [cairn](visits.gd) is dug up with a spade by somebody dressed like the crew that levels the plots: three strokes, the second opens the stones, the piece comes up on the blade and goes home in both hands. The spade stays in the earth. The pieces from the treasury [stand on low pedestals](display.gd) along the long wall of the founding Hall, away from its door in every view. The lantern and the festival glass shine at night.

**Decision · 2026-12-22** (replaces two groups that rock against each other in the doorway). [Duels](duels.gd) are fought on open ground. **Decision · 2026-12-24.** An army halts two steps before a village and fights there, [up to two pairs at once](fray.gd); before an enemy building it fights around the flag. The others stand by, clear of the blades, and face the nearest pair. Nobody jumps: everyone walks to the next opponent, in at the captured gate and home again ([check](fray_test.gd)). **Decision · 2026-12-25** (owner: as realistic as possible; replaces a spark for every blow and strokes by turns). Splinters fly from a shield, sparks from a blade that is parried, drops from a wound; dust rises from boots and from whoever falls, and the grass they fight on is [trodden down](duels.gd) for a while after. A push with the shield drives the other one back, and later the ground is won back ([check](duels_test.gd)). Soldiers march, stand by and mount guard on an attacked building with shield and sword in hand. Those who wait drum on their shields now and then, and all of a side cheer a victory. Each kind of blow has its own sound at that moment. The party arrives at its places in the line and leaves from them. [Whoever falls](fallen.gd) goes down from the reel of the last blow, stays there, turns into bones and is gone, all from the saved record and the clock ([check](fallen_test.gd)). In the battle for the two Halls the race panel shows the duel, as neither island has the place.

Decorative grass and rubble leave their plots available. Workable outcrops are large, layered groups of granite. Seeded wildflowers, ferns, mushrooms and seed heads change with the season. Reeds favour the coast. New roads, sites and wheat plots replace low plants, and none grow on the ground a farm may plough next, so nothing pops up when a field is cleared.

Snow settles and thaws over the winter. Match the covering on the ground, tree crowns, rocks and roofs. Keep characters, doors, flags and lamps visible. Scattered snow comes off a falling tree with the leaves. Art follows the clock without a seasonal penalty to production or movement.

**Decision · 2026-12-22.** The [ground](land.gdshader) is painted from seven [materials](../../artwork/ground.mjs) at the pixel size of the buildings, at every zoom. Shifted copies take turns over broad patches so that no repeat shows. Grass keeps the colours of its landscape and season and takes its blades from the picture. Rock takes the colour of the landscape; its painted light carries the crags and the slope of the terrain adds broad light and shade. Snow lies on the lit ledges first, on peaks all year and everywhere in winter. Materials meet along their own forms: blades reach over sand and swamp, crags jut into the meadow, and a mountain throws a short shadow. Swamp pools glint and freeze over. Nothing grows in the surf.

## Study

**Decision · 2026-12-24.** The [scholar](study.gd) of an academy sits or stands at the desk on its front and writes as long as there is something to study. The pen goes into the ink before each line and follows it across the sheet. Without parchment or goods, or with nothing chosen, the hand goes up from the desk and the scholar thinks. A round of writing belongs to a quarter of a load, so a saved island goes on in the same line.

**Decision · 2026-12-24.** A road [paved to order](errands.gd) grows in front of the person who lays it: the stone is carried out to the end of the paving, half a link appears when the spade work there is done, and they walk on over it. On the way home they carry the spade. With pack saddles a third good lies across the two on the donkey.

## Prospecting

A valid plot for woodcutters or stonecutters previews the walking route alongside the road spur. Mark other reachable sources. Amber indicates that trees are cut, growing or reserved. The apiary and gold wash mark the resources in range without suggesting a walking route.

## Neighbour visits

Show a trader and a loaded animal travelling together. At the settlement, unload the offered wares into the partner's hands and bring the traded goods back. A livestock trade sends two animals home. The ordered goods change hands during the meeting, while the council and stock ledger account for the full shipment.

For a friendly match, keep the faces of the chosen guards. They set down their shields and grip the same rope. Mark the centre with a ribbon, pull it over a chalk line and award a point. Both parties play to three. Winning guards return with a medal.

Light a discovered settlement after sunset. Add the second standard and its lamp after unification. Leave hidden settlements dark. Keep travelling parties visible behind roofs in close-up, when following them and when watching them pass at a fixed point.

**Decision · 2026-12-22.** Every half minute or so [a gust](breeze.gd) crosses the island and the trees lean with it, one after the other. In between they stand still. Lean each tree from its roots as one drawing, so the foot, the picking area and the felling keep their place. The wind follows the town's clock: it rests while the game is paused and a reloaded town shows the same gust. A tree under the axe comes to rest before it falls.

Deer and hares share the landscape with settlers. Let them crop the grass, look up and move with the seasons and the game clock. Let them walk behind foreground trees and cross meadows in front of crops.

Watch the hunter kneel over tracks, look up, draw the bow from the Hall and shoot as the animal takes cover. Follow the arrow into the brush. Let the hunter follow and tie the hide onto a wrapped parcel. The animal disappears in the brush. Keep the scene non-graphic. Birds scatter, the hunter carries the catch home and both products reach the hut together.

## Title

Keep the harbour light and the square sail in view on the still [opening illustration](../art/harbour.png). The title and actions occupy the pine shade on the left. A title screen must run without a saved settlement.

## Landscapes

Show the contrast between a grassy bay, fir-lined fjords, warm savanna, willow wetlands and windy narrows. Keep the land grid hidden. A tree retains its identity when it falls. The stump is visible only during cutting and hauling. Show the same coast and local colours on the chart and the island. Give the hull enough water to leave its mooring. Hand-placed buildings, lamplight, snow and working people must stay legible in each region.

## Inspecting a work yard

A regular click on a workplace or building site keeps the map at the current position and scale. Fade an intervening tree, rock, house or scaffold when it covers the selected yard. Other workers, carriers and flags remain visible. Clearing the selection restores the ordinary map. **Watch** opens the selected workplace in close-up.

## At the Hall and the fair

Make the Harbour Hall the easiest building to find from across town. Keep neighbouring doors and flags accessible as people pass. Clicking the upper storeys or the belfry should open the Hall. A person who goes through a door spends a short time out of sight before coming out again. Let the carrier go inside while the pack animals wait. Show a guard disappear through the gate before they reappear in the yard or on a parapet. Give the sentry a normal stride, a turn and a real pause.

**Decision · 2026-12-24** (owner). A building keeps its ground when the camera turns. Every picture stands on the middle of its plot except the Hall, which is much larger and lies behind its plot, seen from the flag. [Where the walls of each Hall stand](../core/approach.gd) is measured once per people, and each of the four views moves the picture there, with its door, lights, bell, fire and ruins. Pointing at it follows the picture. [One spot of ground from all four sides](../core/bearings_test.gd).

Show paper being pressed, type being set, print bound into books, cloth changing colour, hot copper being poured and tarts being taken out of the oven. Tie waterwheel motion to actual work. At the pavilion put the goods of the chosen event on the table. Let the hosts start the celebration when everyone has reached the gate. Follow arriving neighbours along their path and show them go home when it ends. Retain the same moment of work, song and movement after a pause or reload.

## Grain, water and cloth

Wait for the miller and sack carrier before grinding grain. Feed one measure into the hopper, catch the flour as it falls and tie one sack. Knead a loaf and put it into the bakery’s hot oven. At the well, draw a bucket and tip it into the trough. Keep the water carrier’s feet clear of it. Show two fleeces becoming one patterned bolt as the spinner turns the wheel and the weaver works the shuttle. Preserve these movements through pausing, a shortage or a saved game.

At dusk the lighthouse beam turns around the centre of its lantern room, including a lighthouse that looks out towards the far coast.

## Guilds, livestock and the market

Let the crew turn malt in the kettle, tap two mugs and scrape the hide on the rack. See a cow feed and the mule practise with its pack. Use the same halter when an animal leaves the stable and travels to the Hall. Bees and livestock remain at their buildings when the people go home. Let the beekeeper fill two jars and the smokehouse turn honey, bread and fish into three rations.

In the market show actual deliveries, leaving spaces for goods still on the road. Tether the mule beside the desk on the Winding Trail order. Let the clerk mark the ledger and lay out the agreed return goods, including any relic bonus. At the inn serve honey and ale or two hot meals and cider. Keep the table set for as long as that service helps the workshops. A new menu takes effect on the next service.

Check [assignments](fitted_test.gd), [mules](stables_test.gd), [the four contracts](merchants_test.gd), [both menus](taproom_test.gd) and [the walk home](homeward_test.gd) with the game running and on reload.

**Decision · 2026-12-17.** When a woodland shift is interrupted, keep the cut trunk, opened soil, young tree or parcel where the resident left it. Leave wildlife grazing until the chase. Avoid holding a flying arrow or bird in the air while a hunter is off duty. Check the [departure and return](outing_test.gd) with the same job before and after a reload.

**Decision · 2026-12-17.** Show all three fittings as the ironmonger fires, strikes and cools them. The joiner saws and the cabinetmaker planes. Keep completed pieces beside the bench until the rest of the batch is ready. Pair the icons and task labels with actual work, including chopping, trimming, stitching and hanging. [Verify the equipment, worker positions, sounds and output](fitted_test.gd).
**Decision · 2026-12-17.** Roads, flags, routes, occupants and working scenes share the sloping island. Show the real patch of exposed earth from the first shovel stroke. Walk with the spade between cuts and back to the crew meeting place at the same pace. Put survey stakes on the current ground and leave the site flat once the crew finishes. Roads have trampled, uneven verges, wheel tracks on earth, fitted stone on paved ground and stronger edge stones on busy routes. Leave the walking line legible through rain and snow.

**Decision · 2026-12-18.** Draw a planned road in sections. Indicate the direction and severity of changing height. Show a level pace estimate adjusted for the grade and paving in each direction. Keep road previews, turns, team order and goods on the same terrain.

**Decision · 2026-12-18.** Show striped mountain ground before the assay and show the mineral and remaining units on each surveyed plot afterwards. Keep the zero on an exhausted site once its mine is cleared. Fit mist to the terrain’s own surface. Conceal wildlife and detail on unseen ground. Keep remembered terrain dim. Hoist a tower’s signal when its scout arrives and lower it on departure. [Check all four towers](lookout_test.gd).

**Decision · 2026-12-18.** Size a doorway against the people using it. The guardhouse should still read as a military post while the Harbour Hall remains the broadest landmark on its street. Check all the moving [door apertures](doors_test.gd), then walk guards up to each [watch post](watch_post_test.gd) in all four orientations. Keep the same threshold for the plan, the final scaffold course and the finished building.

**Decision · 2026-12-18.** Show each step from stock to the finished equipment. The shield maker binds boards, the smith draws a hot blade and quenches it, the armourer links rings and shapes the helmet, the bootmaker stitches two uppers, the bowyer bends and strings a stave, and the toolwright fits carved handles. The [bench](armoury_test.gd) fills once for each unit in the batch. Keep its part-finished stock when the worker goes home. Derive duties and audio from that same clock.

**Decision · 2026-12-18.** Show rubble in place of a defeated Hall, with a chest and barrel until the ship arrives. The chest is the closed chest of the treasure settings, at four fifths of its size, and the carried chest uses an icon drawn from the same chest. Show the real returning scout and cargo between the entrance flag and the victor's door.

**Decision · 2026-12-18.** Turn the landscape in quarter turns. Retain the same ground point at the centre, fixed slope and street geometry, active plot and door orders, and upright pixel artwork. The near side, front/rear view, occlusion, motion, weather, site signs and lighting follow the new angle. Check [six approaches in four camera views](walkway_test.gd) and the interactive orbit.

**Decision · 2026-12-18.** Show the decks going up before anyone climbs, the braced roof timbers turning upright after the walls and the scaffold coming down after the last descent. Each mallet strike at ground level can scatter shavings. The roof and the builders advance together, even across a save and reload.

**Decision · 2026-12-18.** The site map uses an amber pennant on flag-only sites. Show the largest available roof everywhere else. Suppress geological signs while reading the map.

On the water, keep the raised stern, lanterns and overlapping strakes legible against reflections. Show a small wave at the moving bow. Read the community by its sails even against a crowded quay. Keep the crew, line and loading tackle in contact through each step of the voyage.

**Decision · 2026-12-18.** Let players judge the role of a building from across the street. One-room woodland and quarry huts occupy at most 84 × 86 world units, including the crane. Other small sites stay within 96 × 115, with clearance to 130 for mine headframes. The watch post rises above a picket and stays below the Hall. Preserve height where function requires it, including the lighthouse. Check the [front and rear silhouettes](proportions_test.gd) in every community alongside actual door clearance.

**Decision · 2026-12-18.** Make each shift legible, including before the first load. A storehouse has no keeper; up to eight parcels outside show what it holds most of. The scout scans above the railing and waiting specialists inspect the equipment they collected. At home, residents can read or mend between deliveries. Only a delivered meal sets the table. [Every new working position](occupied_test.gd) needs a crew animation, an outdoor route or its own visible task.

**Decision · 2026-12-18.** Show the actual order in the hands of the toolsmith or joiner. Both explicit orders and normal stock replenishment yield one tool after the final pass. [Check each tool](occupied_test.gd) in progress, on the way to the flag and at the flag.

## Military response

**Decision · 2026-12-20.** Show the attacking soldier walking from the opposing settlement to the gate. **Decision · 2026-12-22.** There the guards come out one by one and [fight a duel](fray.gd) with the same figures, strokes and sounds as in a battle, and the watch that is left takes up arms. Keep the original walls on capture. Replace the sentries and show the occupier’s standard. Animate the flight, hit and miss of each stone from the simulation clock.

## Street flags and building selection

**Decision · 2026-12-20.** Plant the mast on the road node in every view, including crossings and the front step. A click selects a building. Moving the pointer across its roof or base does not light a diamond. Keep the deliberate selection mark and action previews.

## Burning plots

**Decision · 2026-12-23.** Replace the workshop and any jetty or crop with [burning ruins](embers.gd) at once. Show distinct fires on fallen beams, with sparks and smoke following the island wind. The smaller fires die back first. Rain knocks the flames down, leaves pale steam above the coals and brings the rubble phase forward. Crackling stops when the last flame goes out. Let the glow fade while the plot cools. [Check both phases across saves](embers_test.gd).

## Woodland stands

**Decision · 2026-12-20.** Use three or four compatible species on an island. Group the dominant tree of each patch with related understory. Keep a few neighbouring species at the edges. Reeds and irises prefer wet ground. Allow variation within every stand.

## Parcels at flags

**Decision · 2026-12-20.** Draw the [parcel](freight.gd) in its numbered place without a rectangular shadow. The same alpha cutout stays readable on snow, bare ground and pavement.

## On the road

**Decision · 2026-12-20.** A lone idle porter stands on the road centreline, halfway between its flags or the flag and the entrance. Leave directly for the next pickup while there is work. A resting pack animal can stand alongside.

## Breaking a slab

**Decision · 2026-12-22.** The stonecutter swings the pick with both hands. Worker and pick are [one picture](../../artwork/fieldwork.mjs), and [the quarry](quarry.gd) reads from it where the point is. Keep a single shaft length through the swing. Chips leave the point that lands on the seam. [Check both sides at contact](quarry_test.gd) as well as the block set down at the flag.

## Across a bay

**Decision · 2026-12-20.** Show timber landings at both flags and mark the course with buoys. Leave the skiff at the pier while its rower is on foot. Keep cargo visible aboard between the two landings. Check the crossing from the shore menu through to removal.

## Six possible approaches

**Decision · 2026-12-20.** Show only routes the island can use. The border, the paper chart and the plan share the same six sides. Turning the camera preserves the entrance the player chose. Test a new home facing each of the [six bearings in every community](facade_test.gd), then check [the real trips](walkway_test.gd) from the flag to the sill.

## Several towns

**Decision · 2026-12-25.** What the last discoveries change can be seen. With signal fires an iron basket burns [before each garrison](watch.gd) that has somebody in it, by night with a glow. After a cattle raid two calves lie beside the walls until they are led away. Both keep to the side away from the flag, further out at a fortress. With crossbows a [bolt](fray.gd) flies from the top of the walls to the breast of the first attacker. Rivers' farms draw [paddies](husbandry.gd) with standing water between low banks where a field lies beside water or swamp. [Check the garrisons](outworks_test.gd).

**Decision · 2026-12-24.** Draw all towns of a battle in [one picture sorted by depth](life.gd). Each keeps [its own memory of motion](cast.gd), and nature, animals and weather are there once. An island with one town looks exactly as before.

Tie a [streamer in the town's colour](livery.gd) under the cloth of each of its flags and to every other border stone. Two towns may belong to the same people, and some peoples have flags much alike. Where two towns meet, each draws its line just inside its own land and the stones take turns.

Show the others only as far as the player sees. On charted land out of sight stand their [buildings, flags, roads and borders as last seen](memory.gd), without people. The memory lives in the view and is empty after loading a game. A captured building keeps the walls of its builders and flies the flag of its owner. **Decision · 2026-12-26.** Its new people work there in their own clothes and with their own tools, at the places its builders laid out. In a drill hall its builders’ soldiers train. The people who lived in it come [out of the door](fray.gd), run, slow down to a walk and [collapse](fallen.gd); the body lies there in the clothes of its trade, later bones, under snow in winter. The dead of every town are shown where the player can see them. [Check](captured_test.gd).

[Pictures](frames.gd) that nobody has drawn for twenty seconds leave the memory once all sheets together pass 2.5 GB. What comes back into view is read in the background and missing from the picture until then.
