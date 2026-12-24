extends RefCounted

# A port has a permanent position on the route. Use an ID for saves and
# unlocks, never the translated headline or the simulation's charter index.
# As in Settlers II each island hides an old gate, and a chapter is won once
# its ground lies inside the player's border (gate.gd). The goals are what
# the letter asks for on the way: they guide a town and may stay undone.
# The gates stand further out from chapter to chapter: two rounds of
# guardhouses from the first Hall, then three, four, five and six.
# On another side, and about as far out, lies a buried find (cairn.gd). The
# hint is the last line of the letter, until the find is in the treasury.
const G = preload("grid.gd")
const Gate = preload("gate.gd")
const Cairn = preload("cairn.gd")
const Places = preload("landmarks.gd")
const NAME := "The Lantern Route"
const ROMAN := ["I","II","III","IV","V"]
const FESTIVAL := 2
const PORTS := [
	{
		"title":"First Light", "seed":144, "culture":0, "mode":"village",
		"settings":{"size":2,"resources":1,"supplies":1}, "gate":[-10,18], "cairn":[11,-17], "sign":"light", "gift":{},
		"writer":"Livia, keeper of the light",
		"letter":"The shepherds speak of a stone arch out in the hills, with our own letters cut into it: ROMANI ITE DOMVM. My grandmother saw it shine once. Settle the land around it, and perhaps it will show us the way home.",
		"hint":"The surveyors who laid out this coast buried their instrument in the east, under a cairn about as far out as the arch.",
		"arrival":"The first workshops stand around a well-stocked Hall. Raise a guardhouse at the edge of your land, and another beyond it, until the old gate lies inside your border.",
		"ending":"The arch filled with blue light at dusk. We stepped through with our lanterns, sure we would smell the harbour at home. Instead there was snow on the pines, and a forester who had waited a long time for somebody to come.",
		"keepsake":"Keeper’s lantern",
		"goals":[
			["charter",1,"Saw six planks","board","track","Build a sawmill near the woodcutters and leave room for their path to the trees."],
			["charter",3,"Bake six loaves and draw six buckets","bread","track","Put up a mill and a bakery for six loaves, and a well for six buckets of water."],
			["charter",6,"Supply three trading ships","cloth","track","Build a quay on the coast. Add a sheepfold and a loom to make cloth for the ships."],
			["charter",7,"Light the headland","barter","track","Choose another free stretch of coast for the lighthouse. The light comes on when the last crew finishes."]
		]
	},
	{
		"title":"Winter Stores", "seed":960, "culture":2, "mode":"shore",
		"settings":{"landscape":1,"size":2,"resources":2,"supplies":1,"seasons":true}, "gate":[2,-36], "cairn":[-4,34], "sign":"hunter", "gift":{},
		"writer":"Edda, forester at Juniper Reach",
		"letter":"So the gate at Aurelia woke at last. Ours has slept since my grandfather’s day. The way to it is long, and nobody crosses these woods hungry. Plant, hunt and fill the stores, and push your border out until the arch lies inside.",
		"hint":"My grandfather left his sunstone under a cairn in the south-west, before the winter he did not come home.",
		"arrival":"You land with the Hall alone. Its stores, tools and helpers will see the first workshops through. The gate stands a good way off, so gather supplies as you go.",
		"ending":"Frost ran off the stones as the gate lit up. Edda gave each of us a sprig of juniper for the road. On the other side the sand was still warm, and the old caravan track had fallen silent.",
		"keepsake":"Juniper sprig",
		"goals":[
			["board",6,"Saw planks","board","track","Begin with woodcutters, stonecutters and a forester near the timber. Build a sawmill once the stone starts coming in."],
			["plant",5,"Plant saplings","sapling","forester","A forester plants saplings on free ground around the hut. Leave some meadow open nearby."],
			["meat",5,"Bring meat home","meat","hunter","Place a hunter’s hut within reach of game. Each return supplies meat and one hide."],
			["leather",4,"Tan the hides","leather","tanner","Dig a well and build a tannery. Each batch turns a hide and a bucket of water into two pieces of leather."],
			["ration",12,"Pack for the crossing","ration","pantry","Build a smokehouse. It packs three provisions from a cut of meat, a loaf and a mug of ale. The Hall has enough bread and ale for the first journey."]
		]
	},
	{
		"title":"A Shared Road", "seed":1145, "culture":1, "mode":"village",
		"settings":{"landscape":2,"size":2,"resources":1,"supplies":1}, "gate":[45,47], "cairn":[-47,-8], "sign":"fort",
		"gift":{"iron":2,"ale":3,"cloth":2,"pot":2},
		"writer":"Binta, envoy of Ember Bank",
		"letter":"We have a pot from Skeld, a matching one from the last caravan and nobody left who remembers the road. It led past the gate, that much we know. Look for the old caches, win our neighbours over and follow it to the end.",
		"hint":"A gold trader’s scales lie under a cairn far in the west, where his last caravan turned back.",
		"arrival":"A milling district and an envoy’s cargo. The Hall has gifts for Skeld and two pots. A village that joins you holds land for you too.",
		"ending":"We lit a lamp on the road and waited. Then the arch behind it answered, brighter than any lamp. We walked through with the envoy’s seal in our hands and came out among the glassblowers of Willow Cove.",
		"keepsake":"Envoy’s seal",
		"goals":[
			["cache",1,"Recover a lost cache","chest","council","Push your border out with guardhouses until the chest comes into sight. Click it and send a carrier to bring it home."],
			["join",1,"Welcome a neighbour","treaty","council","Find a village with a guardhouse near its coast. Click it to send gifts from your Hall. Any village can join by gifts or by victory."],
			["visit",1,"Trade or win friendly games","caravan","council","Revisit a joined village. Skeld wants salt and pots. Use the stables for a donkey. Or send a team to win games and bring back a medal."]
		]
	},
	{
		"title":"Lantern Fair", "seed":2132, "culture":3, "mode":"village",
		"settings":{"landscape":3,"size":2,"resources":1,"supplies":2}, "gate":[-32,20], "cairn":[24,53], "sign":"glassworks",
		"gift":{"salt":2,"pot":2},
		"writer":"Mei, glassblower at Willow Cove",
		"letter":"Our gate stands beyond the far meadows. We mean to wake it at the fair, with a lamp from every family. Fit them with glass, press oil for the wicks, and bring your border to the arch before the lights burn down.",
		"hint":"Look in the south as well. My teacher laid a spoon of lodestone under a cairn there, and it has pointed that way ever since.",
		"arrival":"Kiln, clay, orchard and dairy already working. The Hall holds cloth, salt and two pots. Many guardhouses lie between you and the gate, so keep boards and stone coming.",
		"ending":"Four colours shone through the glass, and the gate took up every one of them. Mei pressed a lamp into our hands. “One gate is left,” she said. “The pilots believe it leads home.”",
		"keepsake":"Festival glass",
		"goals":[
			["glass",3,"Blow glass","glass","glassworks","Dig sand on the coast. The glassworks needs two sand and one coal. There is a kiln in the village."],
			["oil",4,"Press lamp oil","oil","oil","Build a pottery for jars. The olive grove takes water. Press the harvest with a jar to make oil."],
			["fair",1,"Fill the Lantern festival order","scales","factor","Build a trading house. Open its orders and send three oil and two glass for the Lantern festival."],
			["banquet",1,"Serve a banquet","meal","inn","At the inn, choose Banquet. Supply two meals from the kitchen and cider from the fruit press."]
		]
	},
	{
		"title":"The Open Strait", "seed":2151, "culture":-1, "mode":"village",
		"settings":{"landscape":4,"size":2,"resources":0,"supplies":2}, "gate":[-61,-43], "cairn":[15,48], "sign":"yard",
		"gift":{"meat":6,"leather":4,"glass":3,"oil":4},
		"writer":"The pilots of Bell Haven",
		"letter":"This is the last gate on our chart. No crew has ever reached it alone. Bring all four shores together, build a ship for those who want to stay, and open the way for everybody who wants to go home.",
		"hint":"The Torc Kindred buried a war horn in the south-west, under a cairn, so that nobody could call them to battle again.",
		"arrival":"Choose any community. Start with food and cloth workshops, meat, leather, oil and glass. The last gate is the farthest of all.",
		"ending":"The light held until the last of us had passed. We smelled the harbour before we saw it, and somebody rang the bell twice. Behind us the arch still shone, in case anyone else is looking for the way home.",
		"keepsake":"Skylark pennant",
		"goals":[
			["charter",7,"Finish the charter","book","charter","Your workshops can supply the early milestones. Build a trading quay and reserve a second stretch of shoreline for the light."],
			["join",3,"Unite the four shores","treaty","council","Three villages stand on the far coasts. Raise guardhouses to come within reach of each. Gifts and victories both count."],
			["ship",1,"Launch the Skylark","caravan","crossing","Finish the charter, extend your border to the outer coast and supply a shipyard. The Long Crossing can suggest a plot."]
		]
	}
]

const DISTRICT := [
	[-2,2,"saw"], [0,2,"mill"], [0,3,"oven"], [2,0,"well"]
]
const FAIR := [[-2,0,"kiln"],[0,-2,"claypit"],[3,2,"dairy"],[-2,-1,"orchard"]]
const STRAIT := [[-2,0,"fold"],[0,-2,"loom"]]

static func culture(port: int, chosen: int) -> int:
	var fixed: int = PORTS[port].culture
	return fixed if fixed>=0 else clampi(chosen,0,Places.People.NAMES.size()-1)

# `dug` leaves out a find that is in the treasury already.
static func start(town, port: int, chosen: int, dug:=false) -> void:
	var chapter: Dictionary = PORTS[port]
	town.begin(chapter.seed,chapter.mode,culture(port,chosen),chapter.settings)
	var s: Dictionary = town.s
	s.campaign = {"port":port,"done":-1,"gate":G.at(chapter.gate[0],chapter.gate[1]),"found":-1}
	Gate.raise(town,s.campaign.gate)
	if not dug:Cairn.raise(town,G.at(chapter.cairn[0],chapter.cairn[1]))
	if port==1:
		# Timbers of the old jetty. These are now vacant meadows,
		# waiting for the first forester to walk out and replant them.
		for cell in [G.at(-3,-1),G.at(-2,-3),G.at(2,4)]:
			assert(s.land[cell]=="tree")
			s.stumps[cell] = 0
			s.land[cell]=""
		town.refresh_land()
	if port<2:
		town.Harbours.start(s)
		town.Wildlife.start(s)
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
	town.Harbours.start(s)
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

# A chapter that was begun before its winter could bite goes on without.
static func settled(options:Dictionary,settings:Dictionary) -> bool:
	if options.has("seasons") or not settings.has("seasons"):return options==settings
	var older:=settings.duplicate()
	older.erase("seasons")
	return options==older

static func valid(s: Dictionary) -> bool:
	if not Gate.valid(s) or not Cairn.valid(s):return false
	for field in ["planted","banquets"]:
		if s.has(field) and (not s[field] is int or s[field]<0):
			return false
	if not s.has("campaign"):
		return true
	var story = s.campaign
	if not story is Dictionary or not story.get("port") is int or story.port<0 or story.port>=PORTS.size():
		return false
	var c: Dictionary = PORTS[story.port]
	if s.seed!=c.seed or s.get("mode")!=c.mode or not settled(s.options,c.settings) or s.culture!=culture(story.port,s.culture):
		return false
	if not story.get("done") is int or story.done < -1 or story.done==0 or story.done>s.tick:
		return false
	return story.done<0 or story.found>=0 and story.found<=story.done
