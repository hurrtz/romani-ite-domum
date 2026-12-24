extends RefCounted

# Settlers II: a harbour is a storehouse on a harbour point of the map. It
# holds land of its own, gathers goods and people for other coasts and sends
# expeditions (RttR buildings/nobHarborBuilding.cpp).
const G=preload("grid.gd")
const Lots=preload("building_sites.gd")
const Ground=preload("terrain.gd")
const Book=preload("catalog.gd")
const Trades=preload("trades.gd")
const Residents=preload("residents.gd")
const Warehouses=preload("warehouses.gd")
const Ships=preload("ships.gd")
const Artifacts=preload("artifacts.gd")
const Research=preload("research.gd")
const KIND:="harbour"
# RttR gives every coast of 32 points or more one harbour point per 64, each
# as far from the others as it can be (mapGenerator/Harbors.cpp:73-110,
# Harbors.h:38). A map here holds one island, so a lone point would leave an
# expedition nowhere to go: two at least.
const PER_POINT:=64
const LEAST:=2
const APART:=8
# Nobody else's land within four points (GameWorldBase::isHarborPointFree).
# A village that has not joined holds its own point only.
const CLEAR:=4
# HARBOR_RADIUS (gameData/MilitaryConsts.h), also for a site founded from
# the sea.
const REACH:=8
# getNumScoutsExpedition without the addon.
const SCOUTS:=3
const VOYAGE:="voyage"
# Orders are looked over every 5 ticks; new ones are placed as often as a
# warehouse collects (STORE_INTERVAL, 80 game frames).
const ROUND:=5
const ORDER_TICKS:=15

# Points -----------------------------------------------------------------

static func inside(cell:int) -> bool:
	var x:=posmod(cell,G.SIDE)
	var y:=cell/G.SIDE
	return cell>=0 and x>0 and x<G.SIDE-1 and y>0 and y<G.SIDE-1

# The sea around the island, never a lagoon: 2 in open water, 1 beside land.
static func sea(s:Dictionary) -> PackedByteArray:
	var open:=PackedByteArray()
	open.resize(G.COUNT)
	var start:=-1
	for x in range(1,G.SIDE-1):
		if not s.land.has(x+G.SIDE):
			start=x+G.SIDE
			break
	if start<0:return open
	var front:=[start]
	open[start]=2
	while front:
		var next:=[]
		for cell in front:
			for d in G.FAN:
				var n:int=cell+d
				if not inside(n) or open[n]:continue
				if s.land.has(n):
					open[cell]=1
					continue
				open[n]=2
				next.append(n)
		front=next
	return open

# Where a ship lies beside this point.
static func dock(open:PackedByteArray,cell:int) -> int:
	for ring in [G.FAN,G.RING]:
		for d in ring:
			var n:int=cell+d
			if inside(n) and open[n]:return n
	return -1

# Level, dry ground beside the water, with room for a castle and its flag.
static func fit(s:Dictionary,open:PackedByteArray,cell:int) -> bool:
	if s.land[cell] not in ["","tree"] or Ground.quality(s,cell)!=Ground.Point.BUILD or not Lots.seaside(s,cell) or dock(open,cell)<0:return false
	for place in s.get("landmarks",{}):
		if G.hops(cell,place)<=(CLEAR if s.landmarks[place].id>=Lots.VILLAGE else 2):return false
	var h:int=s.rise[cell]
	for d in G.FAN:
		var n:int=cell+d
		if s.land.get(n) in ["rock","field","gate","cairn"] or s.sites.has(n) or Lots.village(s,n):return false
		if s.land.has(n) and absi(s.rise[n]-h)>3*Lots.ALTITUDE:return false
	for d in G.RING:
		var n:int=cell+d
		if s.sites.has(n):return false
		if s.land.has(n) and absi(s.rise[n]-h)>2*Lots.ALTITUDE:return false
	return faces(s,cell).size()>0

# The sides that have room for the flag and for the walls behind.
static func faces(s:Dictionary,cell:int) -> Array:
	return preload("entrances.gd").PREFERENCE.filter(func(face):
		var flag:int=cell+face
		if not Lots.flag_ground(s,flag) or not Lots.approach(s,cell,flag):return false
		return Lots.wings(cell,Lots.Size.LARGE,face).all(func(n):return s.land.has(n) and Lots.flag_ground(s,n)))

static func survey(s:Dictionary) -> Array:
	var open:=sea(s)
	var shore:=0
	var fits:=[]
	for cell in s.land:
		if Lots.wet_faces(s,cell)>0:shore+=1
		elif fit(s,open,cell):fits.append(cell)
	fits.sort()
	var chosen:=[]
	var gap:={}
	for cell in fits:gap[cell]=G.hops(cell,G.HOME)
	for i in maxi(LEAST,shore/PER_POINT):
		var best:=-1
		for cell in fits:
			if best<0 or gap[cell]>gap[best]:best=cell
		if best<0 or gap[best]<APART:break
		chosen.append(best)
		for cell in fits:gap[cell]=mini(gap[cell],G.hops(cell,best))
	chosen.sort()
	return chosen

# A new map: choose the points and keep trees off them.
static func start(s:Dictionary) -> void:
	s.harbours=survey(s)
	s.ships=[]
	for cell in s.harbours:
		for d in [0]+G.FAN+G.RING:
			if s.land.get(cell+d)=="tree":s.land[cell+d]=""

static func points(s:Dictionary) -> Array:
	return s.get("harbours",[])

static func ports(s:Dictionary) -> Array:
	return s.get("stores",[]).filter(func(cell):return s.sites[cell].kind==KIND)

# The flag a harbour would get on this point from the sea, or -1.
static func plot(town,cell:int) -> int:
	var s:Dictionary=town.s
	if cell not in points(s) or s.sites.has(cell) or s.roads.has(cell) or G.occupied(s,cell):return -1
	if town.territory.has(cell) and not town.can_build(cell,KIND,false):
		var link:Array=town.Entrances.plan(town,cell,false,town.Entrances.AUTO,KIND)
		if link.size()>1 and (s.markers.has(link[-1]) or not town.Streets.flag_issue(town,link[-1])):return link[-1]
	if town.excluded and G.within(cell,4).any(func(n):return town.excluded.has(n)):return -1
	# isHarborPointFree: nobody else's land within four points. Border
	# stones do not matter to a ship: the new harbour moves them outwards.
	for place in s.get("landmarks",{}):
		var e:Dictionary=s.landmarks[place]
		if e.id>=Lots.VILLAGE and not town.Allies.ours(s,e) and G.hops(cell,place)<=CLEAR:return -1
	if Lots.capacity(s,cell)<Lots.Size.LARGE:return -1
	var busy:={}
	for trail in town.field_trips().values():
		for n in trail:busy[n]=true
	if s.land[cell]!="" or busy.has(cell) or town.footprints.has(cell) or town.entrances.has(cell):return -1
	for face in faces(s,cell):
		var free:=func(n):return s.land.get(n)=="" and not G.occupied(s,n) and not s.roads.has(n) and not s.get("landmarks",{}).has(n) and not busy.has(n) and not town.footprints.has(n) and not town.entrances.has(n)
		if free.call(cell+face) and Lots.spacing(s,cell+face) and Lots.wings(cell,Lots.Size.LARGE,face).all(free):return cell+face
	return -1

static func vacant(town,here:=-1) -> Array:
	return points(town.s).filter(func(cell):return cell!=here and plot(town,cell)>=0)

# Expeditions ------------------------------------------------------------

static func crew_of(task:String) -> Array:
	if task=="colony":return Trades.builders(KIND)
	var scouts:=[]
	for i in SCOUTS:scouts.append("Scout")
	return scouts

# What is left over when the harbour stands is the colony's first store.
static func cargo_of(s:Dictionary,task:String) -> Dictionary:
	if task!="colony":return {}
	var cargo:Dictionary=Book.COST[KIND].duplicate()
	if Research.has(s,"settlers"):
		for good in cargo:cargo[good]*=2
	return cargo

static func is_port(s:Dictionary,cell:int) -> bool:
	return s.sites.has(cell) and s.sites[cell].kind==KIND and s.sites[cell].ready and not s.sites[cell].closing

static func prepare(town,cell:int,task:String) -> String:
	var s:Dictionary=town.s
	if not is_port(s,cell):return "Choose a finished harbour"
	if task not in ["colony","explore"]:return "Choose an expedition"
	var b:Dictionary=s.sites[cell]
	if b.has(task):return "This harbour is already preparing one"
	b[task]={"goods":{},"crew":[]}
	muster(town,cell)
	return ""

static func cancel(town,cell:int,task:String) -> String:
	var b:Dictionary=town.s.sites.get(cell,{})
	if not b.has(task):return "There is no expedition to cancel"
	town.receive(b,b[task].goods)
	for id in b[task].crew:dismiss(town,id,cell)
	b.erase(task)
	return ""

# Whoever has arrived moves in, whoever is still on the way turns round.
static func dismiss(town,id:int,cell:int) -> void:
	var p:Dictionary=town.s.people[id]
	if p.phase=="ready":settle(town.s,p,cell)
	else:Residents.recall(town,p)

static func settle(s:Dictionary,p:Dictionary,cell:int) -> void:
	Residents.move_in(s,p,cell)
	Residents.home(s,p)

static func complete(s:Dictionary,cell:int,task:String) -> bool:
	var b:Dictionary=s.sites[cell]
	if not b.has(task) or b[task].crew.size()<crew_of(task).size():return false
	var cargo:=cargo_of(s,task)
	for good in cargo:
		if b[task].goods.get(good,0)<cargo[good]:return false
	return b[task].crew.all(func(id):return s.people[id].phase=="ready")

static func gathered(s:Dictionary,cell:int,task:String) -> String:
	var b:Dictionary=s.sites[cell]
	if not b.has(task):return ""
	if complete(s,cell,task):return "Waiting for a ship" if s.get("ships",[]) else "Ready. A shipyard has to build a ship"
	var parts:=[]
	var cargo:=cargo_of(s,task)
	for good in cargo:parts.append("%d/%d %s"%[b[task].goods.get(good,0),cargo[good],Book.GOODS[good].to_lower()])
	var here:int=b[task].crew.filter(func(id):return s.people[id].phase=="ready").size()
	parts.append("%d/%d %s"%[here,crew_of(task).size(),"builders" if task=="colony" else "scouts"])
	return ", ".join(parts)

# Goods come out of the harbour's own stock, or by road from the nearest
# warehouse (nobHarborBuilding::orderExpeditionWares, every 210 frames).
static func muster(town,cell:int) -> void:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	for task in ["colony","explore"]:
		if not b.has(task):continue
		var e:Dictionary=b[task]
		var cargo:=cargo_of(s,task)
		for good in cargo:
			var lack:int=cargo[good]-e.goods.get(good,0)
			var take:=mini(lack,town.available(cell,good))
			if take>0:
				b.stock[good]-=take
				e.goods[good]=e.goods.get(good,0)+take
				lack-=take
			lack-=town.incoming(cell,good)
			while lack>0 and fetch(town,cell,good):lack-=1
		var roles:=crew_of(task)
		if e.crew.size()>=roles.size():continue
		var pool=town.Hiring.new(s)
		while e.crew.size()<roles.size():
			var seat:int=e.crew.size()
			var found:Array=pool.call_up(town,cell,[roles[seat]],VOYAGE,seat)
			if not found:break
			e.crew.append(found[0])

static func fetch(town,cell:int,good:String) -> bool:
	if town.s.freight.size()>=town.manifest_limit():return false
	var from:=Warehouses.nearest(town,cell,func(hub):return hub!=cell and town.available(hub,good)>0 and town.can_ship(hub,cell),true)
	if from<0:return false
	town.request(from,cell,good)
	return true

# Trade between coasts ---------------------------------------------------

# Everything in hand for one coast: goods, people and soldiers.
static func load_of() -> Dictionary:
	return {"goods":{},"people":[],"guards":[]}

static func size(cargo:Dictionary) -> int:
	return cargo.goods.values().reduce(func(a,b):return a+b,0)+cargo.people.size()+cargo.guards.size()

# Harbours joined by road or ferry trade by road.
static func coasts(town) -> Array:
	var groups:=[]
	for cell in ports(town.s):
		if not town.connected(cell):continue
		var home:=groups.filter(func(g):return town.can_ship(cell,g[0]))
		if home:home[0].append(cell)
		else:groups.append([cell])
	return groups

static func hubs_of(town,port:int) -> Array:
	return G.hubs(town.s).filter(func(hub):return hub==port or town.can_ship(hub,port))

static func spare(town,hub:int,key:String) -> int:
	if Warehouses.rule(town.s,hub,key)&Warehouses.COLLECT:return 0
	return Warehouses.at_home(town.s,hub,key).size() if key.begins_with(Warehouses.JOB) else town.available(hub,key)

static func supply(town,port:int,key:String) -> int:
	var total:=0
	for hub in hubs_of(town,port):total+=spare(town,hub,key)
	return total

# What nobody on this coast can give: goods for building sites, workshops
# and garrisons, soldiers for the garrisons and people whose tool is missing,
# and whatever a warehouse is told to collect.
static func wants(town,group:Array) -> Dictionary:
	var s:Dictionary=town.s
	var result:={}
	var here:=hubs_of(town,group[0])
	var add:=func(cell:int,key:String,n:int) -> void:
		if n<=0 or here.any(func(hub):return spare(town,hub,key)>0):return
		var port:int=group[0]
		for other in group:
			if town.shipment(other,cell).time<town.shipment(port,cell).time:port=other
		if not result.has(port):result[port]={}
		result[port][key]=result[port].get(key,0)+n
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.closing or b.has("captor") or not town.connected(cell):continue
		if G.hub(s,cell):
			if cell not in here:continue
			for key in b.get("rules",{}):
				if b.rules[key]&Warehouses.COLLECT:add.call(cell,key,1)
			for task in ["colony","explore"]:
				if not b.has(task):continue
				var cargo:=cargo_of(s,task)
				for good in cargo:add.call(cell,good,cargo[good]-b[task].goods.get(good,0)-town.incoming(cell,good))
			continue
		if not town.can_ship(cell,group[0]):continue
		if b.has("beds") and b.ready:add.call(cell,Warehouses.SOLDIER,b.beds-town.Garrison.roster(s,cell,true).size())
		if b.paused:continue
		var lack:Dictionary=town.missing(cell,true)
		for good in lack:
			if Book.GOODS.has(good) and town.Emergency.allows(s,cell,good) and town.source_for(cell,good)<0:add.call(cell,good,lack[good])
		if b.has("lacking"):
			for role in town.Assignments.jobs(b):
				if Trades.KIT.get(role,"")==b.lacking:add.call(cell,Warehouses.JOB+role,1)
	return result

# Already ordered, on a quay or at sea for this coast.
static func pending(s:Dictionary,group:Array) -> Dictionary:
	var total:={}
	var add:=func(cargo:Dictionary) -> void:
		for good in cargo.goods:total[good]=total.get(good,0)+cargo.goods[good]
		for id in cargo.people:
			var key:=Warehouses.key_of(s.people[id])
			total[key]=total.get(key,0)+1
		if cargo.guards:total[Warehouses.SOLDIER]=total.get(Warehouses.SOLDIER,0)+cargo.guards.size()
	for cell in ports(s):
		var b:Dictionary=s.sites[cell]
		for goal in b.get("orders",{}):
			if goal not in group:continue
			for key in b.orders[goal]:total[key]=total.get(key,0)+b.orders[goal][key]
		for goal in b.get("quay",{}):
			if goal in group:add.call(b.quay[goal])
	for ship in s.get("ships",[]):
		if ship.task=="trade" and ship.goal in group:add.call(ship.cargo)
	return total

static func order(town) -> void:
	var s:Dictionary=town.s
	if ports(s).size()<2:return
	var groups:=coasts(town)
	if groups.size()<2:return
	for group in groups:
		var need:=wants(town,group)
		if not need:continue
		var due:=pending(s,group)
		for port in need:
			for key in need[port]:
				var n:int=need[port][key]
				var known:=mini(n,due.get(key,0))
				due[key]=due.get(key,0)-known
				n-=known
				while n>0:
					# The nearest coast that has any to spare.
					var from:=-1
					var most:=0
					for other in groups:
						if other==group:continue
						var promised:=0
						for cell in other:
							for goal in s.sites[cell].get("orders",{}):promised+=s.sites[cell].orders[goal].get(key,0)
						var left:=supply(town,other[0],key)-promised
						if left<=0:continue
						for cell in other:
							if from<0 or G.hops(cell,port)<G.hops(from,port):
								from=cell
								most=left
					if from<0:break
					var b:Dictionary=s.sites[from]
					if not b.has("orders"):b.orders={}
					if not b.orders.has(port):b.orders[port]={}
					var m:=mini(n,most)
					b.orders[port][key]=b.orders[port].get(key,0)+m
					n-=m

# Take what was ordered out of the stock and set it on the quay. The rest
# comes by road from the other warehouses on this coast.
static func forward(town,cell:int) -> void:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	var coming:={}
	for goal in b.get("orders",{}).keys():
		if not is_port(s,goal) or town.can_ship(cell,goal):
			b.orders.erase(goal)
			continue
		for key in b.orders[goal].keys():
			var n:int=b.orders[goal][key]
			var people:bool=key.begins_with(Warehouses.JOB)
			var home:=Warehouses.at_home(s,cell,key) if people else []
			var take:=mini(n,home.size() if people else town.available(cell,key))
			if take>0:
				if not b.has("quay"):b.quay={}
				if not b.quay.has(goal):b.quay[goal]=load_of()
				var cargo:Dictionary=b.quay[goal]
				if not people:
					b.stock[key]-=take
					cargo.goods[key]=cargo.goods.get(key,0)+take
				for p in home.slice(0,take):
					if p.has("station"):
						p.sea=true
						cargo.guards.append(p.id)
					else:
						p.phase="ready"
						p.duty=VOYAGE
						p.role=p.trade
						p.seat=0
						p.site=cell
						p.since=s.tick
						cargo.people.append(p.id)
				n-=take
			if not coming.has(key):coming[key]=on_road(town,cell,key)
			while coming[key]<n and send(town,cell,key):coming[key]+=1
			n=mini(n,coming[key])
			coming[key]-=n
			if n>0:b.orders[goal][key]=n
			else:b.orders[goal].erase(key)
		if not b.orders[goal]:b.orders.erase(goal)
	if b.has("orders") and not b.orders:b.erase("orders")
	for goal in b.get("quay",{}).keys():
		if not is_port(s,goal) or town.can_ship(cell,goal):
			unload(town,cell,b.quay[goal])
			b.quay.erase(goal)
	if b.has("quay") and not b.quay:b.erase("quay")

static func on_road(town,cell:int,key:String) -> int:
	var s:Dictionary=town.s
	if not key.begins_with(Warehouses.JOB):return town.incoming(cell,key)
	if key==Warehouses.SOLDIER:return s.guards.filter(func(g):return g.station==cell and g.path).size()
	return s.people.values().filter(func(p):return p.home==cell and p.phase=="back" and Warehouses.key_of(p)==key).size()

static func send(town,cell:int,key:String) -> bool:
	if not key.begins_with(Warehouses.JOB):return fetch(town,cell,key)
	var s:Dictionary=town.s
	var from:=Warehouses.nearest(town,cell,func(hub):return hub!=cell and not Warehouses.at_home(s,hub,key).is_empty() and Warehouses.reachable(town,cell,hub))
	if from<0:return false
	Warehouses.move(town,Warehouses.at_home(s,from,key).front(),from,cell)
	return true

# Goods, people and soldiers step ashore and belong to this harbour.
static func unload(town,cell:int,cargo:Dictionary) -> void:
	var s:Dictionary=town.s
	town.receive(s.sites[cell],cargo.goods)
	for id in cargo.people:settle(s,s.people[id],cell)
	for id in cargo.guards:
		var g:Dictionary=s.guards[id]
		g.erase("sea")
		g.station=cell

# Ships wanted here: one for each expedition and for each coast.
static func calls(s:Dictionary,cell:int) -> int:
	var b:Dictionary=s.sites[cell]
	return int(complete(s,cell,"colony"))+int(complete(s,cell,"explore"))+b.get("quay",{}).size()

static func advance(town) -> void:
	var s:Dictionary=town.s
	if not s.has("ships"):return
	if s.tick%ROUND==0:
		if s.tick%ORDER_TICKS==0:order(town)
		for cell in ports(s):
			muster(town,cell)
			forward(town,cell)
		Ships.summon(town)
	Ships.advance(town)

# Founding and losing ----------------------------------------------------

# The crew goes ashore with the boards and stones. The site holds its land
# from the first day (noBuildingSite::IsHarborBuildingSiteFromSea).
static func found(town,cell:int,ship:Dictionary) -> String:
	var s:Dictionary=town.s
	var flag:=plot(town,cell)
	if flag<0:return "No room for a harbour here"
	town.put(cell,KIND,false,true,flag-cell)
	var b:Dictionary=s.sites[cell]
	var level:=float(town.Blueprint.grade(KIND))
	town.Relief.level(s,cell,b.facing,0.,level)
	b.progress=level
	b.sea=true
	b.stock=ship.cargo.goods.duplicate()
	b.crew=[]
	b.present=0
	for id in ship.cargo.people:
		var p:Dictionary=s.people[id]
		p.duty="build"
		p.site=cell
		p.kind=KIND
		p.since=s.tick
		b.present|=1<<b.crew.size()
		b.crew.append(id)
	s.roads[flag]=true
	s.markers[flag]=true
	town.reindex()
	town.notice("Town",cell,"A new colony has been founded.","done")
	return ""

# The builders of a colony stay in the harbour they have built. With the
# Skylark’s pennant a finished ship lies at the first one.
static func opened(town,cell:int) -> void:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	if Artifacts.has(s,Artifacts.PENNANT) and not s.has("pennant") and Ships.mooring(town,cell)>=0:
		s.pennant=s.tick
		Ships.launch(town,cell)
	if b.erase("sea"):
		for id in b.get("crew",[]):settle(s,s.people[id],cell)
		b.erase("crew")
		b.erase("present")

# A harbour is coming down. What lay on the quay burns with it, people and
# soldiers go back inside and leave with the others.
static func close(town,cell:int) -> void:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	for task in ["colony","explore"]:
		if not b.has(task):continue
		for id in b[task].crew:dismiss(town,id,cell)
		b.erase(task)
	for cargo in b.get("quay",{}).values():
		for id in cargo.people:settle(s,s.people[id],cell)
		for id in cargo.guards:s.guards[id].erase("sea")
	b.erase("quay")
	b.erase("orders")

# Goods on quays and aboard ships are still the town's.
static func afloat(s:Dictionary,good:String) -> int:
	var total:=0
	for cell in ports(s):
		var b:Dictionary=s.sites[cell]
		for task in ["colony","explore"]:total+=b.get(task,{}).get("goods",{}).get(good,0)
		for cargo in b.get("quay",{}).values():total+=cargo.goods.get(good,0)
	for ship in s.get("ships",[]):total+=ship.cargo.goods.get(good,0)
	return total

# Saves ------------------------------------------------------------------

static func valid(s:Dictionary,assigned:Dictionary) -> bool:
	var places=s.get("harbours")
	if not places is Array:return false
	for i in places.size():
		if not places[i] is int or not s.land.has(places[i]) or (i and places[i]<=places[i-1]):return false
	var guards:={}
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.kind==KIND and cell not in places:return false
		if b.has("sea") and (b.kind!=KIND or b.ready or not is_same(b.sea,true)):return false
		if not ["colony","explore","quay","orders"].any(func(key):return b.has(key)):continue
		if b.kind!=KIND or not b.ready or b.closing:return false
		for task in ["colony","explore"]:
			if not b.has(task):continue
			var e=b[task]
			if not e is Dictionary or not e.get("goods") is Dictionary or not e.get("crew") is Array:return false
			var cargo:=cargo_of(s,task)
			for good in e.goods:
				if not cargo.has(good) or not e.goods[good] is int or e.goods[good]<0 or e.goods[good]>cargo[good]:return false
			if not crew_valid(s,e.crew,crew_of(task),cell,assigned,true):return false
		if not b.get("quay",{}) is Dictionary or not b.get("orders",{}) is Dictionary:return false
		for goal in b.get("quay",{}):
			if not goal is int or not load_valid(s,b.quay[goal],cell,assigned,guards):return false
		for goal in b.get("orders",{}):
			if not goal is int or not b.orders[goal] is Dictionary:return false
			for key in b.orders[goal]:
				if not key is String or not Warehouses.known(key) or not b.orders[goal][key] is int or b.orders[goal][key]<1:return false
	if not Ships.valid(s,assigned,guards):return false
	for g in s.guards:
		if g.has("sea")!=guards.has(g.id):return false
	return true

static func crew_valid(s:Dictionary,crew:Array,roles:Array,site:int,assigned:Dictionary,arriving:=false) -> bool:
	if crew.size()>roles.size() or (not arriving and crew.size()!=roles.size()):return false
	for i in crew.size():
		var id=crew[i]
		if not id is int or not s.people.has(id) or assigned.has(id):return false
		var p:Dictionary=s.people[id]
		if p.duty!=VOYAGE or p.role!=roles[i] or p.seat!=i or (site>=0 and p.site!=site):return false
		if p.phase!="ready" and (not arriving or p.phase not in ["fetch","collect","out"]):return false
		assigned[id]=true
	return true

static func load_valid(s:Dictionary,cargo,site:int,assigned:Dictionary,guards:Dictionary) -> bool:
	if not cargo is Dictionary or cargo.size()!=3 or not cargo.get("goods") is Dictionary or not cargo.get("people") is Array or not cargo.get("guards") is Array:return false
	for good in cargo.goods:
		if not Book.GOODS.has(good) or not cargo.goods[good] is int or cargo.goods[good]<1:return false
	for id in cargo.people:
		if not id is int or not s.people.has(id) or assigned.has(id):return false
		var p:Dictionary=s.people[id]
		if p.duty!=VOYAGE or p.phase!="ready" or p.role!=p.trade or p.seat!=0 or (site>=0 and p.site!=site):return false
		assigned[id]=true
	for id in cargo.guards:
		if not id is int or id<0 or id>=s.guards.size() or guards.has(id) or s.guards[id].path:return false
		if site>=0 and s.guards[id].station!=site:return false
		guards[id]=true
	return true
