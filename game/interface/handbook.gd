extends RefCounted

const Pen = preload("../view/brush.gd")
const Book = preload("../core/catalog.gd")
const Peoples = preload("../core/communities.gd")
const TOPICS := [
	["home","First settlement","A village by the sea"],
	["road","Flags & roads","A load changes hands"],
	["bread","Food & supply","Keep the village fed"],
	["leather","Country trades","The well and the wheat field"],
	["iron","Mining & metal","Two trades in the hills"],
	["shield","The watch","Expand the frontier"],
	["chest","Council","Follow a rumour"],
	["barter","Ships & trade","From fishing hut to shipyard"],
	["meal","Harvest","From clay to a banquet"],
	["caravan","Allied villages","Visit an ally again"],
	["tracks","Woodland","From the forest to the village"],
	["furniture","Building a town","Fittings, furniture and glass"],
	["oil","Preserving food","Stores for a long journey"],
	["scales","Merchant orders","Supplying the hinterland"],
	["kit/hammer","Work crews","How to staff a workplace"],
	["books","Printed books","From wet reeds to bound books"],
	["pennant","Cloth & dyes","A parade in your colours"],
	["compass","Sea charts","A needle under glass"],
	["rosette","Island fairs","Invite the four shores"],
	["boat","Harbours & ships","A colony on the far coast"],
	["treaty","Five peoples","The peoples of the strait"],
	["barter","New voyages","Campaign and free play"],
	["book","Controls","Around the island"]
]
const LESSONS := [
	[
		["saw","board","Find a site for a sawmill","Choose First planks. Place the sawmill near your woodcutters. Press R and join its flag to a connected one. You can also enable Auto road in Build."],
		["lodge","log","Watch the work","Choose Watch up close at the sawmill to follow the work. Press Y to visit a reported event or see which workshops are waiting. Press H to find the Hall again."],
		["light","barter","Light the coast","Click the current goal whenever you want the next workshop. Press C for the full charter. Your town keeps growing after you finish, even in a race."]
	],
	[
		["hall","road","Plan the handoffs","Choose Build road at a flag. Click a turn and choose Continue or Place flag. Right-click to undo. A flag holds eight goods. Carriers take the last load straight to the door."],
		["house","person","Find a delay","Press T for traffic. One carrier works each stretch. Hall carriers stay even on quiet roads. In the ledger, choose a good to give it priority on alternate turns."],
		["stable","mule","Put donkeys to work","Traffic widens a busy road for one donkey beside the carrier, with one more ware. Paving only adds speed. Set a limit on the road or at a flag. Train more at a stable."]
	],
	[
		["mill","bread","Bake for the miners","Place a wheat farm, a windmill and a bakery. The bakery also needs water. Miners eat fish, meat or bread, one piece for every load of ore."],
		["pantry","ration","Pack for the frontier","A smokehouse packs three provisions from one cut of meat, one loaf and one ale. Reserve one pack for each guard who goes into battle."],
		["hall","chart","Track a missing delivery","At a waiting site, press K to trace supplies and follow a load. Choose a good on the top bar for all stock and orders. Open its production map to see every ingredient."]
	],
	[
		["brew","ale","Draw water and brew ale","A well draws one bucket at a time. The brewery cooks grain and water into ale. When cattle farms and breweries compete for grain, add another wheat farm."],
		["tanner","leather","Dry the hides","Cattle farms take water and grain. The butcher makes meat and a hide from each animal. The tannery soaks and stretches each hide into two pieces of leather. Supply the bootmaker and shield maker first or sell leather at the market."],
		["inn","honey","Feed a festival","Give the inn honey and ale. A feast speeds up workshops by 20% for 45 seconds. Pause the inn to save honey for provisions or ale for recruits."]
	],
	[
		["mine","ore","Feed the miners","Iron, coal, gold and granite each have a mine of their own. Place it on mountain ground with its ore within two points; a geologist sent to a nearby flag leaves signs. One fish, cut of meat or loaf brings up one load."],
		["smith","kit/hammer","Make tools","The tool joinery carves wooden tools. The toolsmith uses iron and planks. What you order comes first. The rest follows the chances under Town orders (O)."],
		["mint","coin","Strike coins","Dig for gold in a gold mine, or put a gold wash near rock and supply it with water and fish. The mint turns gold and coal into coins for promotions or trade."]
	],
	[
		["fort","shield","Send the first sentry","Connect a barracks (2 guards), guardhouse (3), watchtower (6) or fortress (9) by road. Guards march from the Hall. The first arrival claims the whole marked area. Press O to say how full garrisons are."],
		["barracks","ale","Train a guard","Forty-six guards start at the Hall. The drill hall trains one more for every full set of gear. An instructor stays there. Supply bread, ale, shield, mail, helmet and boots, plus a sword or bow. The graduate goes to the Hall."],
		["post","coin","Move a veteran","Open Staffing and ranks, then Change of watch. A reserve guard walks in before the veteran leaves. Coins go to every garrison by themselves. One promotes a guard of each rank below the highest."]
	],
	[
		["cache","chest","Scout the island","Press E to check a bearing and ask for a suitable lookout site. Bring a rumoured place within a staffed border. The founding Hall sends a carrier to recover a treasure. Wait for the relic to arrive home."],
		["outpost","treaty","Send an envoy","Choose a neighbouring town and inspect the gifts it wants. An agreement shares its craft specialties and brings a new guard home. You can unite all three neighbours peacefully."],
		["citadel","shield","Or challenge a neighbour","Choose guards from nearby posts. The village strikes back at your nearest one. A sword and bow from one post add 1 strength. Win three rounds to unlock the town’s crafts."]
	],
	[
		["wharf","fish","Supply the trading quay","Leave room by the sea for a quay and lighthouse. The first ship wants bread and fish. For the third, set up a sheepfold and weavery. Three departures unlock the light."],
		["market","barter","Trade inland","Trade local food and crafts for supplies from inland merchants. The market runs separately from ships. The ledger shows what you can trade at the Hall for a missing ingredient."],
		["yard","cloth","Launch the Skylark","After the light is lit, extend your border to a distant beach. Open The Long Crossing to plan a shipyard. Supply the keel, rigging and provisions to earn two harnesses."]
	],
	[
		["potter","pot","Fire the pots","Open Craft to find the clay pit and pottery. Each firing takes two blocks of clay and one load of coal. Three pots come out. Both the cider press and the kitchen need them."],
		["cheese","cheese","Prepare the ingredients","Choose Harvest to put salt pans by the sea. Send grain and water to a dairy farm. The creamery needs two pails of milk and one salt to make two cheeses. Water an orchard for apples."],
		["kitchen","meal","Serve a banquet","Press two apples into cider. Cook cheese and apples for three meals. Open the inn and choose Banquet. Two meals and one cider speed up every workshop by 40% for a minute."]
	],
	[
		["outpost","treaty","Return to the village","After a treaty or a victory the village flies your flag. Lay a road to its flag and its people bring you goods. To visit, press E and select it. Keep a staffed post within reach."],
		["stable","caravan","Take the caravan","Choose Caravan and inspect the two requested goods. The party also needs a spare donkey. It returns with the agreed goods. Every village has three rotating orders."],
		["fort","medal","Try a tug-of-war","Pack one provision per guard, plus a meal and a cider to share. Leave a sentry. Win three pulls to earn a medal for each guard. After each of your first three wins the hosts send a stronger team."]
	],
	[
		["forester","sapling","Start a grove","Foresters plant on free meadow within six points, anywhere not beside a building or on a road. Saplings take 42 seconds to grow."],
		["hunter","tracks","Read the tracks","Choose Hunter’s hut under Food. Tracks mark game within nineteen points. Hunters stalk deer and hares and bring back the kill. One tree in twenty shelters animals that come out every few minutes."],
		["tanner","hide","Put both goods to use","A hare, a deer or a head of cattle gives one cut of meat and one hide. A tannery needs hides and water. The Hall can store any surplus. An exchange trades spare goods in pairs above your chosen reserve."]
	],
	[
		["joiner","furniture","Make furniture","Find the ironmonger under Metal. Iron and coal make three fittings. At the cabinet shop, two planks and one fitting make two pieces of furniture."],
		["glassworks","glass","Glaze the windows","Build a sand pit on the coast under Harvest. Two loads of sand and one of coal make three panes at the glassworks. The glassblower waits for the glazier to arrive."],
		["hall","person","Raise helpers","Nobody lives in houses. Everybody lives in a Harbour Hall, which raises a new helper every few seconds while fewer than a hundred wait. A helper takes a new tool from the Hall to learn a trade and keeps it."]
	],
	[
		["butcher","meat","Fill the larder","A hunter brings meat from the woods. For more, raise cattle on grain and water and send them to a butcher. Each animal gives a cut of meat and a hide."],
		["oil","oil","Fill the jars","Find the olive grove and oil press under Harvest. Water the trees from a well. Press two loads of olives with one pot from the pottery for two jars of oil."],
		["quartermaster","ration","Supply the expedition","Provisions are made of meat, bread and ale. A quartermaster turns three of each into ten provision packs. The smokehouse is cheaper to build and does the same in small batches."]
	],
	[
		["factor","scales","Take an order","Choose Trading house under Guilds. Select one of six barter orders. Repeat keeps it running. Changing the order returns unused cargo to the network. A nearby workshop can supply it directly."],
		["store","chest","Open a second store","A storehouse works like a second Hall. Spare goods and people without work go to whichever is nearer, and the nearer one supplies a site. Open What comes and goes to collect, send out or refuse a good or a trade."],
		["saddler","harness","Outfit the donkeys","Supply the tannery and weavery. A saddler uses two leather and one cloth to make two harnesses. Each spare harness at the Hall gives one donkey team an extra 15% speed."]
	],
	[
		["court","person","Find an idle resident","Press N to see who is in the Hall, working or on the road. Every resident lives in a Harbour Hall, and idle helpers wait there for a job."],
		["hall","kit/hammer","Equip the next specialist","A resident collects a tool at the Hall and keeps it while the job lasts. When work ends they return the tool there, then walk home. Order spares in Equipment."],
		["saw","board","Meet the crew","The leveller comes with a spade before the builders raise the frame. Click the site and press J to check the crew’s progress. Carriers and water drawers can work without a tool."]
	],
	[
		["papermill","paper","Lift the sheets","Under Science, choose Reed beds and Paper mill. A well supplies both. The mill beats a bundle of reeds in water, then the papermaker lifts two sheets from the vat."],
		["printer","ink","Ink the press","The ink works grinds coal into olive oil for three pots of ink. A typesetter and printer run the press. Two sheets and one pot of ink give you three prints."],
		["bindery","books","Sew the spines","Each pair of prints needs a piece of leather. The binder stitches two books. Deliver them to the pavilion for the Guild Fair or Lantern Nights."]
	],
	[
		["dyeplot","madder","Dig the roots","Choose Fair and plant a dye garden. One bucket of water grows three madder roots. Give a sheepfold room to work and send wool to a weavery for cloth."],
		["dyer","dyed","Fix the colour","Build salt pans on the coast under Harvest. The dye house uses one salt, one madder root and one cloth per dyed bolt. Watch the dyer lower the fabric into the vat."],
		["loft","pennant","Raise the pennants","At the signal loft, a dyed bolt and one iron fitting make two pennants. Save wool for the tailor. One wool and another bolt make two fine coats for the Dyers’ Parade."]
	],
	[
		["copperpit","malachite","Find copper ore","Place a mine on mountain ground with copper within two points; a geologist's signs show where it lies. Its miners eat fish, meat or bread like those of an iron mine. Build the copper works under Science."],
		["compassmaker","compass","Fit the needle","At the copper works, one load of ore and one of coal yield two ingots. The compass shop uses one ingot, a pane of glass and an iron bar to make two compasses."],
		["chartroom","charts","Plot the coast","Set up a paper mill and an ink works. In the chart room, two people use a compass, a sheet of paper and a pot of ink to draw three sea charts. Send them to Wayfinders’ Day or Lantern Nights."]
	],
	[
		["pavilion","host","Open your own fair","Choose Fair and build a pavilion. Select it to choose a fair for your own community. Check the supplies and click any good to find its suppliers. A steward and musician host the event."],
		["pastryshop","pastry","Make apple tarts","The pastry shop under Food bakes three tarts from an apple, a sack of flour and a jar of honey. Guests bring iron. The first time you host each one, its benefit lasts for the rest of the game."],
		["outpost","treaty","Invite your neighbours","Gain an ally by treaty or victory. Return for trade or a friendly match. Keep a staffed post in reach while the guests walk to the pavilion. Wait for them to get home before the next fair."]
	],
	[
		["harbour","anchor","Build a harbour","Harbours stand only on the points marked with an anchor. Choose Plots to see them. A harbour is a storehouse too. It holds the land around it without any guards."],
		["yard","board","Launch a ship","Build a shipyard near the sea and choose Ships. Ten planks and ten steps make one. The ship finds its own way to a harbour that needs it."],
		["skylark","compass","Found a colony","Choose Expedition at the harbour. A ship loads planks, stone and a building crew. Pick a course on its card, then found the colony. Ships carry goods between coasts without a road."]
	]
]
const VOYAGES := [
	["light","book","The Lantern Route","Choose Campaign at the main menu. Each of the five islands hides an old stone gate. Raise guardhouses toward it. Once it stands inside your border it wakes and the next chapter opens. The letters ask for more along the way, but only the gate decides."],
	["yard","barter","Keep your place","V opens the captain’s log in a chapter. Use its buttons to choose a site, inspect a workshop or visit Council. When you finish you can stay or open the route map. Replays keep your best time."],
	["hall","chart","Design an island","Choose a village, a bare shore or a race. Click the seed to type a number. Use the same landscape, size, seed and resources to revisit an island. Starting stock changes the Hall. Continue opens your last autosave."]
]
const SHORTCUTS := [
	["Pan","Drag, arrows or WASD"],["Zoom","Pinch, wheel or + / −"],["Find the Hall","H"],["Island chart","M, then Z to zoom"],
	["Pause or resume","P"],["Site map","Space"],["Build or turn","B then R or Shift + R"],["Repeat a building","Shift + click"],
	["Road or flag","R or F"],["Remove","X"],["Traffic or building info","T or I"],["Ledger or reports","L or Y"],["Charter","C"],
	["Council","E"],["Handbook","? or F1"],["Quick save","⌘ S or F5"],["Hide controls","F10"],
	["Full screen","F11"],["Cancel","Esc or right-click"],["Captain’s log","V in a chapter"]
]

static func links(game, page: int) -> Array:
	if game.front:
		if page in [0,21]:
			return [["home","Main menu","menu"],["book","Campaign","campaign"]]
		return [["home","Main menu","menu"],["chart","Free play","new"]]
	match page:
		0:
			if game.watching:
				return [["home","Back to my island","visit"],["chart","Island ledger","ledger"]]
			if game.sim.s.has("campaign"):
				return [["book","Captain’s log","logbook"],["chart","Island charter","charter"]]
			var next: String = game.sim.next_kind()
			return [["book","Island charter","charter"],["home",Book.NAMES[next],"track"] if next else ["cloth","The Long Crossing","crossing"]]
		1: return [["mule","Train a donkey","chain/mule"],["chart","Island ledger","ledger"]]
		2: return [["bread","Bake bread","chain/bread"],["ration","Pack provisions","chain/ration"]]
		3: return [["ale","Brew ale","chain/ale"],["leather","Tan hides","chain/leather"]]
		4: return [["kit/hammer","Make tools","equipment"],["coin","Mint coins","chain/coin"]]
		5,6:
			if game.watching:
				return [["home","Back to my island","visit"]]
			return [["shield","Guardhouse","choose/post"],["chest","Open Council","council"]]
		7: return [["cloth","Weave cloth","chain/cloth"],["chart","Island ledger","ledger"]]
		8: return [["meal","Cook a meal","chain/meal"],["cider","Press cider","chain/cider"]]
		9:
			if game.watching:
				return [["home","Back to my island","visit"]]
			return [["mule","Train a donkey","chain/mule"],["caravan","Open Council","council"]]
		10:
			if game.watching:
				return [["home","Back to my island","visit"]]
			return [["sapling","Forester’s hut","choose/forester"],["tracks","Hunter’s hut","choose/hunter"]]
		11: return [["furniture","Make furniture","chain/furniture"],["glass","Blow glass","chain/glass"]]
		12: return [["ration","Pack provisions","chain/ration"],["oil","Press oil","chain/oil"]]
		13:
			if game.watching:
				return [["home","Back to my island","visit"]]
			return [["scales","Trading house","choose/factor"],["chest","Storehouse","choose/store"]]
		14: return [["person","Residents","census"],["kit/hammer","Equipment","equipment"]]
		15: return [["paper","Make paper","chain/paper"],["books","Bind books","chain/books"]]
		16: return [["clothes","Sew coats","chain/clothes"],["pennant","Sew pennants","chain/pennant"]]
		17: return [["compass","Make compasses","chain/compass"],["charts","Draw charts","chain/charts"]]
		18:
			if game.watching:
				return [["home","Back to my island","visit"],["pastry","Bake tarts","chain/pastry"]]
			var site: int=game.sim.s.get("fair",{}).get("site",game.sim.of_kind("pavilion"))
			var visit:="inspect/"+str(site) if site>=0 else "choose/pavilion"
			return [["host","Find pavilion" if site>=0 else "Build pavilion",visit],["pastry","Bake tarts","chain/pastry"]]
		19: return [["boat","Shipyard","choose/yard"],["anchor","Harbour","choose/harbour"]]
		20: return [["book","Island charter","charter"],["home","Free play…","new"]]
		21: return [["book","Captain’s log","logbook"] if game.sim.s.has("campaign") else ["book","Island menu","menu"],["chart","Free play…","new"]]
		_: return [["person","Sound and captions","audio"],["book","Island menu","menu"]]

static func opening(game) -> Array:
	if game.front:
		return ["light","book","Your first voyage","Choose Campaign for five islands, each with a letter and an old gate to find. In First Light, choose Plan sawmill, place it near the woodcutters and link its flag with R. Or go to Free play to choose your own island."]
	if game.watching:
		return ["hall","chart","Visiting Gullhaven","Inspect workshops and track deliveries here. Pick a good to see what your rival has in stock. Both islands keep running while you visit. Return to your island before placing buildings."]
	if game.sim.s.has("campaign"):
		var s: Dictionary = game.sim.s
		var c: Dictionary = game.Sim.Lanterns.PORTS[s.campaign.port]
		var i: int = game.Sim.Lanterns.outstanding(s)
		if s.campaign.done<0 and (i<0 or game.Logbook.Gate.found(s)):
			return ["post","chart",game.Logbook.quest(game.sim).title,"The gate lies in the %s. Raise guardhouses toward it, one beyond the other. Once it stands inside your border the chapter is won. Press V to open the captain’s log."%game.Sim.Landmarks.direction(s.campaign.gate).to_lower()]
		if s.campaign.done>0:
			return ["yard","book","The reply","Open the captain’s log with V and read the reply. You can keep playing after a chapter is done. To return to the route, choose Next chapter or use the island menu."]
		return [c.sign,c.goals[i][3],c.title,c.goals[i][5]+" Press V to open the captain’s log."]
	if game.sim.s.ribbon:
		return ["yard","cloth","Beyond the charter","Your lighthouse is lit. Use The Long Crossing for a shipbuilding challenge or follow a rumour in Council. Neither changes your charter result."]
	if not game.sim.s.chapter and game.sim.of_kind("lodge")<0:
		return ["lodge","log","Start from bare ground","Place free woodcutters near trees. Connect their flag to the Hall’s flag with R. Build stonecutters near rock, then add a forester and a sawmill. Your first crew lives in the Hall."]
	if game.sim.s.chapter == 0 and game.sim.of_kind("saw") < 0:
		return LESSONS[0][0]
	var next: String = game.sim.next_kind()
	return [next,"book","Your next step",game.sim.current_hint()+" Select "+Book.NAMES[next]+" below to find the building or choose a site. Green dots mark valid plots."]

static func draw(on) -> void:
	var game = on.game
	var page: int = game.topic
	var town = game.shown()
	var culture: int = town.s.culture
	var panel := Rect2(on.size/2-Vector2(566,406),Vector2(1132,812))
	var x := panel.position.x
	var y := panel.position.y
	on.window(panel,"Island handbook")
	on.write("Press the arrow keys to browse." if game.front else "The clock stops while you read.",panel.end.x-416,y+39,15,on.FAINT,on.normal,on.R,335)
	var gap := floorf((panel.size.y-105)/TOPICS.size())
	for i in TOPICS.size():
		var tab := Rect2(x+24,y+84+i*gap,220,gap-3)
		var active := page == i
		var hot: bool = on.register(tab,"topic/%d" % i)
		on.plate(tab,on.GOLD if active else on.BRASS if hot else on.LINE)
		on.plate(tab.grow(-1),on.JADE if active else on.OCEAN if hot else on.DEEP)
		Pen.icon(on,TOPICS[i][0],tab.position+Vector2(26,tab.size.y*.5),minf(28,tab.size.y-4))
		on.write(TOPICS[i][1],tab.position.x+54,floorf(tab.get_center().y)+6,17,on.GOLD if active else on.IVORY,on.heavy)
	var a := x+272
	on.write(TOPICS[page][2],a,y+115,24,on.GOLD,on.display)
	on.write("%02d   /   %02d" % [page+1,TOPICS.size()],panel.end.x-151,y+113,16,on.MINT,on.heavy,on.R,118)
	if page < LESSONS.size():
		for i in 3:
			var entry: Array = opening(game) if page==0 and i==0 else LESSONS[page][i]
			spread(on,Vector2(a,y+146+i*186),culture,entry)
	elif page == LESSONS.size():
		peoples(on,Vector2(a,y+146),culture)
	elif page==21:
		for i in 3:
			spread(on,Vector2(a,y+146+i*186),culture,VOYAGES[i])
	else:
		shortcuts(on,Vector2(a,y+149))
	var foot := panel.end.y-84
	on.draw_line(Vector2(a,foot-22),Vector2(panel.end.x-26,foot-22),on.LINE)
	var buttons := links(game,page)
	for i in buttons.size():
		var button: Array = buttons[i]
		on.button(Rect2(a+i*216,foot,206,48),button[1],button[2],false,"",button[0],16)
	on.button(Rect2(panel.end.x-296,foot,129,48),"‹   Previous","topic/%d" % posmod(page-1,TOPICS.size()),false,"Previous chapter   ·   Left arrow")
	on.button(Rect2(panel.end.x-157,foot,129,48),"Next   ›","topic/%d" % posmod(page+1,TOPICS.size()),false,"Next chapter   ·   Right arrow")

static func spread(on, p: Vector2, culture: int, entry: Array) -> void:
	on.plate(Rect2(p,Vector2(830,173)),on.OCEAN)
	var kind: String = entry[0]
	on.plate(Rect2(p+Vector2(7,7),Vector2(163,159)),on.DEEP)
	Pen.miniature(on,kind,culture,Rect2(p+Vector2(10,11),Vector2(151,151)),1.4)
	var seal := p+Vector2(143,138)
	on.draw_circle(seal,21,on.INK)
	on.draw_arc(seal,21,0,TAU,32,on.BRASS,1.5,true)
	Pen.icon(on,entry[1],seal,31)
	on.write(entry[2],p.x+191,p.y+42,20,on.GOLD,on.heavy)
	on.lines(entry[3],p.x+191,p.y+75,613,18,on.IVORY,25)

static func peoples(on, p: Vector2, home: int) -> void:
	# Every community shares the page that once held four rows of 139.
	var pitch := 556.0/Peoples.NAMES.size()
	var h := pitch-10
	for i in Peoples.NAMES.size():
		var a := p+Vector2(0,i*pitch)
		on.plate(Rect2(a,Vector2(830,h)),on.JADE if i==home else on.OCEAN)
		Pen.miniature(on,"hall",i,Rect2(a+Vector2(7,4),Vector2(h+12,h-8)))
		Pen.person(on,i,6,0,Pen.Pose.GREET,3,a+Vector2(124,h-6),1.5)
		on.write(Peoples.NAMES[i],a.x+158,a.y+h*.36,21,on.GOLD,on.display)
		on.write(Peoples.HERITAGE[i],a.x+352,a.y+h*.36-1,16,on.FAINT,on.heavy)
		on.write(Peoples.DESCRIPTIONS[i],a.x+158,a.y+h*.36+30,17,on.IVORY)
		on.write("25% faster",a.x+698,a.y+h*.36+30,16,on.MINT,on.heavy)
		if i==home:
			on.write("Here",a.x+698,a.y+h*.36-1,16,on.GOLD,on.heavy)

static func shortcuts(on, p: Vector2) -> void:
	for i in SHORTCUTS.size():
		var a := p+Vector2(420*floori(i/10.0),i%10*49)
		on.plate(Rect2(a,Vector2(410,44)),on.OCEAN)
		on.write(SHORTCUTS[i][0],a.x+15,a.y+28,16,on.FAINT)
		on.write(SHORTCUTS[i][1],a.x+165,a.y+28,16,on.IVORY,on.heavy,on.R,229)
	on.write("Turn the island with Q or Shift + Q. J shows crew, K traces supplies and N lists residents.",p.x,p.y+522,17,on.MINT,on.heavy)
