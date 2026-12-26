extends RefCounted

const G=preload("grid.gd")
const Terrain=preload("terrain.gd")
const Peoples=preload("communities.gd")
const LEVELS:=["Easy","Medium","Hard"]
const DEFAULT:=[{"culture":-1,"level":1}]
const COLOURS:=["#ed5838","#3ac9dd","#ad79ef","#ffcb47","#72d05c"]
const SHARED:=["land","terrain","rise","earth","levelled","deposits","fields","stumps","regrowth",
	"fish","harbours","rock_left","dens","wildlife","camps","hinterland"]

static func valid(orders:Variant) -> bool:
	if not orders is Array or orders.size() not in range(1,5):return false
	for order in orders:
		if not order is Dictionary or not order.get("culture") is int or not order.get("level") is int:return false
		if order.culture not in range(-1,Peoples.NAMES.size()) or order.level not in range(3):return false
	return true

# Reserve the explicit choices before drawing without replacement.
static func draw(orders:Array,player:int) -> Array:
	var pool:=range(Peoples.NAMES.size())
	pool.erase(player)
	for order in orders:pool.erase(order.culture)
	var outcome:=orders.duplicate(true)
	for order in outcome:
		if order.culture<0:order.culture=pool.pop_at(randi_range(0,pool.size()-1))
	return outcome

# Choose dry clearings on the same connected landmass. Favour the inner
# side of each headland and maximize separation between opponents.
static func survey(s:Dictionary) -> void:
	var reachable:={G.HOME:true}
	var wave:=[G.HOME]
	var edge:=[]
	for n in wave:
		var coast:=false
		for d in G.STEPS:
			var p:int=n+d
			if not s.land.has(p):
				coast=true
			elif not reachable.has(p) and Terrain.crossing(s,n,p) and Terrain.passable(s,p):
				reachable[p]=true
				wave.append(p)
		if coast:edge.append(n)
	var depth:={}
	for cell in edge:depth[cell]=0
	for n in edge:
		if depth[n]>=6:continue
		for d in G.STEPS:
			if s.land.has(n+d) and not depth.has(n+d):
				depth[n+d]=depth[n]+1
				edge.append(n+d)
	s.camps=[]
	var preferred:int=[20,23,26][s.options["size"]]
	for i in s.options.opponents:
		var best:=-1
		var highest:=-INF
		for n in reachable:
			var room:int=depth.get(n,7)
			if room<3:continue
			var distance:=G.hops(n,G.HOME)
			var space:=distance
			for hall in s.camps:space=mini(space,G.hops(n,hall))
			var score:=minf(space,19)*100.-absi(distance-preferred)*3.+room*4.
			score+=posmod(hash(Vector2i(n,s.seed)),1000)*.001
			if score>highest:
				best=n
				highest=score
		assert(best>=0)
		s.camps.append(best)
		for n in G.within(best,5):
			if not s.land.has(n):continue
			for k in 6:
				var f:=Terrain.face(n,k)
				if s.terrain[f]!=Terrain.WATER:s.terrain[f]=Terrain.MEADOW

static func stock(s:Dictionary) -> void:
	s.rock_left={}
	for hall in s.camps:
		for n in G.within(hall,3):
			if s.land.has(n):s.land[n]=""
		var stone:=false
		for d in G.FAN:
			var p:int=hall+4*d
			var q:int=p+G.FAN[(G.FAN.find(d)+2)%6]
			if not Terrain.meadow(s,p) or not Terrain.meadow(s,q):continue
			s.land[p]="tree" if stone else "rock"
			s.land[q]=s.land[p]
			stone=true

static func bind(s:Dictionary,world:Dictionary) -> void:
	for field in SHARED:s[field]=world[field]

# Points around a building with their distance, nearest first. They depend
# on the grid alone.
static var discs:={}
static func disc(post:int,reach:int) -> Array:
	var key:=Vector2i(post,reach)
	if not discs.has(key):
		var cells:=PackedInt32Array(G.within(post,reach))
		var steps:=PackedByteArray()
		for n in cells:steps.append(G.hops(n,post))
		discs[key]=[cells,steps]
	return discs[key]

static func strongholds(town) -> Dictionary:
	var posts:={}
	if town.s.has("lost"):return posts
	for n in G.halls(town.s):posts[n]=town.hall_reach(n)
	for n in town.havens():posts[n]=town.Harbours.REACH
	var manned:={}
	for g in town.s.guards:
		if not g.path and not g.has("replacing") and not g.has("sea"):manned[g.station]=true
	# The last defender may lie before the gate while the enemy walks in.
	for n in town.s.sites:
		var b:Dictionary=town.s.sites[n]
		if b.has("beds") and (manned.has(n) or b.has("secured")) and b.ready and not b.closing and not b.has("captor"):posts[n]=town.Garrison.holds(town.s,n,1)
	return posts

# RttR world/TerritoryRegion.cpp: a point belongs to the nearest manned
# military building of all players, whoever built first. At equal distance
# it stays with the one who has it. What stands on land that changes hands
# goes over to the new owner (charter.gd, forfeit). earlier holds the land of
# a town that has already given up a building in this step.
static func reconcile(players:Array,earlier:=[]) -> void:
	var posts:=players.map(strongholds)
	var world=players.front()
	if earlier or world.garrisoned!=posts:
		world.garrisoned=posts
		divide(players,posts,earlier)
	visit(players)

static func divide(players:Array,posts:Array,earlier:Array) -> void:
	var weights:=PackedByteArray()
	weights.resize(G.COUNT)
	weights.fill(255)
	var owners:=PackedByteArray()
	owners.resize(G.COUNT)
	var land:Dictionary=players[0].s.land
	for i in players.size():
		var before:Dictionary=players[i].territory
		for post in posts[i]:
			var field:=disc(post,posts[i][post])
			var cells:PackedInt32Array=field[0]
			var steps:PackedByteArray=field[1]
			for k in cells.size():
				var n:=cells[k]
				var way:=steps[k]
				if way>weights[n] or not land.has(n):continue
				if way==weights[n] and (owners[n]==i or not before.has(n)):continue
				weights[n]=way
				owners[n]=i
	var claims:=[]
	for i in players.size():claims.append({})
	for n in land:
		if weights[n]<255:claims[owners[n]][n]=true
	var all:={}
	for i in players.size():all.merge(posts[i])
	var moved:=[]
	for i in players.size():
		var town=players[i]
		town.enemies=all.duplicate()
		for n in posts[i]:town.enemies.erase(n)
		town.excluded={}
		town.forts={}
		for k in players.size():
			if k==i:continue
			town.excluded.merge(claims[k])
			for n in posts[k]:
				if players[k].s.sites.get(n,{}).has("beds"):town.forts[n]=true
		var held:Dictionary=earlier[1] if earlier and is_same(earlier[0],town) else town.territory
		if town.territory!=claims[i]:town.set_claim(claims[i])
		moved.append(held)
	# Everybody knows the new border before the first house changes hands.
	for i in players.size():
		var town=players[i]
		if town.s.has("lost"):continue
		for n in moved[i]:
			if town.territory.has(n):continue
			town.forfeit(moved[i],players)
			town.clear_ruins()
			break

# What stands on the ground of the others: true where nobody passes, false
# on their roads. Recount a town only after a change there.
static func visit(players:Array) -> void:
	var fresh:=false
	for town in players:
		if town.counted==town.revision:continue
		town.counted=town.revision
		fresh=true
		var taken:={}
		# Of a town whose Hall was taken only the fires are left.
		var gone:bool=town.s.sites[G.home(town.s)].has("taken")
		for group in [town.s.get("burns",{})] if gone else [town.footprints,town.s.sites,town.s.get("burns",{}),town.entrances]:
			for n in group:taken[n]=true
		for n in town.s.landmarks:
			if town.Landmarks.blocks(town.s,n):taken[n]=true
		for n in town.s.roads:taken[n]=false
		town.taken=taken
	if not fresh:return
	for i in players.size():
		var others:={}
		for k in players.size():
			if k!=i:others.merge(players[k].taken)
		players[i].s.foreign=others
	players[0].revision+=1
	players[0].counted=players[0].revision
