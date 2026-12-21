extends RefCounted

# A port has a permanent position on the route. Use an ID for saves and
# unlocks, never the translated headline or the simulation's charter index.
const G = preload("grid.gd")
const Places = preload("landmarks.gd")
const NAME := "The Lantern Route"
const ROMAN := ["I","II","III","IV","V"]
const FESTIVAL := 2
const PORTS := [
	{
		"title":"First Light", "seed":144, "culture":0, "mode":"village",
		"settings":{"size":1,"resources":1,"supplies":1}, "sign":"light", "gift":{},
		"writer":"Livia, keeper of the light",
		"letter":"The winter fog took our trading ships past the bay three times. Last night the pilots left a lantern in my window. They want one big enough to see from the open sea.",
		"arrival":"You have nine buildings and 34 residents. Follow the charter to raise the light.",
		"ending":"The first ship to see the light rang its bell twice. A boat from Juniper Reach answered. Her crew brought us a letter sealed with pine resin.",
		"keepsake":"Keeper’s lantern",
		"goals":[
			["charter",1,"Saw six planks","board","track","Build a sawmill near the woodcutters and leave room for their path to the trees."],
			["charter",3,"Bake six loaves and house three families","bread","track","Put up a windmill and a bakery. Make six loaves and house two families beyond the first cottage."],
			["charter",6,"Supply three trading ships","cloth","track","Build a quay on the coast. Add a sheepfold and a loom to make cloth for the ships."],
			["charter",7,"Light the headland","barter","track","Choose another free stretch of coast for the lighthouse. The light comes on when the last crew finishes."]
		]
	},
	{
		"title":"Winter Stores", "seed":960, "culture":2, "mode":"shore",
		"settings":{"landscape":1,"size":0,"resources":2,"supplies":1}, "sign":"hunter", "gift":{},
		"writer":"Edda, forester at Juniper Reach",
		"letter":"I marked the stumps where my grandfather cut the first jetty. If our children are to rebuild it, we must plant today. And before the crossings freeze, our neighbours need food and dry boots.",
		"arrival":"A founding home, the Hall, three logs and two loaves. The forester and woodcutters need no materials.",
		"ending":"The salting shed smells of the sea. The last sapling is in. Our boots are bound for Ember Bank, where the old road has fallen silent.",
		"keepsake":"Juniper sprig",
		"goals":[
			["board",6,"Saw planks","board","track","Begin with woodcutters, stonecutters and a forester near the timber. Build a sawmill once the stone starts coming in."],
			["plant",5,"Plant saplings","sapling","forester","A forester plants saplings on free ground. Choose Plant a grove at the hut to mark extra plots."],
			["meat",5,"Bring meat home","meat","hunter","Place a hunter’s hut within reach of game. Each return supplies meat and one hide."],
			["leather",4,"Tan the hides","leather","tanner","Dig a well and build a tannery. Each batch turns a hide and a bucket of water into two pieces of leather."],
			["cured",6,"Salt meat for the crossing","cured","curer","Build salt pans on a free stretch of coast. A salting house packs three portions from one salt and one meat."]
		]
	},
	{
		"title":"A Shared Road", "seed":1145, "culture":1, "mode":"village",
		"settings":{"landscape":2,"size":1,"resources":1,"supplies":1}, "sign":"fort",
		"gift":{"iron":2,"ale":3,"cloth":2,"pot":2},
		"writer":"Binta, envoy of Ember Bank",
		"letter":"We have a pot from Skeld, a matching one from the last caravan and nobody left who remembers the road. Look for an old cache. If you find the village too, give them a reason to visit us again.",
		"arrival":"A milling district, three households and an envoy’s cargo. The Hall has gifts for Skeld and two pots.",
		"ending":"We lit the first lamp on the road and waited. Across the valley a second one appeared. By morning, word had reached the glassblowers at Willow Cove.",
		"keepsake":"Envoy’s seal",
		"goals":[
			["cache",1,"Recover a lost cache","chest","council","Follow a cache rumour in Council. Build the suggested post. Once the cache is visible, send a carrier from the Hall to bring it home."],
			["join",1,"Welcome a neighbour","treaty","council","Find Skeld through Council. A staffed post can send the gifts in your Hall. Any settlement can join by agreement or victory."],
			["visit",1,"Trade or win friendly games","caravan","council","Revisit a joined village. Skeld wants salt and pots. Use the stables for a mule. Or send a team to win games and bring back a medal."]
		]
	},
	{
		"title":"Lantern Fair", "seed":2132, "culture":3, "mode":"village",
		"settings":{"landscape":3,"size":2,"resources":1,"supplies":2}, "sign":"glassworks",
		"gift":{"salt":2,"pot":2},
		"writer":"Mei, glassblower at Willow Cove",
		"letter":"Every family in the valley sent us a clay lamp. One gust and they all went dark. Fit each with glass, press oil for the wicks and lay the long tables. This time the lights must last until dawn.",
		"arrival":"Kiln, clay, orchard and dairy already working. The Hall holds cloth, salt and two pots.",
		"ending":"As the last guest left, a pilot held her lantern high. Four colours shone through the glass. She took one lamp for each shore of the strait.",
		"keepsake":"Festival glass",
		"goals":[
			["glass",3,"Blow glass","glass","glassworks","Dig sand on the coast. The glassworks needs two sand and one charcoal. There is a kiln in the village."],
			["oil",4,"Press lamp oil","oil","oil","Build a pottery for jars. The olive grove takes water. Press the harvest with a jar to make oil."],
			["fair",1,"Fill the Lantern festival order","scales","factor","Build a trading house. Open its orders and send three oil and two glass for the Lantern festival."],
			["banquet",1,"Serve a banquet","meal","inn","At the inn, choose Banquet. Supply two meals from the kitchen and cider from the fruit press. Trace the recipes in the ledger."]
		]
	},
	{
		"title":"The Open Strait", "seed":2151, "culture":-1, "mode":"village",
		"settings":{"landscape":4,"size":2,"resources":0,"supplies":2}, "sign":"yard",
		"gift":{"cured":6,"leather":4,"glass":3,"oil":4},
		"writer":"The pilots of Bell Haven",
		"letter":"There is one stretch of water left on our chart. No single crew knows all its reefs. Bring all four shores together and give their pilots a vessel strong enough for the open strait.",
		"arrival":"Choose any community. Start with food and cloth workshops, salted meat, leather, oil and glass.",
		"ending":"The Skylark crossed on the morning tide. On the way home she carried no pilot. The lanterns of all four shores showed her the way.",
		"keepsake":"Skylark pennant",
		"goals":[
			["charter",7,"Finish the charter","book","charter","Your workshops can supply the early milestones. Build a trading quay and reserve a second stretch of shoreline for the light."],
			["join",3,"Unite the four shores","treaty","council","Seek the three villages in Council. Move the watch or recruit at a barracks to reach each coast. Gifts and victories both count."],
			["ship",1,"Launch the Skylark","caravan","crossing","Finish the charter, extend your border to the outer coast and supply a shipyard. The Long Crossing can suggest a plot."]
		]
	}
]

const DISTRICT := [
	[-2,2,"saw"], [0,2,"mill"], [0,3,"oven"], [2,0,"well"],
	[0,-1,"house"], [2,2,"house"]
]
const FAIR := [[-2,0,"kiln"],[0,-2,"claypit"],[3,2,"dairy"],[-2,-1,"orchard"]]
const STRAIT := [[-2,0,"fold"],[0,-2,"loom"]]

static func culture(port: int, chosen: int) -> int:
	var fixed: int = PORTS[port].culture
	return fixed if fixed>=0 else clampi(chosen,0,Places.People.NAMES.size()-1)

static func start(town, port: int, chosen: int) -> void:
	var chapter: Dictionary = PORTS[port]
	town.begin(chapter.seed,chapter.mode,culture(port,chosen),chapter.settings,chapter.settings["size"]==2)
	var s: Dictionary = town.s
	s.campaign = {"port":port,"done":-1}
	if port==1:
		# Timbers of the old jetty. These are now vacant meadows,
		# waiting for the first forester to walk out and replant them.
		for cell in [G.at(-3,-1),G.at(-2,-3),G.at(2,4)]:
			assert(s.land[cell]=="tree")
			s.stumps[cell] = 0
			s.land[cell]=""
		town.refresh_land()
	if port<2:
		return
	var sites := []
	if port==3:
		sites.append_array(FAIR)
	elif port==4:
		sites.append_array(STRAIT)
	sites.append_array(DISTRICT)
	# An older district, raised by the player's own rules: each workshop
	# takes the nearest legal plot to its old address, with a road to it.
	# Its builders felled the trees beside it. The first groves stay. On
	# a crowded island the last of them may find no plot and is left out.
	# Large buildings first, while their surroundings are still open.
	var groves := G.FIRST_GROVES.map(func(p):return G.at(p.x,p.y))
	var ranked := []
	for i in sites.size():ranked.append([town.Blueprint.size_of(sites[i][2])*100-i,sites[i]])
	ranked.sort_custom(func(a,b):return a[0]>b[0])
	sites=ranked.map(func(pair):return pair[1])
	for entry in sites:
		var target := G.at(entry[0],entry[1])
		var order: Array = town.open_land.keys()
		order.sort_custom(func(a,b):return G.distance(a,target)<G.distance(b,target))
		var best := -1
		for cell in order:
			var felled := []
			for d in G.FAN:
				if s.land.get(cell+d)=="tree" and cell+d not in groves:felled.append(cell+d)
			for n in felled:s.land[n]=""
			town.refresh_land()
			if town.can_build(cell,entry[2],true)=="":
				best=cell
				break
			for n in felled:s.land[n]="tree"
		town.refresh_land()
		if best<0:continue
		assert(town.build(best,entry[2],true)=="")
		var facing: int = s.sites[best].facing
		# These workshops stand on existing, levelled foundations.
		town.put(best,entry[2],true,true,facing)
		town.reindex()
	var hold: Dictionary = s.sites[G.HOME].stock
	for good in chapter.gift:
		hold[good] = hold.get(good,0)+chapter.gift[good]
	town.Entrances.survey(s)
	town.Wildlife.start(s)
	town.reindex()
	for cell in s.sites:
		assert(town.connected(cell),str(G.offset(cell)))
	town.dispatch()

static func count(s: Dictionary, metric: String) -> int:
	match metric:
		"charter": return s.chapter
		"plant": return s.get("planted",0)
		"cache":
			var recovered := 0
			for e in s.landmarks.values():
				if e.id<Places.CULTURE and e.resolved>=0: recovered+=1
			return recovered
		"join": return Places.joined(s)
		"visit":
			var calls := 0
			for e in s.landmarks.values():
				calls += e.get("trades",0)+e.get("medals",0)
			return calls
		"fair": return s.get("commissions",{}).get(FESTIVAL,0)
		"banquet": return s.get("banquets",0)
		"ship": return int(s.has("launch_tick"))
	return s.made.get(metric,0)

static func outstanding(s: Dictionary) -> int:
	var goals: Array = PORTS[s.campaign.port].goals
	for index in goals.size():
		if count(s,goals[index][0])<goals[index][1]:
			return index
	return -1

static func update(s: Dictionary) -> void:
	if s.campaign.done<0 and outstanding(s)<0:
		s.campaign.done = s.tick

static func valid(s: Dictionary) -> bool:
	for field in ["planted","banquets"]:
		if s.has(field) and (not s[field] is int or s[field]<0):
			return false
	if not s.has("campaign"):
		return true
	var story = s.campaign
	if not story is Dictionary or not story.get("port") is int or story.port<0 or story.port>=PORTS.size():
		return false
	var c: Dictionary = PORTS[story.port]
	# Older voyages keep their original meadow and all its occupied plots.
	var settings: Dictionary = c.settings.duplicate()
	if not s.options.has("landscape"):
		settings.erase("landscape")
	if s.seed!=c.seed or s.get("mode")!=c.mode or s.options!=settings or s.culture!=culture(story.port,s.culture):
		return false
	if not story.get("done") is int or story.done < -1 or story.done==0 or story.done>s.tick:
		return false
	return (story.done>0)==(outstanding(s)<0)
