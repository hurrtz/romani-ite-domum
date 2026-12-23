extends RefCounted

const G=preload("grid.gd")
const Terrain=preload("terrain.gd")
const Peoples=preload("communities.gd")
const LEVELS:=["Easy","Medium","Hard"]
const DEFAULT:=[{"culture":-1,"level":1}]
const COLOURS:=["#ed5838","#3ac9dd","#ad79ef","#ffcb47","#72d05c"]
const SHARED:=["land","terrain","rise","earth","levelled","deposits","fields","stumps","regrowth",
	"fish","harbours","rock_left","dens","camps","hinterland"]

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

static func reconcile(players:Array) -> void:
	var weights:={}
	var owners:={}
	var claims:=[]
	var strongholds:={}
	var occupied:={}
	for i in players.size():
		var town=players[i]
		var s:Dictionary=town.s
		var posts:={}
		for n in G.halls(s):posts[n]=town.hall_reach(n)
		for n in town.havens():posts[n]=town.Harbours.REACH
		for n in s.sites:
			if town.on_watch(n)>0:posts[n]=town.Garrison.radius(s.sites[n].kind,1)
		strongholds.merge(posts)
		# Protect existing sites, doorways and roads when two claims meet.
		var fixed:Dictionary=town.footprints.duplicate()
		for group in [s.roads,s.sites,s.get("burns",{}),town.entrances]:
			for n in group:fixed[n]=true
		for n in fixed:occupied[n]=i
		for site in s.sites.values():
			for task in ["harvest","cutting","tending","farming"]:
				if site.has(task):occupied[site[task].trail.back()]=i
		for n in s.landmarks:
			if town.Landmarks.blocks(s,n):occupied[n]=i
		for post in posts:
			for n in G.within(post,posts[post]):
				if not s.land.has(n):continue
				var distance:=G.hops(n,post)
				if distance<weights.get(n,100):
					weights[n]=distance
					owners[n]=i
		claims.append({})
	for n in owners:
		owners[n]=occupied.get(n,owners[n])
		claims[owners[n]][n]=true
	for i in players.size():
		var town=players[i]
		town.enemies=strongholds.duplicate()
		for n in town.s.sites:town.enemies.erase(n)
		town.s.foreign={}
		for n in occupied:
			if occupied[n]!=i:town.s.foreign[n]=not players[occupied[n]].s.roads.has(n)
		town.excluded={}
		for n in owners:
			if owners[n]!=i:town.excluded[n]=true
		# Towns already refresh their own construction and harvest indexes.
		# A change at a distant workshop need only invalidate the shared view.
		if town.territory!=claims[i]:
			town.set_claim(claims[i])
		elif i==0:town.revision+=1
