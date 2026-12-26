extends RefCounted

# What a town can find out in its academy (owner, 2026-12-24). Every town
# starts from nothing on every island. The campaign only opens options, and
# for good (storage/treasury.gd); opponents have the whole tree of their
# people open and study it like everybody. Every discovery costs more than
# the one before, so nobody gets through all of it.
const Calendar:=preload("calendar.gd")
const Book:=preload("catalog.gd")
const Options:=preload("island_options.gd")
const Plans:=preload("blueprints.gd")
const G:=preload("grid.gd")
const Peoples:=preload("communities.gd")

const KIND:="academy"
const MINES:=["mine","coalpit","granitepit","goldpit"]
# One subject for each chapter, then the people's own branch.
const SUBJECTS:=["Roads and building","Woods and sea","Mountain and fire","Fields and water","The watch"]
const OWN:=5
const COLUMNS:=6
# After them come the branches of the other peoples, each open while an
# academy they built stands in this town (owner, 2026-12-26).
const FOREIGN:=COLUMNS
const BRANCH:=5
# In the order in which the campaign opens them. Whatever a discovery needs
# stands before it, in its own subject or an earlier one.
const SHARED:=[["salvage","roadbed","saddles","switchbacks","hypocaust"],["nursery","reserve","season","canal","clinker"],
	["marks","rations","galleries","kilns","bellows"],
	["manure","channels","sourdough","hay","grafting"],["signals","train","forge","surgeon","honours"]]
const PEOPLES:=[["concrete","crane","walls","tortoise","paving"],["brick","sluices","manuscripts","quilted","caravan"],["turf","settlers","shields","furs","stockfish"],
	["paddies","granary","paper","hammers","crossbows"],["coppice","mead","warpaths","hillforts","raid"]]
const PAGES:={
	"salvage":{"name":"Salvage","with":"board","deed":"Pulling down a building gives back half its planks and stone."},
	"roadbed":{"name":"Roadbed","after":["salvage"],"with":"stone","deed":"Roads get wider and paved at 60% use instead of 80%."},
	"saddles":{"name":"Pack saddles","after":["roadbed"],"with":"harness","deed":"A donkey carries two loads instead of one."},
	"switchbacks":{"name":"Switchbacks","after":["roadbed"],"with":"stone","deed":"Slopes slow carriers only half as much."},
	"hypocaust":{"name":"Hypocaust","after":["salvage"],"with":"glass","deed":"A bathhouse reaches 12 points far instead of nine."},
	"nursery":{"name":"Tree nursery","with":"water","deed":"Foresters plant up to eight points away instead of six."},
	"reserve":{"name":"Game reserve","after":["nursery"],"with":"grain","deed":"Twice as many young animals grow up inside your border."},
	"season":{"name":"Closed season","after":["nursery"],"with":"fish","deed":"Fishing grounds near your fisheries slowly fill up again."},
	"canal":{"name":"Canal boats","after":["season"],"with":"board","deed":"A waterway can be nine links long instead of five."},
	"clinker":{"name":"Clinker hull","after":["canal"],"with":"fittings","deed":"Ships sail a quarter faster."},
	"marks":{"name":"Survey marks","with":"board","deed":"A geologist’s signs stay for good."},
	"rations":{"name":"Miners’ rations","after":["marks"],"with":"bread","deed":"One meal lasts a miner for two loads."},
	"galleries":{"name":"Deep galleries","after":["rations"],"with":"log","deed":"A mine that is worked out goes on at a quarter of its pace."},
	"kilns":{"name":"Tight kilns","after":["nursery"],"with":"clay","deed":"A charcoal kiln gets four loads of coal from a log instead of three."},
	"bellows":{"name":"Bellows","after":["kilns"],"with":"hide","deed":"A foundry smelts two loads of ore with one load of coal."},
	"manure":{"name":"Manure","with":"grain","deed":"Every fourth harvest brings a second sheaf of grain."},
	"channels":{"name":"Field channels","after":["manure"],"with":"stone","deed":"Farms work fields three points away instead of two."},
	"sourdough":{"name":"Sourdough","after":["channels"],"with":"bread","deed":"Every third sack of flour gives a second loaf."},
	"hay":{"name":"Hay meadows","after":["manure"],"with":"wool","deed":"Cattle farms and stables need half the grain."},
	"grafting":{"name":"Grafting","after":["manure","nursery"],"with":"clay","deed":"Orchards and olive groves need no water."},
	"signals":{"name":"Signal fires","with":"log","deed":"Garrisons see six points beyond the border instead of three."},
	"train":{"name":"Supply train","after":["signals","saddles"],"with":"ration","deed":"Garrisons join an attack from seven points further away."},
	"forge":{"name":"Shared forge","after":["train","bellows"],"with":"coal","deed":"A swordsmith and an armourer get two batches from one iron bar."},
	"surgeon":{"name":"Field surgeon","after":["signals"],"with":"cloth","deed":"Wounds heal twice as fast."},
	"honours":{"name":"Battle honours","after":["surgeon"],"with":"coin","deed":"Whoever wins a duel rises one rank."},
	"concrete":{"name":"Concrete","with":"stone","deed":"Large and special buildings need a third less stone."},
	"crane":{"name":"Tread crane","after":["concrete"],"with":"oil","deed":"Buildings go up a quarter faster."},
	"walls":{"name":"Camp walls","after":["concrete"],"with":"board","deed":"Every garrison has room for one more soldier."},
	"tortoise":{"name":"Tortoise","after":["walls"],"with":"buckler","deed":"The first blow that would hit a soldier in a duel glances off his shield."},
	"paving":{"name":"Ordered roads","with":"stone","deed":"A road can be paved for stone, without waiting for traffic."},
	"brick":{"name":"Mud brick","with":"clay","deed":"Small and medium buildings need one plank less."},
	"sluices":{"name":"Sluices","after":["brick"],"with":"log","deed":"The gold wash works without food."},
	"manuscripts":{"name":"House of manuscripts","after":["brick"],"with":"board","deed":"Every further discovery takes a quarter less time."},
	"quilted":{"name":"Quilted armour","with":"cloth","deed":"A recruit can wear cloth instead of mail."},
	"caravan":{"name":"Caravanserai","with":"harness","deed":"Trade with a village brings one more of each good."},
	"paddies":{"name":"Paddies","with":"grain","deed":"Farms also sow beside water and swamp."},
	"granary":{"name":"Ever-normal granary","after":["paddies"],"with":"pot","deed":"The exchange gives one more good for every pair."},
	"paper":{"name":"Paper","with":"log","deed":"Every further discovery needs no leather."},
	"hammers":{"name":"Trip hammers","with":"iron","deed":"A toolsmith makes two tools from one iron bar."},
	"crossbows":{"name":"Crossbows","after":["hammers"],"with":"iron","deed":"The first attacker at each of your gates arrives wounded."},
	"coppice":{"name":"Coppicing","with":"log","deed":"Trees near a woodcutter’s hut grow back from the stump."},
	"mead":{"name":"Mead","after":["coppice"],"with":"honey","deed":"Honey can take the place of ale."},
	"warpaths":{"name":"War paths","with":"boots","deed":"Soldiers march a quarter faster."},
	"hillforts":{"name":"Hill forts","after":["warpaths"],"with":"stone","deed":"Garrisons beside a mountain claim one point more."},
	"raid":{"name":"Cattle raid","after":["warpaths"],"with":"cattle","deed":"A garrison you take has two cattle in its yard."},
	"turf":{"name":"Turf walls","with":"board","deed":"Guardhouses and watchtowers need no stone."},
	"furs":{"name":"Furs","with":"hide","deed":"The cold does not slow anybody who works outdoors."},
	"stockfish":{"name":"Stockfish","after":["furs"],"with":"fish","deed":"The smokehouse takes fish as well as meat."},
	"settlers":{"name":"Settlers’ ships","after":["turf"],"with":"cloth","deed":"A new colony starts with twice the goods."},
	"shields":{"name":"Shield wall","after":["turf"],"with":"buckler","deed":"Two soldiers instead of one come to help against each attacker."}
}
const PARCHMENT:="leather"
const MINUTE:=int(60*Calendar.HZ/Calendar.REAL_SECONDS)
# The academy keeps so many loads of each kind at hand.
const SHELF:=4

# What the discoveries change.
const USE:=.6
const REACH:=12
const CRANE:=1.25
const GOODS:=["board","stone"]
const SPREAD:={"forester":["nursery",2],"farm":["channels",1]}
const FERRY:=9
const HULL:=1.25
const TURF:=["post","fort"]
# Whatever stands in for another good in a workshop: [the discovery, the
# good of the recipe, the other one].
const INSTEAD:={"pantry":[["stockfish","meat","fish"],["mead","ale","honey"]],"barracks":[["quilted","mail","cloth"],["mead","ale","honey"]],
	"quartermaster":[["mead","ale","honey"]]}
# What a workshop needs only for every second batch, and what it does not
# need any more. Miners eat whatever there is.
const SPARED:={"mine":["rations",""],"coalpit":["rations",""],"goldpit":["rations",""],"granitepit":["rations",""],"foundry":["bellows","coal"],
	"ranch":["hay","grain"],"stable":["hay","grain"],"smith":["hammers","iron"],
	"swordsmith":["forge","iron"],"armourer":["forge","iron"]}
const WITHOUT:={"pan":["sluices","fish"],"orchard":["grafting","water"],"olive":["grafting","water"]}
# One piece more: [the discovery, in every how many batches].
const MORE:={"kiln":["kilns",1],"farm":["manure",4],"oven":["sourdough",3]}
const LEARNED:=.75
# How far garrisons see beyond the border, how much further away they join an
# attack, and what a march takes on war paths.
const BEYOND:=[3,6]
const TRAIN:=7
const SWIFT:=.8

static func on(s:Dictionary) -> bool:
	return s.has("research")

# Nobody needs an academy on an island where nobody studies.
static func idle(s:Dictionary,kind:String) -> bool:
	return kind==KIND and not on(s)

static func has(s:Dictionary,id:String) -> bool:
	return s.has("research") and id in s.research.made

# Before the first tick. `open` says how many options the campaign has opened
# in each column; without it all of them are.
static func bring(town,open:=[]) -> void:
	var s:Dictionary=town.s
	if Options.pick(s.get("options",{}),"research"):return
	s.research={"made":[]}
	if open:s.research.open=open.duplicate()
	if s.has("campaign"):s.research.told=earned(town)

# ---- The tree ------------------------------------------------------------

static func column(culture:int,c:int) -> Array:
	if c>=FOREIGN:return PEOPLES[c-FOREIGN]
	return PEOPLES[culture] if c==OWN else SHARED[c]

# The columns this town can look into: the tree of its people, and the branch
# of every other people whose academy it holds or something of which it knows.
static func columns(s:Dictionary) -> Array:
	var list:=range(COLUMNS)
	for people in PEOPLES.size():
		if people!=s.culture and (taught(s,people) or PEOPLES[people].any(func(id):return id in s.research.made)):list.append(FOREIGN+people)
	return list

static func taught(s:Dictionary,people:int) -> bool:
	return s.sites.values().any(func(b):return b.kind==KIND and b.ready and not b.closing and b.get("origin",s.culture)==people)

# Whose branch a discovery belongs to, or -1 for all that every people knows.
static func school(id:String) -> int:
	for people in PEOPLES.size():
		if id in PEOPLES[people]:return people
	return -1

static func tree(culture:int) -> Array:
	return range(COLUMNS).map(func(c):return column(culture,c))

static func size(culture:int) -> int:
	return tree(culture).reduce(func(sum,ids):return sum+ids.size(),0)

static func title(culture:int,c:int) -> String:
	if c>=FOREIGN:culture=c-FOREIGN
	return ["Aurelia’s own","The League’s own","The Clans’ own","The Rivers’ own","The Kindred’s own"][culture] if c>=OWN else SUBJECTS[c]

# How many options of its subject this chapter has opened so far: one with
# the letter, one for each wish, all of them with the gate.
static func earned(town) -> int:
	var s:Dictionary=town.s
	if s.campaign.done>0:return BRANCH
	var goals:Array=town.Lanterns.PORTS[s.campaign.port].goals
	var wishes:int=goals.filter(func(goal):return town.Lanterns.count(s,goal[0])>=goal[1]).size()
	return mini(1+wishes,BRANCH)

static func opened(s:Dictionary,c:int) -> int:
	if c>=FOREIGN:return BRANCH if taught(s,c-FOREIGN) else 0
	if not s.research.has("open"):return BRANCH
	var n:int=s.research.open[c]
	if s.has("campaign"):
		if c==s.campaign.port:n=maxi(n,s.research.told)
		if c==OWN and s.campaign.done>0:n=BRANCH
	return n

static func counted(open:Array,culture:int) -> int:
	return range(COLUMNS).reduce(func(sum,c):return sum+mini(open[c],column(culture,c).size()),0)

static func offered(s:Dictionary,id:String) -> bool:
	for c in columns(s):
		var place:=column(s.culture,c).find(id)
		if place>=0:return place<opened(s,c)
	return false

static func ready(s:Dictionary,id:String) -> bool:
	return offered(s,id) and id not in s.research.made and lacking(s,id).is_empty()

static func lacking(s:Dictionary,id:String) -> Array:
	return PAGES[id].get("after",[]).filter(func(other):return other not in s.research.made)

static func choices(s:Dictionary) -> Array:
	var list:=[]
	for c in columns(s):list.append_array(column(s.culture,c).filter(func(id):return ready(s,id)))
	return list

# ---- One study at a time -------------------------------------------------

# The first discovery on an island takes six minutes and three loads, each
# further one two minutes and one load more.
static func ticks(s:Dictionary) -> int:
	return roundi((6+2*s.research.made.size())*MINUTE*(LEARNED if has(s,"manuscripts") else 1.))

static func loads(s:Dictionary) -> int:
	return 3+s.research.made.size()

# Parchment and the good that belongs to the subject by turns.
# Whoever makes paper needs no parchment.
static func load_at(s:Dictionary,id:String,index:int) -> String:
	return PAGES[id]["with"] if index%2 or has(s,"paper") else PARCHMENT

static func bill(s:Dictionary,id:String) -> Dictionary:
	var result:={}
	for i in loads(s):
		var good:=load_at(s,id,i)
		result[good]=result.get(good,0)+1
	return result

# What is begun is kept when the scholar turns to something else.
static func done(s:Dictionary,id:String) -> float:
	return s.research.get("begun",{}).get(id,{}).get("share",0.)

static func paid(s:Dictionary,id:String) -> int:
	return s.research.get("begun",{}).get(id,{}).get("paid",0)

static func study(town,id:String) -> String:
	var s:Dictionary=town.s
	if not on(s):return "Nobody studies on this island"
	if not id:
		s.research.erase("study")
		return ""
	if not PAGES.has(id) or id not in s.research.made and not offered(s,id):return "The campaign has not opened this yet"
	if id in s.research.made:return "This is known already"
	if lacking(s,id):return "This needs %s first"%PAGES[lacking(s,id)[0]].name
	s.research.study=id
	return ""

static func subject(s:Dictionary) -> String:
	return s.research.get("study","") if on(s) else ""

# What this academy works on. The branch of a people is only taught where they
# taught it; everything else goes on in every academy of the town.
static func lesson(s:Dictionary,cell:int) -> String:
	var id:=subject(s)
	if not id:return ""
	var people:=school(id)
	return id if people in [-1,s.culture] or s.sites[cell].get("origin",s.culture)==people else ""

# Nobody goes on with what no academy here teaches any more.
static func review(s:Dictionary) -> void:
	if subject(s) and not offered(s,subject(s)):s.research.erase("study")

static func remaining(s:Dictionary) -> Dictionary:
	var id:=subject(s)
	var result:={}
	if not id:return result
	for i in range(paid(s,id),loads(s)):
		var good:=load_at(s,id,i)
		result[good]=result.get(good,0)+1
	return result

static func wanted(town,cell:int) -> Dictionary:
	if not lesson(town.s,cell):return {}
	var left:=remaining(town.s)
	for good in left:left[good]=mini(left[good],SHELF)
	return left

# What the scholar is waiting for: nothing while there is a load in use.
static func batch(town,cell:int) -> Dictionary:
	var s:Dictionary=town.s
	var id:=lesson(s,cell)
	if not id or paid(s,id)>floori(done(s,id)*loads(s)):return {}
	var good:=load_at(s,id,paid(s,id))
	return {} if town.amount(cell,good) else {good:1}

static func work(town,cell:int,b:Dictionary) -> void:
	var s:Dictionary=town.s
	var id:=lesson(s,cell)
	if not id:return
	if not s.research.has("begun"):s.research.begun={}
	if not s.research.begun.has(id):s.research.begun[id]={"share":0.,"paid":0}
	var now:Dictionary=s.research.begun[id]
	if now.paid<=floori(now.share*loads(s)):
		var good:=load_at(s,id,now.paid)
		if not town.available(cell,good):
			if not now.paid:tidy(s,id)
			return
		town.consume(b,{good:1})
		now.paid+=1
	now.share+=town.pace(cell)/ticks(s)
	if now.share<.999999:return
	b.output+=1
	tidy(s,id)
	s.research.erase("study")
	learn(town,id)
	town.notice("Town",cell,"%s: %s"%[PAGES[id].name,PAGES[id].deed])

static func tidy(s:Dictionary,id:String) -> void:
	s.research.begun.erase(id)
	if not s.research.begun:s.research.erase("begun")

# Marches that set out on war paths keep their pace to the end.
static func hasten(s:Dictionary,path:Dictionary) -> Dictionary:
	if has(s,"warpaths"):path.swift=true
	return path

static func hastened(s:Dictionary,path:Dictionary) -> bool:
	return not path.has("swift") or is_same(path.swift,true) and has(s,"warpaths")

static func learn(town,id:String) -> void:
	var s:Dictionary=town.s
	s.research.made.append(id)
	# Whoever was to be full is to be full with one more.
	if id=="walls":
		for b in s.sites.values():
			if b.kind in Book.GARRISONS and b.beds==Book.GARRISONS[b.kind].capacity:b.beds+=1
	town.reindex()

static func status(town,cell:int) -> String:
	var s:Dictionary=town.s
	var id:=subject(s)
	if not id:return "Choose what to study" if choices(s) else "Nothing left to study"
	if not lesson(s,cell):return "%s is taught in the academy of the %s"%[PAGES[id].name,Peoples.NAMES[school(id)]]
	if town.missing(cell):
		return "Parchment and goods on the road" if town.missing(cell,true).is_empty() else "Needs "+Book.GOODS[town.missing(cell).keys()[0]].to_lower()
	return "Studies %s, %d%%"%[PAGES[id].name,floori(done(s,id)*100.)]

# A wish of the letter has come true, or the gate is open.
static func advance(town) -> void:
	var s:Dictionary=town.s
	if not s.has("campaign") or not on(s) or s.tick%10:return
	var now:=earned(town)
	var before:int=s.research.told
	if now==before:return
	s.research.told=now
	var c:int=s.campaign.port
	var fresh:=column(s.culture,c).slice(maxi(before,s.research.open[c] if s.research.has("open") else BRANCH),now)
	if s.campaign.done>0 and opened(s,OWN)>(s.research.open[OWN] if s.research.has("open") else BRANCH):fresh+=column(s.culture,OWN)
	if not fresh:return
	var names:=fresh.map(func(id):return PAGES[id].name)
	town.notice("Town",G.home(s),"Open for study from now on: %s."%", ".join(names))

# Everything of this people's tree, on this island only (the playtest key).
static func unlock(s:Dictionary) -> bool:
	return on(s) and s.research.erase("open")

# ---- What they change ----------------------------------------------------

# A garrison's room for soldiers.
static func quarters(s:Dictionary,kind:String) -> int:
	return Book.GARRISONS[kind].capacity+int(has(s,"walls"))

# What a building costs this town now.
const CHEAPER:=["concrete","brick","turf"]
static func price(s:Dictionary,kind:String) -> Dictionary:
	return lean(kind,CHEAPER.filter(func(id):return has(s,id)))

static func lean(kind:String,known:Array) -> Dictionary:
	return known.reduce(func(cost,id):return cheaper(cost,kind,id),Book.COST[kind])

static func cheaper(cost:Dictionary,kind:String,id:String) -> Dictionary:
	var less:=cost.duplicate()
	match id:
		"concrete" when cost.has("stone") and Plans.size_of(kind)>=Plans.Size.LARGE:less.stone-=roundi(cost.stone/3.)
		"brick" when cost.has("board") and kind not in MINES and Plans.size_of(kind)<Plans.Size.LARGE:
			less.board-=1
			if not less.board:less.erase("board")
		"turf" when kind in TURF:less.erase("stone")
	return less

# How much further a trade walks to its work.
static func spread(s:Dictionary,kind:String) -> int:
	return SPREAD[kind][1] if SPREAD.has(kind) and has(s,SPREAD[kind][0]) else 0

# Every [good of the recipe, what may stand in for it] this town knows.
static func swaps(s:Dictionary,kind:String) -> Array:
	return INSTEAD.get(kind,[]).filter(func(swap):return has(s,swap[0])).map(func(swap):return swap.slice(1))

# What a batch takes when nothing is spared or swapped.
static func recipe(s:Dictionary,kind:String) -> Dictionary:
	var goods:Dictionary=Book.RECIPES[kind].needs
	if not WITHOUT.has(kind) or not has(s,WITHOUT[kind][0]):return goods
	goods=goods.duplicate()
	goods.erase(WITHOUT[kind][1])
	return goods

# After a batch with everything comes one that goes without.
static func alternate(s:Dictionary,b:Dictionary) -> void:
	if b.erase("spared") or not SPARED.has(b.kind) or not has(s,SPARED[b.kind][0]):return
	b.spared=true

# What a batch brings. The count of the workshop tells whose turn it is, so
# nothing else has to be remembered.
static func yields(s:Dictionary,b:Dictionary,goods:Dictionary) -> Dictionary:
	if not MORE.has(b.kind) or not has(s,MORE[b.kind][0]):return goods
	var every:int=MORE[b.kind][1]
	var units:int=Book.RECIPES[b.kind].units
	if every>1 and b.output%(every*units+1)!=(every-1)*units:return goods
	var more:=goods.duplicate()
	more[Book.RECIPES[b.kind].out]+=1
	return more

# Half of what the building had cost, rounded down for each good.
static func salvage(s:Dictionary,b:Dictionary) -> Dictionary:
	var back:={}
	if has(s,"salvage") and b.ready:
		for good in GOODS:
			var n:int=Book.cost(b).get(good,0)/2
			if n:back[good]=n
	return back

# ---- Saved islands -------------------------------------------------------

static func site(s:Dictionary,b:Dictionary) -> bool:
	if b.has("instead"):
		if not b.instead is Array or not b.instead or not b.ready:return false
		var known:=swaps(s,b.kind).map(func(swap):return swap[0])
		if b.instead.any(func(good):return good not in known or b.instead.count(good)>1):return false
	if b.has("spared") and (not is_same(b.spared,true) or not b.ready or not SPARED.has(b.kind) or not has(s,SPARED[b.kind][0])):return false
	return not b.has("deep") or is_same(b.deep,true) and b.ready and b.kind in MINES and has(s,"galleries")

# A price from when the town knew some or all of what it knows now.
static func bargain(s:Dictionary,b:Dictionary) -> bool:
	if b.price==Book.COST[b.kind]:return false
	for k in range(1,1<<CHEAPER.size()):
		var known:=range(CHEAPER.size()).filter(func(i):return k&(1<<i)).map(func(i):return CHEAPER[i])
		if known.all(func(id):return has(s,id)) and b.price==lean(b.kind,known):return true
	return false

static func valid(s:Dictionary) -> bool:
	for b in s.sites.values():
		if not site(s,b):return false
		if b.has("price") and not bargain(s,b):return false
	if not on(s):return s.sites.values().all(func(b):return b.kind!=KIND)
	var r=s.research
	if not r is Dictionary or Options.pick(s.get("options",{}),"research") or not r.get("made") is Array:return false
	for key in r:
		if key not in ["made","open","study","begun","told"]:return false
	var all:=PAGES.keys()
	for i in r.made.size():
		var id=r.made[i]
		if not id is String or id not in all or r.made.find(id)!=i:return false
		if PAGES[id].get("after",[]).any(func(other):return r.made.find(other)<0 or r.made.find(other)>i):return false
	if r.has("open"):
		if not r.open is Array or r.open.size()!=COLUMNS:return false
		for n in r.open:
			if not n is int or n<0 or n>BRANCH:return false
	if r.has("told")!=s.has("campaign") or r.has("told") and (not r.told is int or r.told<0 or r.told>BRANCH):return false
	if r.has("study") and (not r.study is String or r.study not in all or not ready(s,r.study)):return false
	if r.has("begun"):
		if not r.begun is Dictionary or not r.begun:return false
		for id in r.begun:
			var page=r.begun[id]
			if not id is String or id not in all or id in r.made or not page is Dictionary or page.size()!=2:return false
			if not page.get("share") is float or page.share<0. or page.share>=1. or not page.get("paid") is int or page.paid<1 or page.paid>loads(s):return false
	# A town builds one academy. Any others it has taken.
	return s.sites.values().filter(func(b):return b.kind==KIND and not b.ready and not b.closing).size()<=1
