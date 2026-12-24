extends RefCounted

# Seasons that matter (owner, 2026-12-24). In the cold of winter and in a
# heatwave people get only half as much done, unless a bathhouse near them
# is heated or filled. Off unless the island was opened with "seasons".
const Calendar:=preload("calendar.gd")
const Communities:=preload("communities.gd")
const Shares:=preload("shares.gd")
const G:=preload("grid.gd")

const Air:=Calendar.Air
const KIND:="bath"
const SLOW:=.5
# As far as a guardhouse claims.
const REACH:=9
# Settlers II gives a workshop room for six. They last nearly a winter.
const STORE:=6
const BURN:=45*Calendar.HZ
const FUEL:=["log","coal"]
const DAY:=int(Calendar.DAY*Calendar.HZ)
# Supplies are ordered, and the town is told, one season ahead.
const AHEAD:=2
# Whoever works at a fire of their own is warm there.
const FIRES:=["bath","oven","pantry","kitchen","cheese","brew","inn","kiln","foundry","smith","swordsmith","armourer",
	"glassworks","potter","fitter","mint"]
# Places of work without a recipe.
const TRADING:=["forester","market","wharf","factor","stall","inn","barracks","yard"]
# How hard a soldier strikes, in quarters. The winter suits the Fjord
# Clans, the heat the Saffron League; the others bear one of the two.
const VIGOUR:=4

static func on(s:Dictionary) -> bool:
	return s.get("options",{}).has("seasons")

static func region(s:Dictionary) -> int:
	return s.options.get("landscape",0)

static func air_on(land:int,day:int) -> Air:
	return Calendar.air_on(land,day)

# What the calendar has to know about this island's weather.
static func zone(s:Dictionary) -> int:
	return region(s) if on(s) else Calendar.ALIKE

static func air(s:Dictionary) -> Air:
	return air_on(region(s),s.tick/DAY) if on(s) else Air.MILD

# A bathhouse has nothing to do where the seasons are only for show.
static func idle(s:Dictionary,kind:String) -> bool:
	return kind==KIND and not on(s)

# What a town has to be ready for: the weather now or within a season.
static func coming(s:Dictionary) -> Air:
	if on(s):
		for ahead in AHEAD+1:
			var next:=air_on(region(s),s.tick/DAY+ahead)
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

# Whether this building gets on at half speed now, in words.
static func hardship(town,cell:int) -> String:
	var b:Dictionary=town.s.sites[cell]
	if not town.air or b.closing or b.kind==KIND and b.ready:return ""
	if b.ready and not workplace(b,town.air):return ""
	if comfort(town,cell,b.kind if b.ready else "")==1.:return ""
	return "Too cold: half speed" if town.air==Air.COLD else "Too hot: half speed"

static func status(town,cell:int) -> String:
	var need:=coming(town.s)
	var b:Dictionary=town.s.sites[cell]
	if not need:
		var day:int=town.s.tick/DAY
		while on(town.s) and not air_on(region(town.s),day):day+=1
		return "Closed until "+("winter" if air_on(region(town.s),day)==Air.COLD else "the heat")
	if lit(town.s,b) and town.air:return "Warms everybody within nine points" if need==Air.COLD else "Cools everybody within nine points"
	if town.missing(cell):
		if town.missing(cell,true).is_empty():return "Supplies on the road"
		return "Needs logs or coal" if need==Air.COLD else "Needs water"
	return "Ready for "+("winter" if need==Air.COLD else "the heat")

# ---- Who is warm ---------------------------------------------------------

static func baths(s:Dictionary,burning:bool) -> Array:
	return s.sites.keys().filter(func(cell):
		var b:Dictionary=s.sites[cell]
		return b.kind==KIND and b.ready and not b.closing and (not burning or lit(s,b)))

static func refresh(town) -> void:
	town.air=air(town.s)
	var burning:=baths(town.s,true) if town.air else []
	if burning==town.warmed:return
	town.warmed=burning
	town.cosy=around(town.s,burning)

static func around(s:Dictionary,centres:Array) -> Dictionary:
	var area:={}
	for cell in centres:
		for n in G.within(cell,REACH):area[n]=true
	return area

static func comfort(town,cell:int,kind:="") -> float:
	if not town.air or town.cosy.has(cell) or town.air==Air.COLD and kind in FIRES:return 1.
	return SLOW

# Everybody who works at a fixed place and could be out in the cold.
static func workplace(b:Dictionary,need:Air) -> bool:
	return b.ready and not b.closing and (b.kind in Shares.Book.RECIPES or b.kind in TRADING) and not (need==Air.COLD and b.kind in FIRES)

# → [workplaces, those without a bathhouse near them].
static func survey(town,need:Air) -> Array:
	var area:=around(town.s,baths(town.s,false))
	var all:Array=town.s.sites.keys().filter(func(cell):return workplace(town.s.sites[cell],need))
	return [all,all.filter(func(cell):return not area.has(cell))]

static func advance(town) -> void:
	refresh(town)
	var s:Dictionary=town.s
	if s.tick%DAY or not on(s):return
	# One letter, a season ahead, and only when something is missing.
	var today:int=s.tick/DAY
	var next:=air_on(region(s),today+AHEAD)
	if not next or air_on(region(s),today+AHEAD-1) or air_on(region(s),today):return
	var found:=survey(town,next)
	if not found[1]:return
	town.notice("Town",G.home(s),"%s in %d minutes. %s no bathhouse nearby."%["Winter comes" if next==Air.COLD else "A heatwave comes",
		roundi(AHEAD*Calendar.DAY*Calendar.REAL_SECONDS/60.),"%d of %d workplaces have"%[found[1].size(),found[0].size()]])

# ---- Soldiers ------------------------------------------------------------

# Only suffering is cured by a working bathhouse; whoever is at home in the
# weather keeps the advantage.
static func vigour(now:Air,culture:int,sheltered:bool) -> int:
	if not now:return VIGOUR
	var bent:int=(Communities.COLD if now==Air.COLD else Communities.HEAT)[culture]
	return VIGOUR+(maxi(0,bent) if sheltered else bent)

# → how many blows in a thousand the attacker lands.
static func odds(s:Dictionary,attacker:int,defender:int,sheltered:bool) -> int:
	var now:=air(s)
	return portion(vigour(now,attacker,false),vigour(now,defender,sheltered))

static func portion(one:float,two:float) -> int:
	return roundi(1000.*one/(one+two))

static func average(s:Dictionary,ids:Array,now:Air,sheltered:bool) -> float:
	if not ids:return VIGOUR
	return ids.reduce(func(sum,id):return sum+vigour(now,s.guards[id].get("origin",s.culture),sheltered),0)/float(ids.size())

# The same for whole crews, to judge an attack beforehand.
static func share(s:Dictionary,crew:Array,other:Dictionary,there:Array,sheltered:bool) -> int:
	var now:=air(s)
	return portion(average(s,crew,now,false),average(other,there,now,sheltered))

# The reason in words, for whoever is about to attack: how much harder or
# softer the two sides strike in this weather. Empty when it is all the same.
static func verdict(s:Dictionary,ours:float,theirs:float) -> String:
	var now:=air(s)
	if not now or ours==VIGOUR and theirs==VIGOUR:return ""
	return "%s: yours %s, theirs %s"%["Cold" if now==Air.COLD else "Heat",percent(ours),percent(theirs)]

static func percent(vigour:float) -> String:
	var points:=roundi(100.*vigour/VIGOUR-100.)
	return "+%d%%"%points if points>0 else "−%d%%"%-points if points<0 else "as usual"

# Against a village, which fights before its own hearths.
static func lean(s:Dictionary,crew:Array,people:int) -> int:
	var now:=air(s)
	return portion(average(s,crew,now,false),vigour(now,people,true))

static func valid(s:Dictionary) -> bool:
	for b in s.sites.values():
		if not b.has("lit"):continue
		if b.kind!=KIND or not b.ready or not b.lit is int or b.lit<0 or b.lit>s.tick+1+BURN:return false
	return true
