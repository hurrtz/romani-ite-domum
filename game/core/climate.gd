extends RefCounted

# Seasons that matter (owner, 2026-12-24). In the cold of winter and in a
# heatwave people get less done, usually half, unless a bathhouse near them
# is heated or filled. Off unless the island was opened with "seasons".
const Calendar:=preload("calendar.gd")
const Communities:=preload("communities.gd")
const Shares:=preload("shares.gd")
const G:=preload("grid.gd")
const Artifacts:=preload("artifacts.gd")
const Research:=preload("research.gd")

const Air:=Calendar.Air
const KIND:="bath"
# How fast people still are, by the severity chosen for the island, and how
# that reads. The usual is half speed.
const PACE:=[1.,.75,.5,.25]
const WORDS:=["","a quarter slower","half speed","quarter speed"]
# As far as a guardhouse claims.
const REACH:=9
# Settlers II gives a workshop room for six. They last nearly a winter.
const STORE:=6
const BURN:=45*Calendar.HZ
const FUEL:=["log","coal"]
const DAY:=int(Calendar.DAY*Calendar.HZ)
# Supplies are ordered, and the town is told, one season of two spells ahead.
const AHEAD:=2
# Whoever works at a fire of their own is warm there.
const FIRES:=["bath","oven","pantry","kitchen","cheese","brew","inn","kiln","foundry","smith","swordsmith","armourer",
	"glassworks","potter","fitter","mint"]
# Places of work without a recipe.
const TRADING:=["forester","market","wharf","factor","stall","inn","barracks","yard","academy"]
# How hard a soldier strikes, in quarters. The winter suits the Fjord
# Clans, the heat the Saffron League; the others bear one of the two.
const VIGOUR:=4

static func on(s:Dictionary) -> bool:
	return s.get("options",{}).has("seasons")

static func region(s:Dictionary) -> int:
	return s.options.get("landscape",0)

static func air_on(land:int,day:int) -> Air:
	return Calendar.air_on(land,day)

# What the calendar has to know about this island.
static func year(s:Dictionary) -> Vector3i:
	var options:Dictionary=s.get("options",{})
	return Vector3i(region(s) if on(s) else -1,2*options.get("opening",0),1<<options.get("span",1))

# How long a spell lasts here, and which one it is.
static func lasting(s:Dictionary) -> int:
	return DAY/2*year(s).z

static func spell(s:Dictionary) -> int:
	return year(s).y+s.tick/lasting(s)

static func severity(s:Dictionary) -> int:
	return s.options.get("severity",2)

static func air(s:Dictionary) -> Air:
	return air_on(region(s),spell(s)) if on(s) else Air.MILD

# A bathhouse has nothing to do where the seasons are only for show.
static func idle(s:Dictionary,kind:String) -> bool:
	return kind==KIND and not on(s)

# What a town has to be ready for: the weather now or within a season.
static func coming(s:Dictionary) -> Air:
	if on(s):
		for ahead in AHEAD+1:
			var next:=air_on(region(s),spell(s)+ahead)
			if next:return next
	return Air.MILD

# ---- The bathhouse -------------------------------------------------------

static func goods(need:Air) -> Array:
	return FUEL if need==Air.COLD else ["water"] if need==Air.HOT else []

# One fuel at a time, whichever the stores hold more of. A share of
# nothing in the distribution rules one out.
static func fuel(town) -> String:
	var open:=FUEL.filter(func(good):return Shares.weight(town.s,good,KIND)>0)
	if not open:open=FUEL
	return open[0] if open.size()==1 or town.hall_stock(open[0])>=town.hall_stock(open[1]) else open[1]

static func held(town,cell:int,need:Air) -> int:
	return goods(need).reduce(func(sum,good):return sum+town.amount(cell,good),0)

static func wanted(town,cell:int) -> Dictionary:
	var need:=coming(town.s)
	if not need:return {}
	var good:String=fuel(town) if need==Air.COLD else "water"
	var room:=STORE
	for other in goods(need):room-=town.amount(cell,other)+town.incoming(cell,other)
	return {good:town.amount(cell,good)+town.incoming(cell,good)+maxi(0,room)}

# What it is really waiting for: nothing while there is a piece to burn.
static func batch(town,cell:int) -> Dictionary:
	var need:=coming(town.s)
	if not need or held(town,cell,need):return {}
	for good in goods(need):
		if town.incoming(cell,good):return {good:1}
	return {fuel(town) if need==Air.COLD else "water":1}

static func lit(s:Dictionary,b:Dictionary) -> bool:
	return b.get("lit",0)>s.tick

# The keeper puts the next piece in as soon as the last one is used up.
static func stoke(town,cell:int,b:Dictionary) -> void:
	if not town.air or b.get("lit",0)>town.s.tick+1:return
	var best:=""
	for good in goods(town.air):
		if town.available(cell,good)>town.available(cell,best):best=good
	if not best:return
	town.consume(b,{best:1})
	b.lit=maxi(b.get("lit",0),town.s.tick)+BURN
	b.output+=1

# Whether this building gets on slowly now, in words.
static func hardship(town,cell:int) -> String:
	var b:Dictionary=town.s.sites[cell]
	if not town.air or b.closing or b.kind==KIND and b.ready:return ""
	if b.ready and not workplace(town.s,b,town.air):return ""
	if comfort(town,cell,b.kind if b.ready else "")==1.:return ""
	return ("Too cold: " if town.air==Air.COLD else "Too hot: ")+WORDS[severity(town.s)]

static func status(town,cell:int) -> String:
	var need:=coming(town.s)
	var b:Dictionary=town.s.sites[cell]
	if not need:
		var then:=spell(town.s)
		while on(town.s) and not air_on(region(town.s),then):then+=1
		return "Closed until "+("winter" if air_on(region(town.s),then)==Air.COLD else "the heat")
	if lit(town.s,b) and town.air:return "%s everybody within %d points"%["Warms" if need==Air.COLD else "Cools",reach(town.s,cell)]
	if town.missing(cell):
		if town.missing(cell,true).is_empty():return "Supplies on the road"
		return "Needs logs or coal" if need==Air.COLD else "Needs water"
	return "Ready for "+("winter" if need==Air.COLD else "the heat")

# ---- Who is warm ---------------------------------------------------------

static func baths(s:Dictionary,burning:bool) -> Array:
	return s.sites.keys().filter(func(cell):
		var b:Dictionary=s.sites[cell]
		return b.kind==KIND and b.ready and not b.closing and (not burning or lit(s,b)))

# The bathhouses, and the Hall if the juniper sprig hangs there: it needs no
# fuel (artifacts.gd).
static func hearths(s:Dictionary,burning:bool) -> Array:
	var list:=baths(s,burning)
	if Artifacts.has(s,Artifacts.JUNIPER) and G.hall(s,G.home(s)):list.append(G.home(s))
	return list

# A hypocaust leads the warm air further. The Hall has none.
static func reach(s:Dictionary,cell:int) -> int:
	return Research.REACH if Research.has(s,"hypocaust") and not G.hall(s,cell) else REACH

static func refresh(town) -> void:
	town.air=air(town.s)
	var burning:=hearths(town.s,true) if town.air else []
	if burning==town.warmed:return
	town.warmed=burning
	town.cosy=around(town.s,burning)

static func around(s:Dictionary,centres:Array) -> Dictionary:
	var area:={}
	for cell in centres:
		for n in G.within(cell,reach(s,cell)):area[n]=true
	return area

static func comfort(town,cell:int,kind:="") -> float:
	if not town.air or town.cosy.has(cell) or town.air==Air.COLD and (kind in FIRES or clad(town.s,kind)):return 1.
	return PACE[severity(town.s)]

# Whoever is out of doors all day: on the roads, on building sites and in
# the trades of the woods, the fields and the shore. Furs keep them warm.
const OUTDOORS:=["","lodge","forester","quarry","farm","pier","hunter"]
static func clad(s:Dictionary,kind:String) -> bool:
	return kind in OUTDOORS and Research.has(s,"furs")

# Everybody who works at a fixed place and could be out in the cold.
static func workplace(s:Dictionary,b:Dictionary,need:Air) -> bool:
	return not (need==Air.COLD and clad(s,b.kind)) and b.ready and not b.closing and (b.kind in Shares.Book.RECIPES or b.kind in TRADING) and not (need==Air.COLD and b.kind in FIRES)

# → [workplaces, those without a bathhouse near them].
static func survey(town,need:Air) -> Array:
	var area:=around(town.s,hearths(town.s,false))
	var all:Array=town.s.sites.keys().filter(func(cell):return workplace(town.s,town.s.sites[cell],need))
	return [all,all.filter(func(cell):return not area.has(cell))]

static func advance(town) -> void:
	refresh(town)
	var s:Dictionary=town.s
	if not on(s) or s.tick%lasting(s):return
	# One letter, a season ahead, and only when something is missing. On an
	# island opened in the season before, half a season has to do.
	var today:=spell(s)
	var ahead:=AHEAD-int(s.tick==lasting(s) and air_on(region(s),today+1)>Air.MILD)
	var next:=air_on(region(s),today+ahead)
	if not next or air_on(region(s),today+ahead-1) or air_on(region(s),today):return
	var found:=survey(town,next)
	if not found[1]:return
	town.notice("Town",G.home(s),"%s in %d minutes. %s no bathhouse nearby."%["Winter comes" if next==Air.COLD else "A heatwave comes",
		roundi(ahead*lasting(s)/60.*Calendar.REAL_SECONDS/Calendar.HZ),"%d of %d workplaces have"%[found[1].size(),found[0].size()]])

# ---- Soldiers ------------------------------------------------------------

# Only suffering is cured by a working bathhouse; whoever is at home in the
# weather keeps the advantage. What it means in a fight: mettle.gd.
static func vigour(now:Air,culture:int,sheltered:bool) -> int:
	if not now:return VIGOUR
	var bent:int=(Communities.COLD if now==Air.COLD else Communities.HEAT)[culture]
	return VIGOUR+(maxi(0,bent) if sheltered else bent)

static func valid(s:Dictionary) -> bool:
	for b in s.sites.values():
		if not b.has("lit"):continue
		if b.kind!=KIND or not b.ready or not b.lit is int or b.lit<0 or b.lit>s.tick+1+BURN:return false
	return true
