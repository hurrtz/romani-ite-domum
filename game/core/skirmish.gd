extends RefCounted

# A fight before a gate, man against man, until one side has nobody left
# (RttR figures/nofAttacker.cpp, nofDefender.cpp). Two walk out to a free
# spot, one of them dies there, and the winner takes on the next. Before a
# large place several pairs fight at once; that is our own.
# A side is {"guards","crew","s"}: who can be named, who takes part and
# whose record it is. The attackers are side -1 and come first.
const Clash:=preload("clash.gd")
const Watch:=preload("garrison.gd")
const Duel:=preload("duel.gd")
const Annals:=preload("annals.gd")
const Mettle:=preload("mettle.gd")
const G:=Clash.G

static func fresh() -> Dictionary:
	return {"duels":[],"spots":{}}

# Whoever comes takes a place in sight of the gate, on the side they came
# from, and stays there until it is their turn.
static func gather(ground,flag:int,fight:Dictionary,who:int,ids:Array,from:int) -> void:
	var toward:=G.ground(G.offset(from)-G.offset(flag))
	var places:=Clash.ring(ground,flag,fight.spots.values(),toward if toward else Vector2.DOWN,ids.size(),fight.duels.map(func(d):return d.at))
	for i in ids.size():fight.spots[Vector2i(who,ids[i])]=places[i]

static func side(town,crew:Array) -> Dictionary:
	return {"guards":town.s.guards,"crew":crew,"s":town.s,"town":town}

# In a tortoise the first hit of a fight glances off everybody's shield
# (research.gd). The fight remembers who has used that up.
static func shield(fight:Dictionary,s:Dictionary,who:int,id:int) -> int:
	if not Clash.Research.has(s,"tortoise"):return 0
	var key:=Vector2i(who,id)
	if key in fight.get("spent",[]):return 0
	if not fight.has("spent"):fight.spent=[]
	fight.spent.append(key)
	return 1

# Crossbows on the wall hit whoever steps forward first (research.gd). Nobody
# dies of that alone.
static func shoot(fight:Dictionary,a:Dictionary,id:int,now:int) -> void:
	fight.shot=[id,now]
	var left:=Clash.health(a.guards[id])
	if left>1:Clash.wound(a.s,now,a.guards[id],left-1)

# How many pairs have room at once.
static func room(kind:String) -> int:
	return 3 if kind=="hall" else 1+Watch.Book.GARRISONS.get(kind,{}).get("capacity",0)/4

static func health(a:Dictionary,b:Dictionary,d:Dictionary) -> Vector2i:
	return Vector2i(Clash.health(a.guards[d.a]),Clash.health(b.guards[d.b]))

static func result(a:Dictionary,b:Dictionary,d:Dictionary) -> Vector2i:
	var strong:=health(a,b,d)
	var cover:int=d.get("cover",0)
	var left:=Clash.outcome(d.key,strong.x+(cover&1),strong.y+(cover>>1),d.get("odds",Clash.EVEN))
	return Vector2i(mini(left.x,strong.x),mini(left.y,strong.y))

static func plan(a:Dictionary,b:Dictionary,d:Dictionary) -> Dictionary:
	return Duel.plan(d.key,result(a,b,d).x>0,[a.guards[d.a].get("origin",a.s.culture),b.guards[d.b].get("origin",b.s.culture)])

static func spot_of(fight:Dictionary,who:int,id:int) -> Vector2:
	return fight.spots.get(Vector2i(who,id),Vector2.INF)

# Attackers stand in the open. The defenders are spared the weather when
# their gate lies near a working bathhouse.
static func odds(ground,place:int,a:Dictionary,b:Dictionary,one:int,two:int,sheltered:bool) -> int:
	if not ground:return Clash.EVEN
	return Mettle.odds(ground.s,place,a.guards[one].get("origin",a.s.culture),b.guards[two].get("origin",b.s.culture),sheltered)

# `place` is the building or village they fight for. One tick. → -1 once the defenders are gone, 1 once the attackers are, 0 while it goes on.
static func step(ground,flag:int,fight:Dictionary,a:Dictionary,b:Dictionary,pairs:int,now:int,place:=Mettle.NOWHERE,sheltered:=false) -> int:
	for d in fight.duels.duplicate():
		if now<d.since+Duel.TICKS:continue
		var left:=result(a,b,d)
		var fell:int=d.since+Duel.deadly(plan(a,b,d))
		fight.duels.erase(d)
		finish(ground,flag,fight,d,now,fell,[a,b] if left.x else [b,a],[-1,1] if left.x else [1,-1],maxi(left.x,left.y))
	var ready:=[unpaired(fight,a.crew,-1),unpaired(fight,b.crew,1)]
	if ready[0] and ready[1] and not fight.has("shot") and Clash.Research.has(b.s,"crossbows"):shoot(fight,a,ready[0][0],now)
	while fight.duels.size()<pairs and ready[0] and ready[1]:
		var one:int=ready[0].pop_front()
		var two:int=ready[1].pop_front()
		var pairs_at:Array=fight.duels.map(func(d):return d.at)
		var taken:=[]
		for key in fight.spots:
			if key not in [Vector2i(-1,one),Vector2i(1,two)]:taken.append(fight.spots[key])
		var cover:=shield(fight,a.s,-1,one)+2*shield(fight,b.s,1,two)
		a.guards[one].outside=true
		b.guards[two].outside=true
		fight.duels.append({"a":one,"b":two,"at":Clash.spot(ground,flag,pairs_at,taken) if ground else Vector2.ZERO,"since":now,
			"key":absi(hash([a.s.seed,now,flag,one,two])),
			"from":spot_of(fight,-1,one),"out":spot_of(fight,1,two)})
		var share:=odds(ground,place,a,b,one,two,sheltered)
		if share!=Clash.EVEN:fight.duels[-1].odds=share
		if cover:fight.duels[-1].cover=cover
		fight.spots.erase(Vector2i(-1,one))
		fight.spots.erase(Vector2i(1,two))
	if fight.duels:return 0
	return -1 if not b.crew else 1 if not a.crew else 0

# Whoever is outside already goes on before the next one comes out.
static func unpaired(fight:Dictionary,crew:Array,who:int) -> Array:
	var key:="a" if who<0 else "b"
	var busy:Array=fight.duels.map(func(d):return d[key])
	var ids:=crew.filter(func(id):return id not in busy)
	return ids.filter(func(id):return fight.spots.has(Vector2i(who,id)))+ids.filter(func(id):return not fight.spots.has(Vector2i(who,id)))

# The town whose map the fight is on keeps the body. A contest between two
# islands has no map.
static func finish(ground,flag:int,fight:Dictionary,d:Dictionary,now:int,fell:int,sides:Array,signs:Array,left:int) -> void:
	var ids:=[d.a if signs[0]<0 else d.b,d.b if signs[0]<0 else d.a]
	var winner:Dictionary=sides[0].guards[ids[0]]
	var loser:Dictionary=sides[1].guards[ids[1]]
	if ground:Clash.lay(ground.s,flag,d.at,fell,signs[1],loser.get("origin",sides[1].s.culture),Watch.identity(sides[1].s,loser))
	# Honours raise the rank, not the strength left for the next duel.
	if winner.rank<Watch.TOP and Clash.Research.has(sides[0].s,"honours"):winner.rank+=1
	Clash.wound(sides[0].s,now,winner,left)
	winner.wins+=1
	fight.spots[Vector2i(signs[0],ids[0])]=d.at
	if sides[0].has("town"):Annals.count(sides[0].s,"beaten")
	sides[1].crew.erase(ids[1])
	if sides[1].has("town"):Clash.slay(sides[1].town,loser)
	else:loser.dead=true

# Everybody still standing goes back inside or home.
static func over(fight:Dictionary,sides:Array,now:int) -> void:
	for one in sides:
		for id in one.crew:
			var g:Dictionary=one.guards[id]
			if g.has("outside") and one.has("town") and not g.has("away") and not G.hub(one.s,g.station) and not Watch.invited(one.s,g.station):g.arrived=now
			g.erase("outside")
	fight.duels.clear()
	fight.spots.clear()
	fight.erase("spent")
	fight.erase("shot")

static func valid(fight,a:Dictionary,b:Dictionary,pairs:int,now:int) -> bool:
	if not fight is Dictionary or fight.size()!=2+int(fight.has("spent"))+int(fight.has("shot")) or not fight.get("duels") is Array or not fight.get("spots") is Dictionary:return false
	if fight.duels.size()>pairs:return false
	if fight.has("spent"):
		if not fight.spent is Array or not fight.spent:return false
		for key in fight.spent:
			if not key is Vector2i or key.x not in [-1,1] or key.y<0 or fight.spent.count(key)>1:return false
	if fight.has("shot"):
		if not fight.shot is Array or fight.shot.size()!=2 or not fight.shot[0] is int or not fight.shot[1] is int:return false
		if fight.shot[0]<0 or fight.shot[1]<0 or fight.shot[1]>now or not Clash.Research.has(b.s,"crossbows"):return false
	var used:=[{},{}]
	for d in fight.duels:
		if not d is Dictionary or d.size()!=7+int(d.has("odds"))+int(d.has("cover")) or not d.get("key") is int or d.key<0:return false
		if d.has("cover") and (not d.cover is int or d.cover<1 or d.cover>3):return false
		if d.has("odds") and (not d.odds is int or d.odds<=0 or d.odds>=1000 or d.odds==Clash.EVEN):return false
		if not d.get("since") is int or d.since<0 or d.since>now or now>=d.since+Duel.TICKS:return false
		for field in ["at","from","out"]:
			if not d.get(field) is Vector2 or is_nan(d[field].x) or is_nan(d[field].y):return false
		if not d.at.is_finite() or d.at.length()>3.:return false
		for i in 2:
			var id=d.get("ab"[i])
			var one:Dictionary=[a,b][i]
			if not id is int or id not in one.crew or used[i].has(id) or not one.guards[id].has("outside"):return false
			used[i][id]=true
	for key in fight.spots:
		if not key is Vector2i or key.x not in [-1,1] or key.y not in (a if key.x<0 else b).crew:return false
		if not fight.spots[key] is Vector2 or not fight.spots[key].is_finite():return false
	return true
