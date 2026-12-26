extends RefCounted

# What a computer player still wants to build. As in RttR
# (ai/aijh/BuildingPlanner.cpp:121-371) the numbers follow from what it has
# by now: garrisons call for wood, farms for mills, mines for smelters.
# A recruit needs more here than in Settlers II: mail, a helmet and boots.
const Geology:=preload("geology.gd")
const G:=preload("grid.gd")
const Trades:=preload("trades.gd")
const ToolOrders:=preload("tool_orders.gd")
const Climate:=preload("climate.gd")
const Research:=preload("research.gd")
const Book:=Research.Book
# Of two lacking kinds the one that is missing altogether comes first, then
# the earlier one in this list. Some are of no use alone.
const ORDER:=["lodge","saw","forester","quarry","farm","well","hunter","pier","mill","oven","tanner","coalpit","mine","foundry","kiln","smith",
	"armourer","swordsmith","shieldmaker","cordwainer","brew","barracks","lookout","ranch","butcher","goldpit","mint"]
const FIRST:={"farm":3,"well":2,"saw":2}

# So many workplaces without a bathhouse nearby are worth another one.
const COLD:=3
# And no more than one for so many.
const CROWD:=4

# Real minutes after which an Easy, a Medium and a Hard opponent think of an
# academy. The scholar begins some minutes later, an Easy one the latest.
const SCHOOL:=[27,20,10]
# Nobody lays roads to order here, sails, rows, smokes meat, washes gold or
# trades with the villages, and empty mines make way for new ones, so that is
# not worth a study.
const IDLE:=["paving","canal","clinker","settlers","stockfish","marks","galleries","sluices","caravan",
	"granary","grafting","mead"]

# The landmark each people sets up once a town stands on its feet: the one of
# its two that helps what it makes. From so many real minutes on, and only
# with this much wood and stone left over. The rest of its price comes from
# the workshops when they get to it.
const PRIDE:=["forum","suncourt","tidehall","granaries","stonecircle"]
const PROUD:=[45,35,25]
const SPARE:=4

const WOOD:=["lodge","forester","saw"]
const STOCK:=16
const EQUIPMENT:=["sword","buckler","mail","helm","boots","ale"]
const KITS:=7

static func tally(s:Dictionary) -> Dictionary:
	var have:={}
	for kind in ORDER:have[kind]=0
	for b in s.sites.values():
		if not b.closing:have[b.kind]=have.get(b.kind,0)+1
	return have

# Logs that pile up call for another sawmill, not for more axes, and full
# racks of equipment (kits) for another drill hall.
static func wanted(have:Dictionary,posts:int,logs:int,kits:int) -> Dictionary:
	var forester:=int(1.45*log(maxi(1,posts))+1.)
	var other:int=have.brew+have.ranch
	var meals:int=have.oven+have.butcher+have.hunter+have.pier
	var mill:=clampi(have.farm-other,1,have.oven+1)
	var iron:int=2 if meals>4 and have.coalpit>1 else 1
	var smelts:=int(have.foundry>0)
	var hides:=int(have.tanner>0)
	var ranch:int=maxi(hides,have.farm/4)
	return {"forester":forester,"lodge":2*mini(forester,have.saw)+1 if logs<24 else 0,"saw":clampi(maxi((have.lodge+1)/2,logs/12),1,4),"quarry":clampi(posts/2,1,3),
		"hunter":2,"pier":clampi(posts-1,1,3),"farm":mini(have.mill+other+2,8),"mill":mill,"oven":have.mill,
		"well":have.oven+have.brew+have.ranch+hides,"tanner":1,"ranch":ranch,"butcher":have.ranch,
		"mine":iron,"coalpit":maxi(1,have.mine*2-1+have.goldpit),"kiln":smelts+have.mint,"foundry":have.mine,"smith":smelts,
		"armourer":smelts,"swordsmith":smelts,"shieldmaker":hides,"cordwainer":hides,
		"brew":int(have.swordsmith>0),"barracks":clampi(kits/KITS,int(have.swordsmith>0),3),"goldpit":smelts,"mint":have.goldpit,"lookout":1}

# → the kinds still lacking, the most urgent first. A second workshop waits
# until somebody has the tools for it.
# Without planks nothing else goes on, so wood comes first when it is short.
static func lacking(town,posts:int) -> Array:
	var poor:bool=town.reserve("board")<STOCK
	var have:=tally(town.s)
	var kits:int=EQUIPMENT.map(func(good):return town.reserve(good)).min()
	var want:=wanted(have,posts,town.reserve("log"),kits)
	var tools:=ToolOrders.supply(town.s)
	var list:=ORDER.filter(func(kind):
		if have[kind]>=want[kind]:return false
		return have[kind]==0 or Trades.workshop(kind).all(func(role):return tools.get(Trades.KIT.get(role,""),1)>0))
	var rank:={}
	for kind in list:rank[kind]=100.*maxi(0,have[kind]+1-FIRST.get(kind,1))/want[kind]+ORDER.find(kind)*.1-(1000. if poor and kind in WOOD else 0.)
	# With the winter or the heat a season away nothing but wood is dearer.
	if exposed(town).size()>=COLD and town.count(Climate.KIND,false)*CROWD<town.s.sites.values().filter(func(b):return Climate.workplace(town.s,b,Climate.coming(town.s))).size():
		list.append(Climate.KIND)
		rank[Climate.KIND]=-500.
	if due(town):
		var late:=[Research.KIND] if not town.count(Research.KIND,false) else workshops(town,Research.subject(town.s))
		for kind in late:
			if kind not in list:list.append(kind)
			rank[kind]=-400. if kind==Research.KIND else 5.+late.find(kind)*.1
	var raise:=pride(town)
	for kind in raise:
		if kind not in list:
			list.append(kind)
			rank[kind]=8.+raise.find(kind)*.1
	list.sort_custom(func(a,b):return rank[a]<rank[b])
	return list

# → the landmark once it can be paid, before that the workshops for its goods.
static func pride(town) -> Array:
	var s:Dictionary=town.s
	var kind:String=PRIDE[s.culture]
	if s.tick<PROUD[s.level]*Research.MINUTE or town.count(kind,false):return []
	var price:Dictionary=Research.price(s,kind)
	var shops:=[]
	for good in price:
		if town.reserve(good)<price[good]:lack(town,good,shops,[])
	if shops:return shops
	return [kind] if affordable(town,kind,SPARE) else []

# Whether a site can be paid from what is in store, a landmark also with what
# the town makes itself.
static func affordable(town,kind:String,spare:=0) -> bool:
	var price:Dictionary=Research.price(town.s,kind)
	return price.keys().all(func(good):
		if good not in ["board","stone"] and kind in Book.CIVIC and town.count(maker(good)):return true
		return town.reserve(good)>=price[good]+(spare if good in ["board","stone"] else 0))

# The workplaces that no bathhouse will reach, planned ones included.
static func exposed(town) -> Array:
	var need:=Climate.coming(town.s)
	if not need:return []
	var s:Dictionary=town.s
	var area:=Climate.around(s,s.sites.keys().filter(func(n):return s.sites[n].kind==Climate.KIND and not s.sites[n].closing))
	return s.sites.keys().filter(func(n):return not area.has(n) and Climate.workplace(s,s.sites[n],need))

# ---- What to find out next -----------------------------------------------

static func due(town) -> bool:
	var s:Dictionary=town.s
	return Research.on(s) and s.tick>=SCHOOL[s.level]*Research.MINUTE and aim(town)!=""

# What the town needs now, then the branch of its own people, then the
# rest. Something that wants a workshop the town lacks waits until nothing
# else is left.
static func aim(town) -> String:
	var s:Dictionary=town.s
	var list:=[]
	if Climate.coming(s)==Climate.Air.COLD:list.append("furs")
	if Climate.coming(s) and town.count(Climate.KIND):list.append("hypocaust")
	list.append_array(Research.column(s.culture,Research.OWN))
	for c in Research.columns(s).filter(func(c):return c!=Research.OWN):list.append_array(Research.column(s.culture,c))
	var steps:=[]
	for id in list:
		if id in s.research.made or id in IDLE:continue
		while Research.lacking(s,id):id=Research.lacking(s,id)[0]
		if Research.offered(s,id):steps.append(id)
	for id in steps:
		if not workshops(town,id):return id
	return steps[0] if steps else ""

static func maker(good:String) -> String:
	for kind in Book.RECIPES:
		var trade:Dictionary=Book.RECIPES[kind]
		if trade.get("out","")==good or trade.get("also",{}).has(good):return kind
	return ""

# The workplaces that are still missing for the goods of this study.
static func workshops(town,id:String) -> Array:
	var list:=[]
	if id and not town.reserve(Research.PAGES[id]["with"]):lack(town,Research.PAGES[id]["with"],list,[])
	return list

# Whoever supplies the last workshop comes first.
static func lack(town,good:String,list:Array,seen:Array) -> void:
	var kind:=maker(good)
	if not kind or kind in seen:return
	seen.append(kind)
	for need in Book.RECIPES[kind].needs:lack(town,need,list,seen)
	if not town.count(kind,false):list.append(kind)

# Turn to what can go on now, and stay with it.
static func study(town) -> void:
	var s:Dictionary=town.s
	if not Research.on(s) or not town.count(Research.KIND):return
	var now:=Research.subject(s)
	if now and not workshops(town,now):return
	var id:=aim(town)
	if id and id!=now:Research.study(town,id)

# Everybody knows where ore lies, as in RttR. → the nearest point with ore
# of that kind on land nobody holds yet, or -1.
static func seam(town,kind:String) -> int:
	var s:Dictionary=town.s
	if not s.has("deposits"):return -1
	var best:=-1
	var way:=1<<30
	for n in s.land:
		if Geology.ore(s,n)!=kind or town.territory.has(n) or town.excluded.has(n):continue
		var far:=G.hops(s.home,n)
		if far<way:
			best=n
			way=far
	return best
