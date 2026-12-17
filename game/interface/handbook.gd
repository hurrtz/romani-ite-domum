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
	["shell","Ships & trade","From fishing hut to shipyard"],
	["meal","Harvest","From clay to a banquet"],
	["caravan","Allied villages","Visit an ally again"],
	["tracks","Woodland","From the forest to the village"],
	["furniture","Building a town","Room for three families"],
	["oil","Preserving food","Stores for a long journey"],
	["scales","Merchant orders","Supplying the hinterland"],
	["treaty","Four peoples","People of the four shores"],
	["shell","New voyages","Campaign and free play"],
	["book","Controls","Around the island"]
]
const LESSONS := [
	[
		["saw","board","Find a site for a sawmill","Click First planks. Choose a green dot near your woodcutters. Press R to turn the entrance toward a road. With Auto road on, the crew can bring two logs and a stone."],
		["lodge","log","Watch the work","Click a building and choose Watch up close. Follow the woodcutter to a tree, then watch the sawyer turn that log into two planks. Press H to find the Hall again."],
		["light","shell","Light the coast","Click the current goal whenever you want the next workshop. Press C for the full charter. Your town keeps growing after you finish, even in a race."]
	],
	[
		["hall","road","Plan the handoffs","Press R and click two plots. Right-click to finish. Add a flag with F to split a long stretch. A flag holds eight goods. Carriers take the last load straight to the door."],
		["house","person","Find a delay","Press T to see busy roads in orange. Click a flag to assign one to three carriers. Auto sends idle carriers home. Each cottage brings four residents."],
		["stable","mule","Put mules to work","Pave a plot early for two shells or let heavy traffic reinforce it. The first two mules come free. Train more at the stables. A team travels 24% faster and can carry two loads."]
	],
	[
		["mill","bread","Bake for the households","Place a wheat farm, a windmill and a bakery. Each household wants cured meat, fresh meat, fish or bread every 42 seconds. Fed households speed up deliveries across the island."],
		["pantry","ration","Pack for the frontier","Set an apiary beside trees. The smokehouse uses honey, fish and bread to pack three provisions. Reserve one pack for each guard who goes into battle."],
		["hall","chart","Track a missing delivery","At a waiting site, press K to trace supplies and follow a load. Choose a good on the top bar for all stock and orders. Open its production map to see every ingredient."]
	],
	[
		["brew","ale","Draw water and brew ale","A well supplies three buckets at a time. The brewery cooks grain and water into ale. When cattle farms and breweries compete for grain, add another wheat farm."],
		["tanner","leather","Dry the hides","Cattle farms take water and grain. The tannery soaks and stretches each hide into two pieces of leather. Supply the stables and barracks first or sell leather at the market."],
		["inn","honey","Feed a festival","Give the inn honey and ale. A feast speeds up workshops by 20% for 45 seconds. Pause the inn to save honey for provisions or ale for recruits."]
	],
	[
		["mine","ore","Feed the miners","Put an iron mine beside a rock outcrop. The miners take one loaf underground and return with two loads of ore. A charcoal kiln burns logs to supply the foundry."],
		["smith","tools","Make tools","Smelt ore with charcoal to make iron. The toolsmith fits two handles from one plank to make a pair of tools. Save some for the barracks and citadel."],
		["mint","coin","Pay for practice","Put a gold wash near rock and supply it with water and fish. The mint turns gold and charcoal into coins for training or trade. Use shells to buy supplies at the Hall."]
	],
	[
		["fort","shield","Send the first sentry","Connect a picket (1 guard), watch post (2), fort (4) or citadel (7) by road. Guards march from the Hall. The first arrival claims the green area. Extra guards expand it up to the gold marks."],
		["barracks","ale","Train a guard","Four guards start at the Hall. Each new household adds room for two. At the barracks, two trainers use bread, ale and leather to train one recruit. They go home. The new guard goes to the Hall."],
		["post","coin","Move a veteran","Open Staffing and ranks, then Change of watch. A reserve guard walks in before the veteran leaves. Paid practice awards one experience point per coin every 45 seconds. Four points earn a rank."]
	],
	[
		["cache","chest","Scout the island","Press E to check a bearing and ask for a suitable lookout site. Bring a rumoured place within a staffed border. A scout can recover a treasure for free. Wait for the relic to arrive home."],
		["outpost","treaty","Send an envoy","Choose a neighbouring town and inspect the gifts it wants. An agreement shares its craft specialties and brings a new guard home. You can unite all three neighbours peacefully."],
		["citadel","shield","Or challenge a neighbour","Leave a sentry at home. Send provisions with the others and win three rounds. Each winner earns a full rank, up to Captain. You still gain the town’s crafts. After a loss, retry or offer gifts."]
	],
	[
		["wharf","fish","Supply the trading quay","Leave room by the sea for a quay and lighthouse. The first ship wants bread and fish. For the third, set up a sheepfold and weavery. Three departures unlock the light."],
		["market","shell","Trade inland","The market pays shells for country goods and metalwork. Its contracts run separately from ships. Spend shells on roads or buy a missing ingredient in the ledger."],
		["yard","cloth","Launch the Skylark","After the light is lit, extend your border to a distant beach. Open The Long Crossing to plan a shipyard. Supply the keel, rigging and provisions for a reward of 60 shells."]
	],
	[
		["potter","pot","Fire the pots","Open Craft to find the clay pit and pottery. Each firing takes two blocks of clay and one load of charcoal from the kiln. Three pots come out. Both the cider press and the kitchen need them."],
		["cheese","cheese","Prepare the ingredients","Choose Harvest to put salt pans by the sea. Send grain and water to a dairy farm. The creamery needs two pails of milk and one salt to make two cheeses. Water an orchard for apples."],
		["kitchen","meal","Serve a banquet","Press two apples into cider. Cook cheese and apples for three meals. Open the inn and choose Banquet. Two meals and one cider speed up every workshop by 40% for a minute."]
	],
	[
		["outpost","treaty","Return to the village","After a treaty or a victory, press E and select that village. Keep a staffed post within reach. Send one party at a time. Recall is possible until the last supplies arrive."],
		["stable","caravan","Take the caravan","Choose Caravan and inspect the two requested goods. The party also needs a spare mule. It returns with the goods and shells. Every village has three rotating orders."],
		["fort","medal","Try a tug-of-war","Pack one provision per guard, plus a meal and a cider to share. Leave a sentry. Win three pulls to earn a medal and 2 XP per guard. After each of your first three wins the hosts send a stronger team."]
	],
	[
		["forester","sapling","Start a grove","Woodcutters leave stumps. Place a free forester’s hut within five plots. Foresters replant stumps on their own. Choose Plant a grove to mark empty meadows. Saplings take 32 seconds to mature."],
		["hunter","tracks","Read the tracks","Choose Hunter’s hut under Food. Tracks mark game within five plots. Hunters follow deer and hares. Once a hunter returns, the range rests for a little while before another animal appears."],
		["tanner","hide","Put both goods to use","A hare gives one cut of meat, a deer two. Both give one hide. A tannery needs hides and water. When a rack is full, build an Exchange under Village. Sell spare goods in pairs above your reserve at the Hall."]
	],
	[
		["joiner","furniture","Furnish the houses","Find the ironmonger under Metal. Iron and charcoal make three fittings. At the joinery, two planks and one fitting make two pieces of furniture."],
		["glassworks","glass","Glaze the windows","Build a sand pit on the coast under Harvest. Two loads of sand and one of charcoal make three panes at the glassworks. The glassblower waits for the glazier to arrive."],
		["terrace","person","Build a terrace","Under Village, a cottage houses four, a courtyard house ten and terraced homes twenty. The terrace needs four planks, five stone, two panes of glass and two pieces of furniture."]
	],
	[
		["curer","cured","Keep the catch","Place the salting house near a hunter and salt pans. Each cut of meat and one salt make three portions of cured meat. Households will ask for these first."],
		["oil","oil","Fill the jars","Find the olive grove and oil press under Harvest. Water the trees from a well. Press two loads of olives with one pot from the pottery for two jars of oil."],
		["quartermaster","ration","Supply the expedition","A cooper makes two barrels from two planks and one fitting. Send one barrel, two loaves, two portions of cured meat and one oil to a quartermaster for ten provision packs."]
	],
	[
		["factor","scales","Take an order","Choose Trading house under Guilds. Select one of six orders for shells. Repeat keeps it running. Changing the order returns unused cargo to the network. A nearby workshop can supply it directly."],
		["store","chest","Keep supplies nearby","Place a storehouse close to a busy workshop and choose a good. Up to eight units wait here. Nearby orders take the shortest route. Switch goods to send the previous stock back."],
		["saddler","harness","Outfit the mules","Supply the tannery and weavery. A saddler uses two leather and one cloth to make two harnesses. Each spare harness at the Hall gives one mule team an extra 15% speed."]
	]
]
const VOYAGES := [
	["light","book","The Lantern Route","Choose Campaign at the main menu. Pick First Light to learn the charter. Later letters ask for new forests, supplies for winter, an ally and a festival. Bring all four shores together in the final chapter."],
	["yard","shell","Keep your place","V opens the captain’s log in a chapter. Use its buttons to choose a site, inspect a workshop or visit Council. When you finish you can stay or open the route map. Replays keep your best time."],
	["hall","chart","Design an island","Choose a village, a bare shore or a race. Click the seed to type a number. Use the same landscape, size, seed and resources to revisit an island. Starting stock changes the Hall. Continue opens your last autosave."]
]
const SHORTCUTS := [
	["Pan","Drag, arrows or WASD"],["Zoom","Pinch, wheel or + / −"],["Find the Hall","H"],["Island chart","M"],
	["Pause or resume","Space"],["Speed","1, 2 or 4"],["Build or turn","B then R or Shift + R"],["Repeat a building","Shift + click"],
	["Road or flag","R or F"],["Remove","X"],["Traffic","T"],["Island ledger","L"],["Charter","C"],
	["Council","E"],["Handbook","? or F1"],["Quick save","⌘ S or F5"],["Hide controls","F10"],
	["Full screen","F11"],["Cancel","Esc or right-click"],["Captain’s log","V in a chapter"]
]

static func links(game, page: int) -> Array:
	if game.front:
		if page in [0,15]:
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
		1: return [["mule","Train a mule","chain/mule"],["chart","Island ledger","ledger"]]
		2: return [["bread","Bake bread","chain/bread"],["ration","Pack provisions","chain/ration"]]
		3: return [["ale","Brew ale","chain/ale"],["leather","Tan hides","chain/leather"]]
		4: return [["tools","Make tools","chain/tools"],["coin","Mint coins","chain/coin"]]
		5,6:
			if game.watching:
				return [["home","Back to my island","visit"]]
			return [["shield","Watch post","choose/post"],["chest","Open Council","council"]]
		7: return [["cloth","Weave cloth","chain/cloth"],["chart","Island ledger","ledger"]]
		8: return [["meal","Cook a meal","chain/meal"],["cider","Press cider","chain/cider"]]
		9:
			if game.watching:
				return [["home","Back to my island","visit"]]
			return [["mule","Train a mule","chain/mule"],["caravan","Open Council","council"]]
		10:
			if game.watching:
				return [["home","Back to my island","visit"]]
			return [["sapling","Forester’s hut","choose/forester"],["tracks","Hunter’s hut","choose/hunter"]]
		11: return [["furniture","Make furniture","chain/furniture"],["glass","Blow glass","chain/glass"]]
		12: return [["cured","Cure meat","chain/cured"],["oil","Press oil","chain/oil"]]
		13:
			if game.watching:
				return [["home","Back to my island","visit"]]
			return [["scales","Trading house","choose/factor"],["chest","Storehouse","choose/store"]]
		14: return [["book","Island charter","charter"],["home","Free play…","new"]]
		15: return [["book","Captain’s log","logbook"] if game.sim.s.has("campaign") else ["book","Island menu","menu"],["chart","Free play…","new"]]
		_: return [["person","Sound and voices","audio"],["book","Island menu","menu"]]

static func opening(game) -> Array:
	if game.front:
		return ["light","book","Your first voyage","Choose Campaign for five islands with letters and objectives. In First Light, click Plan sawmill and choose a green dot near your woodcutters. Or go to Free play to choose your own island."]
	if game.watching:
		return ["hall","chart","Visiting Gullhaven","Inspect workshops and follow carriers here. Pick a good to see what your rival has in stock. Both islands keep running while you visit. Return to your island before placing buildings."]
	if game.sim.s.has("campaign"):
		var s: Dictionary = game.sim.s
		var c: Dictionary = game.Sim.Lanterns.PORTS[s.campaign.port]
		var i: int = game.Sim.Lanterns.outstanding(s)
		if i<0:
			return ["yard","book","The reply","Open the captain’s log with V and read the reply. You can keep playing after a chapter is done. To return to the route, choose Next chapter or use the island menu."]
		return [c.sign,c.goals[i][3],c.title,c.goals[i][5]+" Press V to open the captain’s log."]
	if game.sim.s.ribbon:
		return ["yard","cloth","Beyond the charter","Your lighthouse is lit. Use The Long Crossing for a shipbuilding challenge or follow a rumour in Council. Neither changes your charter result."]
	if game.sim.s.mode == "shore" and not game.sim.s.chapter:
		return ["lodge","log","Start from bare ground","Click First planks for a suggested building. Place free woodcutters near trees, then stonecutters near rock. Add a free forester to replant the stumps. Build a sawmill to turn logs into planks."]
	if game.sim.s.chapter == 0 and game.sim.of_kind("saw") < 0:
		return LESSONS[0][0]
	var next: String = game.sim.next_kind()
	return [next,"book","Your next step",game.sim.current_hint()+" Select "+Book.NAMES[next]+" below to find the building or choose a site. Green dots mark valid plots."]

static func draw(on) -> void:
	var game = on.game
	var page: int = game.topic
	var town = game.shown()
	var culture: int = town.s.culture
	var panel := Rect2(on.size/2-Vector2(566,370),Vector2(1132,740))
	var x := panel.position.x
	var y := panel.position.y
	on.window(panel,"Island handbook")
	on.write("Press the arrow keys to browse." if game.front else "The clock stops while you read.",panel.end.x-416,y+39,15,on.FAINT,on.normal,on.R,335)
	var gap := floorf(634.0/TOPICS.size())
	for i in TOPICS.size():
		var tab := Rect2(x+24,y+84+i*gap,220,gap-5)
		var active := page == i
		var hot: bool = on.register(tab,"topic/%d" % i)
		on.plate(tab,on.GOLD if active else on.BRASS if hot else on.LINE)
		on.plate(tab.grow(-1),on.JADE if active else on.OCEAN if hot else on.DEEP)
		Pen.icon(on,TOPICS[i][0],tab.position+Vector2(26,tab.size.y*.5),minf(28,tab.size.y-6))
		on.write(TOPICS[i][1],tab.position.x+54,tab.get_center().y+6,17,on.GOLD if active else on.IVORY,on.heavy)
	var a := x+272
	on.write(TOPICS[page][2],a,y+115,24,on.GOLD,on.display)
	on.write("%02d   /   %02d" % [page+1,TOPICS.size()],panel.end.x-151,y+113,16,on.MINT,on.heavy,on.R,118)
	if page < LESSONS.size():
		for i in 3:
			var entry: Array = opening(game) if page==0 and i==0 else LESSONS[page][i]
			spread(on,Vector2(a,y+136+i*165),culture,entry)
	elif page == LESSONS.size():
		peoples(on,Vector2(a,y+136),culture)
	elif page==15:
		for i in 3:
			spread(on,Vector2(a,y+136+i*165),culture,VOYAGES[i])
	else:
		shortcuts(on,Vector2(a,y+137))
	var foot := y+657
	on.draw_line(Vector2(a,foot-22),Vector2(panel.end.x-26,foot-22),on.LINE)
	var buttons := links(game,page)
	for i in buttons.size():
		var button: Array = buttons[i]
		on.button(Rect2(a+i*216,foot,206,48),button[1],button[2],false,"",button[0],16)
	on.button(Rect2(panel.end.x-296,foot,129,48),"‹   Previous","topic/%d" % posmod(page-1,TOPICS.size()),false,"Previous chapter   ·   Left arrow")
	on.button(Rect2(panel.end.x-157,foot,129,48),"Next   ›","topic/%d" % posmod(page+1,TOPICS.size()),false,"Next chapter   ·   Right arrow")

static func spread(on, p: Vector2, culture: int, entry: Array) -> void:
	on.plate(Rect2(p,Vector2(830,153)),on.OCEAN)
	var kind: String = entry[0]
	on.plate(Rect2(p+Vector2(7,7),Vector2(163,139)),on.DEEP)
	Pen.miniature(on,kind,culture,Rect2(p+Vector2(10,11),Vector2(151,131)),1.28)
	var seal := p+Vector2(143,118)
	on.draw_circle(seal,21,on.INK)
	on.draw_arc(seal,21,0,TAU,32,on.BRASS,1.5,true)
	Pen.icon(on,entry[1],seal,31)
	on.write(entry[2],p.x+191,p.y+37,19,on.GOLD,on.heavy)
	on.lines(entry[3],p.x+191,p.y+65,613,17,on.IVORY,24)

static func peoples(on, p: Vector2, home: int) -> void:
	for i in Peoples.NAMES.size():
		var a := p+Vector2(0,i*123)
		on.plate(Rect2(a,Vector2(830,112)),on.JADE if i==home else on.OCEAN)
		Pen.miniature(on,"hall",i,Rect2(a+Vector2(7,4),Vector2(116,104)))
		Pen.person(on,i,6,0,Pen.Pose.GREET,3,a+Vector2(119,96),1.75)
		on.write(Peoples.NAMES[i],a.x+158,a.y+36,21,on.GOLD,on.display)
		on.write(Peoples.HERITAGE[i],a.x+352,a.y+35,16,on.FAINT,on.heavy)
		on.write(Peoples.DESCRIPTIONS[i],a.x+158,a.y+68,17,on.IVORY)
		on.write("25% faster",a.x+698,a.y+68,16,on.MINT,on.heavy)
		if i==home:
			on.write("Here",a.x+698,a.y+35,16,on.GOLD,on.heavy)

static func shortcuts(on, p: Vector2) -> void:
	for i in SHORTCUTS.size():
		var a := p+Vector2(420*floori(i/10.0),i%10*43)
		on.plate(Rect2(a,Vector2(410,38)),on.OCEAN)
		on.write(SHORTCUTS[i][0],a.x+15,a.y+25,16,on.FAINT)
		on.write(SHORTCUTS[i][1],a.x+165,a.y+25,16,on.IVORY,on.heavy,on.R,229)
	on.write("J shows the crew. K traces supplies. Esc closes panels. Autosave runs every minute.",p.x,p.y+461,17,on.MINT,on.heavy)
