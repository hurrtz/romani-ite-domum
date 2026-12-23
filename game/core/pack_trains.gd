extends RefCounted

const Residents = preload("residents.gd")
const G = Residents.G

static func start(s: Dictionary) -> void:
	s.mules=[]
	for i in s.team: add(s,G.home(s))

static func add(s: Dictionary,hall:=G.HOME) -> void:
	s.mules.append({"id":s.mules.size(),"home":hall,"site":-1,"phase":"idle","path":[],
		"position":0.0,"since":s.tick,"tack":false})

# A traffic upgrade is earned on a real road between flags. As in
# Settlers II a busy road takes one donkey beside its carrier, each with
# one ware (RttR RoadSegment::AddDonkey); paving only adds speed.
static func capacity(s:Dictionary,lane:Dictionary) -> int:
	if lane.has("boat") or not s.markers.has(lane.line.back()):return 0
	for i in range(1,lane.line.size()):
		if s.fortified.has(G.edge(lane.line[i-1],lane.line[i])):return 1
	return 0

static func assigned(p:Dictionary) -> Array:
	if not p.has("pack"):return []
	return [p.pack]+p.get("spares",[])

static func limit(town,index:int,value:int) -> String:
	if index<0 or index>=town.s.carriers.size():return "Select a road"
	var p:Dictionary=town.s.carriers[index]
	if not town.Posts.road(town.s,p) or value< -1 or value>capacity(town.s,p):
		return "This road needs more traffic"
	p.quota=value
	assign(town)
	return ""

static func assign_to(town, p: Dictionary, animal: Dictionary, site: int) -> void:
	if p.has("pack"):
		if not p.has("spares"):p.spares=[]
		p.spares.append(animal.id)
	else:
		p.pack=animal.id
	animal.site=site
	Residents.leave(town.s,animal,"out",town.route(animal.home,site))

static func recall(town,p:Dictionary,id:int) -> void:
	var animal:Dictionary=town.s.mules[id]
	assert(animal.phase!="carry")
	Residents.recall(town,animal)
	if animal.phase=="idle":animal.site=-1
	else:animal.road=p.badge
	if id==p.pack:
		p.mule=false
		p.erase("pack")
		p.erase("hitched")
		p.erase("harness")
	else:
		p.spares.erase(id)
		if not p.spares:p.erase("spares")

# A late arrival may have been walking to the old hitch when the
# driver crossed a newly planted flag with the rest of the train.
static func displaced(town,lane:Dictionary) -> void:
	for id in lane.get("spares",[]).duplicate():
		var animal:Dictionary=town.s.mules[id]
		if animal.phase!="carry" and not lane.line.has(animal.site):
			recall(town,lane,id)

static func release(town, p: Dictionary, keep:=0) -> void:
	var ids:=assigned(p)
	while ids.size()>keep:recall(town,p,ids.pop_back())

# Hitch only the animals physically present when the carrier leaves.
static func start_trip(s:Dictionary,p:Dictionary) -> void:
	for id in assigned(p):
		var animal:Dictionary=s.mules[id]
		if animal.phase!="ready" or animal.site!=s.mules[p.pack].site:continue
		if id!=p.pack:
			if not p.has("train"):p.train=[]
			p.train.append(id)
		animal.phase="carry"
		animal.since=s.tick

static func travelling(p:Dictionary) -> Array:
	return [p.pack]+p.get("train",[]) if p.mule else []

static func returning(s:Dictionary,p:Dictionary) -> bool:
	for id in assigned(p):
		if s.mules[id].phase in ["carry","post"]:return true
	return false

static func advance(town) -> void:
	var s: Dictionary=town.s
	for animal in s.mules:
		if animal.path.is_empty():
			continue
		animal.position=Residents.distance(s,animal,1.0,Residents.PACE)
		if animal.position<animal.path.size()-1:
			continue
		animal.path=[]
		animal.position=0.0
		animal.since=s.tick
		if animal.phase=="back":
			Residents.Withdrawal.arrive(s,animal)
			animal.phase="idle"
			animal.erase("reversing")
			animal.erase("road")
			animal.site=-1
		else:
			animal.phase="ready"
	for p in s.carriers:
		hitch(s,p)

# A mule may arrive while the last foot crew is still putting down
# its load. Whichever finishes second completes the handover.
static func hitch(s: Dictionary,p: Dictionary) -> void:
	if not p.has("pack") or p.mule or p.has("staff"):
		return
	var animal: Dictionary=s.mules[p.pack]
	if animal.phase=="ready":
		p.mule=true
		p.hitched=s.tick
		if animal.tack:
			p.harness=true

static func longest(a: Dictionary,b: Dictionary) -> bool:
	if a.line.size()==b.line.size():
		return a.id<b.id
	return a.line.size()>b.line.size()

static func assign(town) -> void:
	var s: Dictionary=town.s
	var available: Array=s.mules.filter(func(m):return m.phase=="idle")
	var reserve := 0
	if s.mission.get("choice")=="caravan" and s.mission.stage=="packing":
		reserve=town.missing(s.mission.post,true).get("mule",0)
	var waiting:=[]
	for p in s.carriers:
		if not town.Posts.road(s,p):continue
		var room:=capacity(s,p)
		if p.quota>=0:room=mini(room,p.quota)
		var count:=assigned(p).size()
		if count>room and not returning(s,p):
			release(town,p,room)
		if count>=room or not town.linked.has(p.line.front()) or town.Roadworks.crosses(town.closing,p.line) or not town.open_trip(town.depot(p.line.front()),p.line.front()):
			continue
		waiting.append(p)
	waiting.sort_custom(longest)
	# Give every route a first animal before filling out longer trains.
	for seat in 3:
		for p in waiting:
			if assigned(p).size()!=seat or (p.quota>=0 and seat>=p.quota) or seat>=capacity(s,p):continue
			var pick:=nearest(town,available,p.line.front())
			if pick<0:
				# A donkey still among the goods of a warehouse joins the team.
				var hall:int=town.Warehouses.nearest(town,p.line.front(),func(hub):return town.available(hub,"mule")>reserve and town.Warehouses.reachable(town,p.line.front(),hub))
				if hall<0:continue
				s.sites[hall].stock.mule-=1
				s.team+=1
				add(s,hall)
				available.append(s.mules.back())
				pick=available.size()-1
			assign_to(town,p,available.pop_at(pick),town.Posts.station(p))
	fit(town)

# The nearest warehouse with a donkey sends one (GamePlayer.cpp:940-960).
static func nearest(town,animals:Array,flag:int) -> int:
	var best:=INF
	var pick:=-1
	for i in animals.size():
		var home:int=animals[i].home
		var trip:Dictionary=town.journey(home,flag)
		if trip.path.is_empty() or not town.open_trip(home,flag) or trip.time>=best:continue
		best=trip.time
		pick=i
	return pick

# A saddle stays with its animal when the road disappears.
static func fit(town) -> void:
	var s: Dictionary=town.s
	if not town.hall_stock("harness"):return
	var teams: Array=s.carriers.filter(func(p):return p.has("pack"))
	teams.sort_custom(longest)
	for p in teams:
		for id in assigned(p):
			var animal:Dictionary=s.mules[id]
			if animal.tack:continue
			var hall:int=town.Warehouses.nearest(town,animal.home,func(hub):return town.available(hub,"harness")>0)
			if hall<0:return
			s.sites[hall].stock.harness-=1
			s.rigged=s.get("rigged",0)+1
			animal.tack=true
			if p.mule and p.pack==id:p.harness=true
