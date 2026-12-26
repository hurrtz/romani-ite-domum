extends RefCounted

# Single combat as in Settlers II (RttR nodeObjs/noFighting.cpp): every other
# blow is even odds and a higher rank only stands more hits. Whoever has none
# left is dead (owner, 2026-12-24). The winner keeps the wounds and meets the
# next one.
const G:=preload("grid.gd")
const Trails:=preload("trails.gd")
const Terrain:=preload("terrain.gd")
const Landmarks:=preload("landmarks.gd")
const Research:=preload("research.gd")
# gameData/MilitaryConsts.h:76: hits a soldier takes, by rank.
const HEALTH:=[3,4,5,6,7]
# MilitaryConsts.h:100, in game frames: one hit heals inside a building.
const MEND:=500
const MEND_MORE:=500
# nodeObjs/noSkeleton.cpp:15 and 57: the corpse, then the bones.
const CORPSE:=15000
const CORPSE_MORE:=10000
const BONES:=10000
const BONES_MORE:=10000

static func health(g:Dictionary) -> int:
	return HEALTH[g.rank]-g.get("hurt",0)

# In a tortoise everybody stands one more hit in each fight (research.gd).
static func force(s:Dictionary,ids:Array) -> int:
	return ids.reduce(func(sum,id):return sum+health(s.guards[id])+int(Research.has(s,"tortoise")),0)

# → the hits either side can still take. One of them is 0.
# In weather that suits one side better the odds are not even: ours land so
# many blows in a thousand (climate.gd).
const EVEN:=500

static func outcome(key:int,ours:int,theirs:int,odds:=EVEN) -> Vector2i:
	var rng:=RandomNumberGenerator.new()
	rng.seed=key
	while ours and theirs:
		if rng.randi()%2 if odds==EVEN else rng.randi()%1000>=odds:ours-=1
		else:theirs-=1
	return Vector2i(ours,theirs)

# The winner of one duel goes on with what is left, so only the hits of a
# whole side count: how likely are theirs used up before ours?
static func chance(ours:int,theirs:int,odds:=EVEN) -> float:
	if ours<=0:return 0.
	if theirs<=0:return 1.
	var share:=odds/1000.
	var term:=pow(share,theirs)
	var total:=term
	for k in range(1,ours):
		term*=(theirs+k-1)*(1.-share)/k
		total+=term
	return minf(total,1.)

static func wound(s:Dictionary,now:int,g:Dictionary,left:int) -> void:
	g.hurt=HEALTH[g.rank]-left
	if g.hurt:g.mend=now+rest(s,now,g)
	else:
		g.erase("hurt")
		g.erase("mend")

# A field surgeon has them well in half the time (research.gd).
static func rest(s:Dictionary,now:int,g:Dictionary) -> int:
	return Trails.ticks((MEND+posmod(hash([s.seed,now,g.id]),MEND_MORE))/(2 if Research.has(s,"surgeon") else 1))

# Only those at home and out of the fight get better.
static func heal(s:Dictionary,g:Dictionary) -> void:
	if g.path or g.has("away") or g.has("outside") or s.tick<g.mend:return
	g.hurt-=1
	g.mend=s.tick+rest(s,s.tick,g)
	if g.hurt<=0:
		g.erase("hurt")
		g.erase("mend")

# Everybody keeps their number: the next recruit takes the empty place.
static func slay(town,g:Dictionary) -> void:
	var s:Dictionary=town.s
	if g.has("resident"):town.Residents.bury(town,g.resident)
	for other in s.guards:
		if other.get("replacing",-1)==g.id:other.erase("replacing")
	var id:int=g.id
	g.clear()
	g.merge({"id":id,"dead":true,"station":-1,"path":[],"position":0.,"rank":0,"wins":0})

# The body stays where the fight was: so far from the flag before the gate,
# on the ground plane, in lengths of a link.
static func lay(s:Dictionary,flag:int,at:Vector2,since:int,side:int,origin:int,face:int) -> void:
	if not s.has("graves"):s.graves=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([s.seed,s.tick,flag,s.graves.size()])
	var bones:int=s.tick+Trails.ticks(CORPSE+rng.randi_range(0,CORPSE_MORE-1))
	s.graves.append({"cell":flag,"at":at,"side":side,"origin":origin,"face":face,"since":since,
		"bones":bones,"gone":bones+Trails.ticks(BONES+rng.randi_range(0,BONES_MORE-1))})

# Somebody without a home has dropped from exhaustion at the end of this way.
static func drop(s:Dictionary,path:Array,origin:int,id:int,trade:String) -> void:
	lay(s,path[-1],Vector2.ZERO,s.tick,1 if path[-1]%G.SIDE>=path[-2]%G.SIDE else -1,origin,id)
	s.graves[-1].trade=trade

static func clear(s:Dictionary) -> void:
	for i in range(s.graves.size()-1,-1,-1):
		if s.tick>=s.graves[i].gone:s.graves.remove_at(i)
	if not s.graves:s.erase("graves")

# Room for two before a gate: open ground around its flag, nearest first,
# where nobody lies yet. After a long siege there is none left; then as far
# from the dead as possible, and never where others are fighting or waiting.
# Two who fight need a link of clear ground around them, for their blades and
# for whoever looks on. Where that is not to be had they stand closer.
const CLEAR:=1.
const REACH:=.7
const CLOSE:=.45
static func spot(town,flag:int,pairs:=[],waiting:=[]) -> Vector2:
	var middle:=G.ground(G.offset(flag))
	var bodies:=[]
	for body in town.s.get("graves",[]):
		if G.hops(body.cell,flag)<=4:bodies.append(G.ground(G.offset(body.cell))+body.at-middle)
	var best:=Vector2(.4,0)
	var most:=-1.
	for wide in [true,false]:
		for k in 180:
			var v:=Vector2.from_angle(k*2.39996+posmod(flag,7))*(.4+.15*sqrt(k))
			var near:float=CLEAR if wide else CLOSE
			if (pairs+waiting).any(func(at):return at.distance_to(v)<near):continue
			var room:=INF
			for at in bodies:room=minf(room,at.distance_squared_to(v))
			if room<=most or not roomy(town,middle+v,wide):continue
			if room>.2:return v
			most=room
			best=v
	return best

# Open ground at a point, and on all sides of it as far as somebody falls.
static func roomy(town,at:Vector2,wide:bool) -> bool:
	if not open(town,G.pick(G.project(G.lattice(at)))):return false
	return not wide or range(6).all(func(k):return open(town,G.pick(G.project(G.lattice(at+Vector2.from_angle(k*PI/3.)*REACH)))))

# Where those stand who wait for their turn: around the flag, behind the
# ones who fight and clear of them, on the side they came from.
static func ring(town,flag:int,taken:Array,toward:Vector2,number:int,pairs:=[]) -> Array:
	var middle:=G.ground(G.offset(flag))
	var places:=[]
	for k in 110:
		var v:=Vector2.from_angle(k*2.39996+posmod(flag,7))*(1.1+.14*sqrt(k))
		if open(town,G.pick(G.project(G.lattice(middle+v)))):places.append([v.length()+.6*absf(v.angle_to(toward)),v])
	places.sort_custom(func(a,b):return a[0]<b[0])
	var result:=[]
	for place in places:
		if result.size()==number:break
		if pairs.any(func(at):return at.distance_to(place[1])<CLEAR):continue
		if (taken+result).all(func(at):return at.distance_squared_to(place[1])>.16):result.append(place[1])
	while result.size()<number:result.append(toward.normalized()*(1.2+.1*result.size()))
	return result

static func open(town,cell:int) -> bool:
	var s:Dictionary=town.s
	# A village and its yard take all the ground around them.
	for d in [0]+G.STEPS:
		if s.landmarks.has(cell+d) and s.landmarks[cell+d].id>=Landmarks.CULTURE:return false
	return s.land.get(cell)=="" and not s.sites.has(cell) and not town.footprints.has(cell) and not s.get("burns",{}).has(cell) and not s.get("foreign",{}).get(cell,false) and Terrain.passable(s,cell)

static func sound(s:Dictionary,g:Dictionary) -> bool:
	if g.has("outside") and not is_same(g.outside,true):return false
	if g.has("hurt")!=g.has("mend"):return false
	return not g.has("hurt") or (g.hurt is int and g.hurt>0 and g.hurt<HEALTH[g.rank] and g.mend is int and g.mend>0)

static func valid(s:Dictionary) -> bool:
	if not s.get("graves",[]) is Array:return false
	for body in s.get("graves",[]):
		if not body is Dictionary or body.size()!=8+int(body.has("trade")) or not s.land.has(body.get("cell")):return false
		# Somebody of a town that has fallen, and what they did there.
		if body.has("trade") and not body.trade is String:return false
		if not body.get("at") is Vector2 or not body.at.is_finite() or body.at.length()>3.:return false
		for field in ["side","origin","face","since","bones","gone"]:
			if not body.get(field) is int:return false
		if absi(body.side)!=1 or body.origin<0 or body.origin>4 or body.since<0 or body.since>s.tick:return false
		if body.bones<=body.since or body.gone<=body.bones or body.gone<=s.tick:return false
	return true
