extends RefCounted

# A town falls when its player gives up, or when an enemy soldier enters the
# founding Hall, whatever else still stands. RttR waits for the last garrison
# and warehouse instead (GamePlayer.cpp:1290, TestDefeat). The Hall goes to
# whoever has taken it, with everything in it, and so does every finished
# building inside the new borders. What nobody holds burns down (owner,
# 2026-12-26); all of it does when a player gives up.
const G:=preload("grid.gd")
const Clash:=preload("clash.gd")
const Fire:=preload("fire.gd")
const Terrain:=preload("terrain.gd")
const Atlas:=preload("landmarks.gd")
const Frontier:=preload("frontier.gd")
const Woodland:=preload("woodland.gd")
const Hunter:=preload("hunter.gd")
# Everybody outdoors and the first out of each door runs off across country.
# With no Hall to go to they wander on until they drop, as in RttR
# (figures/noFigure.cpp, StartWandering). Out of the Hall they come one after
# the other.
const CROWD:=80
const DOOR:=2
const HOUSEHOLD:=20
const GAP:=5
# So many links in a hurry, and so many altogether.
const FLIGHT:=Vector2i(9,16)
const LIFE:=Vector2i(40,100)
const HURRY:=1.4
const WEARY:=.7
# What a town that lies in ashes still knows: the island, the time, its
# chronicle and the others.
const KEPT:=["tick","mode","home","seat","level","foes","defeated","orders_of_battle","history","made","annals",
	"deliveries","eaten","orders","contracts","chapter","ribbon","finished_tick","launch_tick","last_sailing",
	"reports","sight","graves","strays","burns","wildlife","landmarks","opponent","original_coast","foreign","domain",
	"united_tick","siege","campaign"]

# ground is the town whose map they are on. Whoever has taken the Hall is the
# victor; nobody is when a player gives up.
static func fall(world,town,players:Array,victor=null) -> void:
	var ground:Dictionary=world.s
	var home:=G.home(town.s)
	var fires:Dictionary=town.s.get("burns",{}).duplicate()
	settle(town)
	flee(world,town,fires)
	var left:={}
	for n in town.s.sites:
		var b:Dictionary=town.s.sites[n]
		if b.ready and not b.closing:left[n]=town.estate(n)
	if victor!=null:left[home].merge(hoard(town.s,home))
	if town==world:
		ruin(town,victor!=null)
		ground.lost=true
	else:
		var foe:Dictionary=town.s
		ground.defeated.append({"seat":foe.seat,"home":foe.home,"culture":foe.culture,"level":foe.level,"fell":ground.tick})
		if foe.has("graves"):
			if not ground.has("graves"):ground.graves=[]
			ground.graves.append_array(foe.graves)
		ground.foes.remove_at(world.rivals.find(town))
		world.rivals.erase(town)
		players.erase(town)
	if victor!=null:
		victor.occupy(home,left[home])
		left.erase(home)
		victor.reindex()
		share(players,left)
	kindle(fires,left,ground.tick)
	if fires:
		if not ground.has("burns"):ground.burns={}
		ground.burns.merge(fires,true)
	borders(players)

# A town on an island of its own (siege.gd): all of it burns.
static func burn(town) -> void:
	var fires:Dictionary=town.s.get("burns",{}).duplicate()
	settle(town)
	flee(town,town,fires)
	var left:={}
	for n in town.s.sites:
		if town.s.sites[n].ready and not town.s.sites[n].closing:left[n]=town.estate(n)
	kindle(fires,left,town.s.tick)
	ruin(town)
	town.s.burns=fires

# Every finished house that is left catches fire at once.
static func kindle(fires:Dictionary,left:Dictionary,tick:int) -> void:
	for n in left:
		fires[n]={"start":tick,"kind":left[n].kind}
		# Where the walls of a Hall stood depends on its door and its builders.
		if left[n].kind=="hall":fires[n].merge({"facing":left[n].facing,"culture":left[n].origin})

static func borders(players:Array) -> void:
	for t in players:t.counted=-1
	players.front().garrisoned=[]
	Frontier.reconcile(players)

# Whatever stands inside somebody's border now is theirs. A harbour holds land
# of its own, and that may bring more.
static func share(players:Array,left:Dictionary) -> void:
	var more:=true
	while more:
		more=false
		borders(players)
		for town in players:
			var ours:=left.keys().filter(func(n):return town.gains(n,n+left[n].facing))
			if not ours:continue
			for n in ours:
				town.occupy(n,left[n])
				more=more or left[n].kind=="harbour"
				left.erase(n)
			town.reindex()
			town.won(ours)

# What a founding Hall holds besides the goods on its shelves.
static func hoard(s:Dictionary,home:int) -> Dictionary:
	return {"chest":s.equipment.duplicate(),"donkeys":s.mules.filter(func(p):return p.home==home and p.phase=="idle").map(func(p):return p.tack)}

# Work outdoors ends where it is.
static func settle(town) -> void:
	for b in town.s.sites.values():
		if b.has("harvest"):Woodland.finish(town,b)
		if b.has("hunt"):Hunter.deliver(town,b)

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
	var out:=func(from:int,who:Dictionary,origin:int) -> void:
		if not s.sites.has(from) or doors.get(from,0)>=(HOUSEHOLD if G.hub(s,from) else DOOR):return
		run(ground,crowd,field,[[from,town.front(from)],0.],who,origin,rng,doors.get(from,0)*GAP)
		doors[from]=doors.get(from,0)+1
	for p in s.people.values():
		if p.phase=="watch" or p.has("rowing"):continue
		var who:={"id":p.id,"trade":p.trade}
		if p.phase=="idle":out.call(p.home,who,s.culture)
		elif not p.path and s.sites.has(p.site):out.call(p.site,who,s.culture)
		else:
			var place:=whereabouts(town,p)
			if place:run(ground,crowd,field,place,who,s.culture,rng)
	for g in s.guards:
		if g.has("dead") or g.has("away") or g.has("sea"):continue
		var who:={"id":town.Garrison.identity(s,g),"trade":town.Residents.Trades.WATCH,"rank":g.rank}
		if g.path:
			var i:=floori(g.position)
			run(ground,crowd,field,[g.path.slice(i,i+2),g.position-i],who,g.get("origin",s.culture),rng)
		else:out.call(g.station,who,g.get("origin",s.culture))
	for m in s.get("marches",[]):
		if m.stage not in ["out","back"]:continue
		for post in m.columns:
			var column:Dictionary=m.columns[post]
			var walked:float=preload("expedition.gd").distance(preload("expedition.gd").column(m,post),0.)
			var i:=mini(floori(walked),column.route.size()-2)
			for id in column.crew:
				var g:Dictionary=s.guards[id]
				run(ground,crowd,field,[column.route.slice(i,i+2),walked-i],{"id":town.Garrison.identity(s,g),"trade":town.Residents.Trades.WATCH,"rank":g.rank},g.get("origin",s.culture),rng)
	if crowd:
		if not ground.has("strays"):ground.strays=[]
		ground.strays.append_array(crowd)

# How far every open point lies from the Hall, across the whole town. Nobody
# runs into the surf: a point of the coast lies on the waterline.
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
			if G.coast(s.land,p) or Atlas.blocks(world.s,p) or not Terrain.crossing(s,n,p) or not Terrain.passable(s,p):continue
			depth[p]=depth[n]+1
			queue.append(p)
	return depth

static func run(ground:Dictionary,crowd:Array,field:Dictionary,place:Array,who:Dictionary,origin:int,rng:RandomNumberGenerator,wait:=0) -> void:
	if crowd.size()>=CROWD:return
	var path:Array=place[0].duplicate()
	if path.size()==2 and path[0]==path[1]:path.pop_back()
	# First away from the Hall as fast as they can.
	var length:=rng.randi_range(FLIGHT.x,FLIGHT.y)
	while path.size()<length:
		var n:int=path.back()
		var ways:=[]
		for d in G.STEPS:
			if field.has(n+d) and n+d not in path and field[n+d]>=field.get(n,0):ways.append(n+d)
		if not ways:break
		path.append(ways[rng.randi_range(0,ways.size()-1)])
	if path.size()<3:return
	var flight:=path.size()-1
	# Then anywhere, more or less straight on.
	length=rng.randi_range(LIFE.x,LIFE.y)
	while path.size()<length:
		var n:int=path.back()
		var ahead:int=G.FAN.find(n-path[-2])
		var ways:=[0,0,0,1,-1,1,-1,2,-2].map(func(turn):return n+G.FAN[posmod(ahead+turn,6)]).filter(func(next):return field.has(next))
		if not ways:ways=[path[-2]]
		path.append(ways[rng.randi_range(0,ways.size()-1)])
	# Nobody drops on a road.
	while path.size()>flight+1 and (ground.roads.has(path.back()) or ground.get("foreign",{}).has(path.back())):path.pop_back()
	crowd.append({"path":path,"from":place[1],"since":ground.tick+wait,"flight":flight,"origin":origin,"who":who})

# → how far along the way they are.
static func along(stray:Dictionary,tick:float) -> float:
	var steps:=maxf(0.,tick-stray.since)/G.EDGE_TICKS
	var far:float=stray.from+steps*HURRY
	if far>stray.flight:far=stray.flight+(steps-(stray.flight-stray.from)/HURRY)*WEARY
	return minf(far,stray.path.size()-1)

# At the end of the way they drop. Their body lies there like that of a
# soldier (clash.gd).
static func disperse(s:Dictionary) -> void:
	for i in range(s.strays.size()-1,-1,-1):
		var one:Dictionary=s.strays[i]
		if along(one,s.tick)<one.path.size()-1:continue
		s.strays.remove_at(i)
		Clash.drop(s,one.path,one.origin,one.who.id,one.who.trade)
	if not s.strays:s.erase("strays")

# The record of a town without people. The ruin of its Hall marks the place,
# unless somebody else lives there now.
static func ruin(town,taken:=false) -> void:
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
	if taken:
		site.taken=true
		town.s.roads.clear()
		town.s.markers.clear()
	else:site.stock=hall.stock
	var fresh:Dictionary=town.s
	old.clear()
	old.merge(fresh)
	town.s=old
	town.reindex()

static func valid(s:Dictionary) -> bool:
	if not s.has("strays"):return true
	if not s.strays is Array or not s.strays or s.strays.size()>4*CROWD:return false
	for one in s.strays:
		if not one is Dictionary or one.size()!=6 or not one.get("path") is Array or one.path.size()<3 or one.path.size()>LIFE.y+2:return false
		if not one.get("since") is int or one.since<0 or one.since>s.tick+HOUSEHOLD*GAP or not one.get("from") is float or one.from<0. or one.from>=1.:return false
		if not one.get("flight") is int or one.flight<2 or one.flight>=one.path.size():return false
		if not one.get("origin") is int or one.origin not in range(Frontier.Peoples.NAMES.size()):return false
		if not one.get("who") is Dictionary or not one.who.get("id") is int or not one.who.get("trade") is String:return false
		if one.who.has("rank") and (not one.who.rank is int or one.who.rank not in range(5)):return false
		for i in one.path.size():
			if not one.path[i] is int or not s.land.has(one.path[i]) or i and not G.adjacent(one.path[i-1],one.path[i]):return false
		if along(one,s.tick)>=one.path.size()-1:return false
	return true
