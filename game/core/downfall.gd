extends RefCounted

# A town falls when its player gives up, or when an enemy soldier enters the
# founding Hall, whatever else still stands. Then all of it burns down
# (owner, 2026-12-24). RttR waits for the last garrison and warehouse
# instead (GamePlayer.cpp:1290, TestDefeat).
const G:=preload("grid.gd")
const Clash:=preload("clash.gd")
const Fire:=preload("fire.gd")
const Terrain:=preload("terrain.gd")
const Atlas:=preload("landmarks.gd")
const Frontier:=preload("frontier.gd")
const Woodland:=preload("woodland.gd")
const Hunter:=preload("hunter.gd")
# Whoever was outdoors, and the first out of each door, runs off across
# country as in RttR (figures/noFigure.cpp, StartWandering).
const CROWD:=48
const DOOR:=2
const FLIGHT:=Vector2i(9,16)
# What a town that lies in ashes still knows: the island, the time, its
# chronicle and the others.
const KEPT:=["tick","mode","home","seat","level","foes","defeated","orders_of_battle","history","made","annals",
	"deliveries","eaten","orders","contracts","chapter","ribbon","finished_tick","launch_tick","last_sailing",
	"reports","sight","graves","strays","burns","wildlife","landmarks","opponent","original_coast","foreign","domain",
	"united_tick","siege","campaign"]

# The buildings and the people of a town. ground is the town whose map
# they are on. If it is the same, a record of the ruins remains.
static func burn(ground,town) -> void:
	var fires:=blaze(town)
	flee(ground,town,fires)
	if town==ground:ruin(town)
	if not ground.s.has("burns"):ground.s.burns={}
	ground.s.burns.merge(fires,true)

static func fall(world,town,players:Array) -> void:
	var ground:Dictionary=world.s
	burn(world,town)
	if town==world:ground.lost=true
	else:
		var foe:Dictionary=town.s
		ground.defeated.append({"seat":foe.seat,"home":foe.home,"culture":foe.culture,"level":foe.level,"fell":ground.tick})
		ground.foes.remove_at(world.rivals.find(town))
		world.rivals.erase(town)
		players.erase(town)
	for t in players:t.counted=-1
	world.garrisoned=[]
	Frontier.reconcile(players)

# Every finished house catches fire at once.
static func blaze(town) -> Dictionary:
	var s:Dictionary=town.s
	var fires:Dictionary=s.get("burns",{}).duplicate()
	for n in s.sites:
		var b:Dictionary=s.sites[n]
		if b.has("harvest"):Woodland.finish(town,b)
		if b.has("hunt"):Hunter.deliver(town,b)
		if b.ready and not b.closing:fires[n]={"start":s.tick,"kind":b.kind}
		# Where the walls of a Hall stood depends on its door and its builders.
		if fires.has(n) and G.hall(s,n):fires[n].merge({"facing":b.facing,"culture":b.get("origin",s.culture)})
	return fires

# → where somebody is right now: the way they walk on and how far along it.
static func whereabouts(town,p:Dictionary) -> Array:
	var track:Array=p.path
	var pos:float=p.position
	if p.phase=="carry":
		for lane in town.s.carriers:
			if p.id in lane.get("staff",[]):
				track=town.Relay.FlagStore.track(lane)
				pos=lane.position
				break
	if track:
		var i:=clampi(floori(pos),0,track.size()-1)
		return [track.slice(i,i+2),pos-i if i<track.size()-1 else 0.]
	return [[p.site],0.] if p.site>=0 else []

static func flee(world,town,fires:Dictionary) -> void:
	var s:Dictionary=town.s
	var ground:Dictionary=world.s
	var hall:=G.home(s)
	var field:=slope(world,town,town.front(hall),fires)
	var crowd:=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([s.seed,s.tick,hall])
	var doors:={}
	for p in s.people.values():
		if crowd.size()>=CROWD:break
		var place:=[]
		if p.phase in ["idle","watch"]:
			var from:int=p.home if p.phase=="idle" else hall
			if s.sites.has(from) and doors.get(from,0)<(3*DOOR if from==hall else DOOR):
				doors[from]=doors.get(from,0)+1
				place=[[from,town.front(from)],0.]
		elif not p.has("rowing"):place=whereabouts(town,p)
		if place:run(ground,crowd,field,place,{"id":p.id,"trade":p.trade},s.culture,rng)
	for m in s.get("marches",[]):
		if m.stage not in ["out","back"]:continue
		for post in m.columns:
			var column:Dictionary=m.columns[post]
			var walked:float=preload("expedition.gd").distance(preload("expedition.gd").column(m,post),0.)
			var i:=mini(floori(walked),column.route.size()-2)
			for id in column.crew:
				if crowd.size()>=CROWD:break
				var g:Dictionary=s.guards[id]
				run(ground,crowd,field,[column.route.slice(i,i+2),walked-i],{"id":town.Garrison.identity(s,g),"trade":"","rank":g.rank},g.get("origin",s.culture),rng)
	if crowd:
		if not ground.has("strays"):ground.strays=[]
		ground.strays.append_array(crowd)

# How far every open point lies from the Hall, across the whole town.
static func slope(world,town,gate:int,fires:Dictionary) -> Dictionary:
	var s:Dictionary=town.s
	var depth:={gate:0}
	var queue:=[gate]
	for n in queue:
		if depth[n]>=40:break
		for d in G.STEPS:
			var p:int=n+d
			if depth.has(p) or not s.land.has(p) or s.land[p] in ["rock","field","gate","cairn"] or fires.has(p) or s.sites.has(p):continue
			if s.foreign.get(p,false) if s.has("foreign") else false:continue
			if Atlas.blocks(world.s,p) or not Terrain.crossing(s,n,p) or not Terrain.passable(s,p):continue
			depth[p]=depth[n]+1
			queue.append(p)
	return depth

static func run(ground:Dictionary,crowd:Array,field:Dictionary,place:Array,who:Dictionary,origin:int,rng:RandomNumberGenerator) -> void:
	var path:Array=place[0].duplicate()
	if path.size()==2 and path[0]==path[1]:path.pop_back()
	var length:=rng.randi_range(FLIGHT.x,FLIGHT.y)
	while path.size()<length:
		var n:int=path.back()
		var ways:=[]
		for d in G.STEPS:
			if field.has(n+d) and n+d not in path and field[n+d]>=field.get(n,0):ways.append(n+d)
		if not ways:break
		path.append(ways[rng.randi_range(0,ways.size()-1)])
	if path.size()<3:return
	crowd.append({"path":path,"from":place[1],"since":ground.tick,"origin":origin,"who":who})

static func along(stray:Dictionary,tick:float) -> float:
	return minf(stray.from+(tick-stray.since)/G.EDGE_TICKS,stray.path.size()-1)

static func disperse(s:Dictionary) -> void:
	for i in range(s.strays.size()-1,-1,-1):
		if along(s.strays[i],s.tick)>=s.strays[i].path.size()-1:s.strays.remove_at(i)
	if not s.strays:s.erase("strays")

# The record of a town without people. The ruin of its Hall marks the place.
static func ruin(town) -> void:
	var old:Dictionary=town.s
	var home:=G.home(old)
	var hall:Dictionary=old.sites[home]
	town.empty_town(old.seed,old.culture,old.options)
	for key in Frontier.SHARED+KEPT:
		if old.has(key):town.s[key]=old[key]
	town.s.guards=[]
	town.s.ships=[]
	if not town.s.has("harbours"):town.s.harbours={}
	var found:Dictionary=town.s.landmarks
	town.put(home,"hall",true,true,hall.facing)
	town.found(home,false)
	town.s.landmarks=found
	for e in found.values():e.erase("hall")
	var site:Dictionary=town.s.sites[home]
	site.ruined=true
	site.stock=hall.stock
	var fresh:Dictionary=town.s
	old.clear()
	old.merge(fresh)
	town.s=old
	town.reindex()

static func valid(s:Dictionary) -> bool:
	if not s.has("strays"):return true
	if not s.strays is Array or not s.strays or s.strays.size()>4*CROWD:return false
	for one in s.strays:
		if not one is Dictionary or one.size()!=5 or not one.get("path") is Array or one.path.size()<3 or one.path.size()>FLIGHT.y+2:return false
		if not one.get("since") is int or one.since<0 or one.since>s.tick or not one.get("from") is float or one.from<0. or one.from>=1.:return false
		if not one.get("origin") is int or one.origin not in range(Frontier.Peoples.NAMES.size()):return false
		if not one.get("who") is Dictionary or not one.who.get("id") is int or not one.who.get("trade") is String:return false
		if one.who.has("rank") and (not one.who.rank is int or one.who.rank not in range(5)):return false
		for i in one.path.size():
			if not one.path[i] is int or not s.land.has(one.path[i]) or i and not G.adjacent(one.path[i-1],one.path[i]):return false
		if along(one,s.tick)>=one.path.size()-1:return false
	return true
