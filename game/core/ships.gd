extends RefCounted

# Settlers II ships (RttR nodeObjs/noShip.cpp). Boards become a ship at the
# shipyard. Each carries 40 goods and people between harbours, or takes an
# expedition along the coast.
const G=preload("grid.gd")
const Relief=preload("relief.gd")
const Trades=preload("trades.gd")
const CAPACITY:=40
# A point takes 20 game frames; loading and unloading 200, a stop of an
# exploring ship 300; it turns for home after 100 points (noShip.cpp:35-42).
const EDGE_TICKS:=20./6.
const Research:=preload("research.gd")
const LOAD_TICKS:=33
const LOOK_TICKS:=50
const FAR:=100
# VISUALRANGE_SHIP and VISUALRANGE_EXPLORATION_SHIP.
const SIGHT:=2
const LOOKOUT:=12
# Four steps on the frame, two on the hull and three on the rigging, and one
# to launch (noShipBuildingSite.cpp:24). Every step takes the board of one
# boat, the walk to the slip and 70 frames of work (nofShipWright.cpp:28).
const STEPS:=10
const STEP_COST:={"board":1}
const STEP_SECONDS:=6.
# The Skylark needs no harbour; all other ships do.
const NAMES:=[
	["Fortuna","Minerva","Castor","Diana","Victoria","Pollux","Juno","Concordia"],
	["Djoliba","Sankoré","Faro","Sahel","Dunya","Simba","Tamarin","Baraka"],
	["Sea Stallion","Raven","Storm Elk","Long Serpent","Wave Rider","Grey Goose","Bison","Swan"],
	["Jade Carp","White Crane","Morning Star","Iron Lotus","Swallow","Moon Hare","Red Phoenix","Silver Reed"],
	["Manannán","Silver Branch","Curlew","Otter","Grey Seal","Blue Heron","Wren","Salmon"]]
enum Way { NORTH, NORTH_EAST, SOUTH_EAST, SOUTH, SOUTH_WEST, NORTH_WEST }
const WAYS:=["north","north-east","south-east","south","south-west","north-west"]
const TASKS:=["","trade","colony","explore"]
const PHASES:=["idle","called","loading","ready","sailing","look","unloading","lost"]

static func ports():return preload("harbours.gd")

# Yard -------------------------------------------------------------------

# The mode of the shipyard's window (nobShipYard::Mode).
static func set_mode(town,cell:int,ships:bool) -> String:
	var b:Dictionary=town.s.sites.get(cell,{})
	if b.get("kind")!="yard":return "Choose a shipyard"
	if b.has("skiff_for"):return "Finish the rowing boat first"
	if ships==b.has("ships"):return ""
	if b.has("boat_order"):
		b.progress=b.boat_order
		b.erase("boat_order")
	if ships:
		b.ships=b.get("hull",0)
		b.stage_work=b.progress
		b.progress=0.
		b.erase("hull")
	else:
		if b.ships:b.hull=b.ships
		b.erase("ships")
		b.progress=b.stage_work
		b.erase("stage_work")
	return ""

# One more step on the slip. The last one launches the ship.
static func work(town,cell:int) -> void:
	var b:Dictionary=town.s.sites[cell]
	if not town.missing(cell).is_empty():return
	b.progress+=town.STEP*town.pace(cell)
	if b.progress+.0001<STEP_SECONDS:return
	town.consume(b,STEP_COST)
	b.progress=0.
	b.ships+=1
	b.output+=int(b.ships==STEPS)
	if b.ships<STEPS:return
	b.ships=0
	launch(town,cell)

static func built(b:Dictionary) -> float:
	return (b.get("ships",0)+clampf(b.progress/STEP_SECONDS,0.,1.))/STEPS

# What stands on the slip, and how far it is: a boat (-1), the hull or the
# masts of a ship (0 and 1), or the four stages of the Skylark.
const HULL:=.6
static func on_slip(town,b:Dictionary,progress:float) -> Array:
	var step:=clampf(progress/town.work_seconds(b),0.,1.)
	if b.has("skiff_for") or b.has("boat_order"):return [-1,step]
	if b.has("ships"):
		var part:float=(b.ships+step)/STEPS
		return [0,part/HULL] if part<HULL else [1,(part-HULL)/(1.-HULL)]
	return [b.stage,step] if town.on_skylark(b) else [-1,step]

static func launch(town,cell:int) -> void:
	var s:Dictionary=town.s
	var id:int=s.get("next_ship",0)
	s.next_ship=id+1
	s.ships.append({"id":id,"at":mooring(town,cell),"path":[],"position":0.,"phase":"idle","task":"",
		"home":-1,"goal":-1,"until":0,"travelled":0,"cargo":ports().load_of()})
	town.notice("Town",cell,"%s has been launched."%title(s,s.ships.back()),"launch")
	town.update_sight()

static func title(s:Dictionary,ship:Dictionary) -> String:
	var names:Array=NAMES[s.culture]
	var again:int=ship.id/names.size()
	return names[ship.id%names.size()]+("" if not again else " "+["II","III","IV","V"][mini(again,4)-1])

# The nearest open water to the shipyard's flag.
static func mooring(town,cell:int) -> int:
	var open:PackedByteArray=town.waters()
	var flag:int=town.front(cell)
	var best:=-1
	for n in G.within(flag,ports().Book.SHORE_WORK.yard+2):
		if ports().inside(n) and open[n] and (best<0 or G.hops(n,flag)<G.hops(best,flag)):best=n
	return best

# Sea lanes --------------------------------------------------------------

# The shortest way over the water. A ship keeps off the shore where it can:
# a point beside land counts for three.
static func lane(open:PackedByteArray,from:int,to:int) -> Array:
	if from<0 or to<0 or not open[from] or not open[to]:return []
	if from==to:return [from]
	var cost:=PackedInt32Array()
	cost.resize(G.COUNT)
	cost.fill(1<<30)
	cost[to]=0
	var rings:=[[to]]
	var d:=0
	while d<rings.size() and cost[from]>d:
		for cell in rings[d]:
			if cost[cell]!=d:continue
			var next:int=d+(3 if open[cell]==1 else 1)
			for step in G.FAN:
				var n:int=cell+step
				if not open[n] or cost[n]<=next:continue
				cost[n]=next
				while rings.size()<=next:rings.append([])
				rings[next].append(n)
		d+=1
	if cost[from]==1<<30:return []
	# Of equally short ways take the one that points at the goal.
	var path:=[from]
	var end:=G.pos(to)
	while path[-1]!=to:
		var here:int=path[-1]
		var bearing:=(end-G.pos(here)).normalized()
		var weight:=3 if open[here]==1 else 1
		var best:=-1
		var score:=-INF
		for step in G.FAN:
			var n:int=here+step
			if not open[n] or cost[n]+(3 if open[n]==1 else 1)!=cost[here]:continue
			var straight:=(G.pos(n)-G.pos(here)).normalized().dot(bearing)
			if straight>score:
				score=straight
				best=n
		assert(best>=0 and weight>0)
		path.append(best)
	return path

static func sail(town,ship:Dictionary,goal:int) -> bool:
	var open:PackedByteArray=town.waters()
	var path:=lane(open,ship.at,ports().dock(open,goal))
	if not path:return false
	ship.goal=goal
	ship.path=path
	ship.position=0.
	return true

# Orders -----------------------------------------------------------------

# The nearest idle ship comes to a harbour that has a load for it
# (GamePlayer::orderShip).
static func summon(town) -> void:
	var s:Dictionary=town.s
	for cell in ports().ports(s):
		var need:int=ports().calls(s,cell)
		for ship in s.ships:
			if ship.phase=="called" and ship.goal==cell:need-=1
		while need>0:
			var idle:Array=s.ships.filter(func(ship):return ship.phase=="idle")
			if not idle:return
			idle.sort_custom(func(a,b):return [G.hops(a.at,cell),a.id]<[G.hops(b.at,cell),b.id])
			var ship:Dictionary=idle[0]
			if not sail(town,ship,cell):return
			ship.phase="called"
			need-=1

# Soldiers, then expeditions, then trade (nobHarborBuilding::shipArrived).
static func board(town,ship:Dictionary,cell:int) -> void:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	ship.home=cell
	ship.goal=-1
	ship.travelled=0
	ship.cargo=ports().load_of()
	ship.phase="idle"
	ship.task=""
	for task in ["colony","explore"]:
		if not ports().complete(s,cell,task):continue
		ship.task=task
		ship.cargo.goods=b[task].goods
		ship.cargo.people=b[task].crew
		b.erase(task)
		break
	if not ship.task and b.has("quay"):
		ship.task="trade"
		ship.goal=b.quay.keys()[0]
		var pile:Dictionary=b.quay[ship.goal]
		var room:=CAPACITY
		for kind in ["guards","people"]:
			while pile[kind] and room:
				ship.cargo[kind].append(pile[kind].pop_front())
				room-=1
		for good in pile.goods.keys():
			var n:=mini(room,pile.goods[good])
			if not n:break
			ship.cargo.goods[good]=n
			pile.goods[good]-=n
			if not pile.goods[good]:pile.goods.erase(good)
			room-=n
		if not ports().size(pile):b.quay.erase(ship.goal)
		if not b.quay:b.erase("quay")
	if ship.task:
		ship.phase="loading"
		ship.until=s.tick+LOAD_TICKS

# Six arrows, each to the nearest free harbour point that way
# (GameWorldBase::getHarborInDir). The view can be turned.
static func ways(town,ship:Dictionary,turn:=0) -> Dictionary:
	var found:={}
	var here:=G.pos(ship.at,turn)
	for point in ports().vacant(town,standing(town,ship)):
		var way:=posmod(roundi((G.pos(point,turn)-here).angle_to(Vector2.UP)/-(PI/3.)),6)
		if not found.has(way) or G.hops(ship.at,point)<G.hops(ship.at,found[way]):found[way]=point
	return found

# The harbour point this ship lies at, or -1.
static func standing(town,ship:Dictionary) -> int:
	if ship.phase!="ready":return -1
	return ship.goal if ship.goal>=0 else ship.home

static func command(town,id:int,order:String,point:=-1) -> String:
	var s:Dictionary=town.s
	var ship:=find(s,id)
	if not ship or ship.phase!="ready":return "This ship is not waiting for orders"
	match order:
		"sail":
			if point not in ports().vacant(town,standing(town,ship)):return "No free harbour point that way"
			if not sail(town,ship,point):return "No way across the water"
			ship.phase="sailing"
		"found":
			var here:=standing(town,ship)
			var why:String=ports().found(town,here,ship)
			if why:return why
			rest(ship)
		"home":
			if standing(town,ship)==ship.home and ports().is_port(s,ship.home):tie_up(town,ship)
			else:turn_home(town,ship)
		_:return "Choose an order"
	return ""

# The ship that has this resident or soldier aboard.
static func carrier(s:Dictionary,id:int,list:="people") -> Dictionary:
	for ship in s.get("ships",[]):
		if id in ship.cargo[list]:return ship
	return {}

static func whereabouts(ship:Dictionary) -> int:
	return ship.at if ship.path.is_empty() else ship.path[floori(ship.position)]

static func find(s:Dictionary,id:int) -> Dictionary:
	for ship in s.get("ships",[]):
		if ship.id==id:return ship
	return {}

static func rest(ship:Dictionary) -> void:
	ship.phase="idle"
	ship.task=""
	ship.goal=-1
	ship.travelled=0
	ship.cargo=ports().load_of()

static func tie_up(town,ship:Dictionary) -> void:
	ship.phase="unloading"
	ship.until=town.s.tick+LOAD_TICKS

# Home, or any other harbour if that is gone. Without one the ship waits
# where it is until a harbour is built.
static func turn_home(town,ship:Dictionary) -> void:
	var s:Dictionary=town.s
	var open:Array=ports().ports(s)
	open.sort_custom(func(a,b):return [int(a!=ship.home),G.hops(ship.at,a),a]<[int(b!=ship.home),G.hops(ship.at,b),b])
	ship.phase="lost"
	for cell in open:
		if not sail(town,ship,cell):continue
		ship.home=cell
		ship.phase="sailing"
		return

# Voyages ----------------------------------------------------------------

static func advance(town) -> void:
	var s:Dictionary=town.s
	var moved:=false
	for ship in s.ships:
		match ship.phase:
			"called","sailing":
				var last:int=ship.at
				ship.position=minf(ship.path.size()-1.,ship.position+knots(s))
				ship.at=ship.path[floori(ship.position+.0001)]
				if ship.at!=last:
					ship.travelled+=1
					moved=true
				if ship.position+.0001>=ship.path.size()-1:
					ship.path=[]
					ship.position=0.
					arrive(town,ship)
			"loading":
				if s.tick>=ship.until:depart(town,ship)
			"look":
				if s.tick>=ship.until:explore(town,ship)
			"unloading":
				if s.tick>=ship.until:discharge(town,ship)
			"lost":
				if s.tick%ports().ORDER_TICKS==0:turn_home(town,ship)
	if moved:town.update_sight()

# Edges in one tick.
static func knots(s:Dictionary) -> float:
	return (Research.HULL if Research.has(s,"clinker") else 1.)/EDGE_TICKS

static func arrive(town,ship:Dictionary) -> void:
	var s:Dictionary=town.s
	if ship.phase=="called":
		var cell:int=ship.goal
		rest(ship)
		if ports().is_port(s,cell):board(town,ship,cell)
		return
	var port:bool=ports().is_port(s,ship.goal)
	if ship.task=="trade" or ship.goal==ship.home:
		if port:tie_up(town,ship)
		else:turn_home(town,ship)
	elif ship.task=="colony":
		ship.phase="ready"
		town.notice("Town",ship.goal,"%s has reached a harbour point."%title(s,ship),"discovery")
	else:
		ship.phase="look"
		ship.until=s.tick+LOOK_TICKS

static func depart(town,ship:Dictionary) -> void:
	var s:Dictionary=town.s
	match ship.task:
		"trade":
			if sail(town,ship,ship.goal):ship.phase="sailing"
			else:turn_home(town,ship)
		"colony":
			ship.phase="ready"
			town.notice("Town",ship.home,"%s is ready for an expedition."%title(s,ship),"discovery")
		"explore":explore(town,ship)

# On to a harbour point out of sight, or home.
static func explore(town,ship:Dictionary) -> void:
	var s:Dictionary=town.s
	var hidden:Array=ports().points(s).filter(func(cell):return cell!=ship.goal and s.sight.get(cell)!=town.Vision.HERE)
	if ship.travelled<FAR and hidden and sail(town,ship,hidden[posmod(hash([s.seed,s.tick,ship.id]),hidden.size())]):
		ship.phase="sailing"
		return
	if ship.travelled:turn_home(town,ship)
	else:tie_up(town,ship)

static func discharge(town,ship:Dictionary) -> void:
	var s:Dictionary=town.s
	var cell:int=ship.goal if ship.goal>=0 else ship.home
	if not ports().is_port(s,cell):
		turn_home(town,ship)
		return
	if ship.task=="explore":town.notice("Land",cell,"%s is back from its voyage."%title(s,ship))
	ports().unload(town,cell,ship.cargo)
	rest(ship)
	board(town,ship,cell)
	town.update_sight()

static func reach(ship:Dictionary) -> int:
	return LOOKOUT if ship.task=="explore" and ship.phase!="loading" else SIGHT

static func status(s:Dictionary,ship:Dictionary) -> String:
	match ship.phase:
		"idle":return "Waiting for orders"
		"called":return "Sailing to a harbour"
		"loading":return "Loading"
		"unloading":return "Unloading"
		"ready":return "Ready for an expedition"
		"look":return "Exploring the coast"
		"lost":return "Looking for a harbour"
	return {"trade":"Carrying goods","colony":"On an expedition","explore":"Exploring the coast"}[ship.task]

static func valid(s:Dictionary,assigned:Dictionary,guards:Dictionary) -> bool:
	if not s.get("ships") is Array or not s.get("next_ship",0) is int:return false
	var seen:={}
	for ship in s.ships:
		if not ship is Dictionary or not ship.get("id") is int or ship.id<0 or ship.id>=s.get("next_ship",0) or seen.has(ship.id):return false
		seen[ship.id]=true
		if ship.get("phase") not in PHASES or ship.get("task") not in TASKS or not ship.get("path") is Array or not ship.get("position") is float:return false
		for field in ["at","home","goal","until","travelled"]:
			if not ship.get(field) is int:return false
		if not ports().inside(ship.at) or s.land.has(ship.at):return false
		for i in ship.path.size():
			if not ship.path[i] is int or not ports().inside(ship.path[i]) or s.land.has(ship.path[i]):return false
			if i and ship.path[i]-ship.path[i-1] not in G.FAN:return false
		if ship.path.is_empty()!=(ship.phase not in ["called","sailing"]):return false
		if not is_finite(ship.position) or ship.position<0. or ship.position>maxi(0,ship.path.size()-1):return false
		if (ship.phase in ["idle","called"])!=(ship.task==""):return false
		if ship.phase in ["ready"] and ship.task!="colony" or ship.phase=="look" and ship.task!="explore":return false
		if ship.task in ["colony","explore"]:
			var crew=ship.get("cargo",{}).get("people")
			if not crew is Array or ship.cargo.guards or ship.cargo.goods not in [ports().cargo_of(s,ship.task),ports().cargo_of({},ship.task)]:return false
			if not ports().crew_valid(s,crew,ports().crew_of(ship.task),-1,assigned):return false
		elif not ports().load_valid(s,ship.get("cargo"),-1,assigned,guards):return false
		if ship.task=="" and ports().size(ship.cargo):return false
		if ports().size(ship.cargo)>CAPACITY:return false
	return true
