extends RefCounted

const G = preload("grid.gd")
const Book = preload("catalog.gd")
const People = preload("communities.gd")
# The five Settlers II ranks. Its names suit the Romans alone, so each people
# has its own five for the same steps (owner's decision 2026-12-22).
const RANKS := [
	["Private","Private First Class","Sergeant","Officer","General"],
	["Levy","Shield Bearer","Medjay","Standard Bearer","Pelmos"],
	["Karl","Drengr","Huskarl","Hersir","Jarl"],
	["Foot Soldier","Leader of Five","Leader of a Hundred","Commandant","Grand General"],
	["Kern","Spear Bearer","Champion","Chieftain","Warlord"]
]
const RANK_STEP := 4
const MEDAL_XP := 2
const MAX_XP := 4*RANK_STEP
const TRAIN_SECONDS := 45.0
const RECRUIT_SECONDS := 22.0
# Settlers II: the headquarters opens with 46 privates beside its 52
# helpers (RttR normal start, buildings/nobHQ.cpp:237). Owner's decision
# 2026-12-22.
const START_GUARDS := 46

static func prepare(b: Dictionary) -> void:
	b.beds = Book.GARRISONS[b.kind].capacity
	b.train = false
	b.drill = 0.0

static func recruit(s: Dictionary, station := G.HOME, road := [], origin := -1) -> void:
	s.guards.append({
		"id":s.guards.size(), "station":station, "path":road, "position":0.0,
		"xp":0, "wins":0, "trained":0, "origin":s.culture if origin < 0 else origin
	})

# One volunteer per allied community. Keep their face on the return trip
# even if the barracks adds a different recruit before the envoy gets home.
static func identity(s: Dictionary, g: Dictionary) -> int:
	if g.get("origin",s.culture) == s.culture:
		return g.get("resident",g.id)
	return posmod(s.seed+g.origin*17+g.get("levy",0)*41,144)

static func full_name(s: Dictionary, g: Dictionary) -> String:
	return People.citizen(g.get("origin",s.culture),identity(s,g),not g.has("resident"))

static func start(s: Dictionary) -> void:
	s.guards = []
	for i in START_GUARDS:
		recruit(s)

static func upgrade(s: Dictionary) -> void:
	start(s)
	var sent := 0
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if b.kind == "post":
			prepare(b)
			if b.ready and not b.closing:
				if sent == s.guards.size():
					recruit(s)
				s.guards[sent].station = cell
				sent += 1

static func rank(g: Dictionary) -> int:
	return floori(float(g.xp)/RANK_STEP)

# A volunteer from another shore serves in the ranks of this town.
static func title(s: Dictionary, g: Dictionary) -> String:
	return RANKS[s.culture][rank(g)]

static func highest(s: Dictionary) -> String:
	return RANKS[s.culture].back()

# The whole claim stands as soon as one soldier is inside, as in RttR.
# It counts edges, so it is a hexagon (see G.within).
static func radius(kind: String, people: int) -> int:
	if people < 1:
		return 0
	return Book.GARRISONS[kind].reach

static func origins(m:Dictionary) -> Dictionary:
	if m.has("columns"):return m.columns
	return {m.post:m} if m else {}

static func committed(s:Dictionary,cell:int) -> bool:
	return s.mission.get("post")==cell or s.mission.get("columns",{}).has(cell)

static func present(s:Dictionary,cell:int) -> Array:
	var here:=roster(s,cell)
	if committed(s,cell) and s.mission.stage!="packing" and not s.mission.has("rally"):
		return here.filter(func(g):return g.id not in s.mission.crew)
	return here

static func roster(s: Dictionary, cell: int, include_travellers := false) -> Array:
	var people := []
	for g in s.guards:
		if g.station == cell and not g.has("replacing") and (include_travellers or g.path.is_empty()):
			people.append(g)
	return people

# Each arrival keeps a place until an actual change of watch. Earlier
# islands have no saved places, so reserve the recorded ones first and
# fill gaps in roster order without changing state during rendering.
static func positions(guards:Array) -> Dictionary:
	var seats:={}
	var used:=0
	for g in guards:
		if g.has("stand"):
			seats[g.id]=g.stand
			used|=1<<g.stand
	var i:=0
	for g in guards:
		if not seats.has(g.id):
			while used&(1<<i):i+=1
			seats[g.id]=i
			i+=1
	return seats

static func settle(guards:Array) -> void:
	var seats:=positions(guards)
	for g in guards:g.stand=seats[g.id]

static func marching(s: Dictionary, cell: int) -> bool:
	for g in s.guards:
		if cell in g.path:
			return true
	return false

static func incoming(s: Dictionary, cell: int) -> Dictionary:
	for g in s.guards:
		if g.station==cell and g.has("replacing"):
			return g
	return {}

# Soldiers without a post in every warehouse with a road here, the
# nearest warehouse first.
static func standby(town,cell:int) -> Array:
	var hubs:Array=G.hubs(town.s).filter(func(hub):return town.open_trip(hub,cell))
	if hubs.size()>1:hubs.sort_custom(func(a,b):return town.journey(a,cell).time<town.journey(b,cell).time)
	var people:=[]
	for hub in hubs:people.append_array(roster(town.s,hub))
	return people

static func relief_issue(town, cell: int, outgoing: int, reserve: int) -> String:
	var s: Dictionary = town.s
	var b: Dictionary = s.sites.get(cell,{})
	if b.has("captor") or not b.has("beds") or not b.ready or b.closing or not town.connected(cell) or not town.open_trip(town.depot(cell),cell):
		return "Choose a connected garrison"
	if committed(s,cell):
		return "Wait for the party to return"
	if not incoming(s,cell).is_empty():
		return "A replacement is on the road"
	if outgoing < 0 or outgoing >= s.guards.size() or s.guards[outgoing] not in roster(s,cell):
		return "Choose a guard on duty here"
	if reserve < 0 or reserve >= s.guards.size() or s.guards[reserve] not in standby(town,cell):
		return "Choose a guard waiting in reserve"
	return ""

static func relieve(town, cell: int, outgoing: int, reserve: int) -> String:
	var issue := relief_issue(town,cell,outgoing,reserve)
	if not issue.is_empty():
		return issue
	var g: Dictionary = town.s.guards[reserve]
	var road: Array = town.route(g.station,cell)
	if road.is_empty():
		return "Reconnect this garrison to the Hall"
	g.path = road
	g.position = 0.0
	g.station = cell
	g.replacing = outgoing
	return ""

static func staffing_problem(town, cell: int, target: int, removing:=[]) -> String:
	var s: Dictionary = town.s
	var b: Dictionary = s.sites.get(cell,{})
	if b.has("captor"):return "This garrison is occupied"
	if s.get("raid",{}).get("post")==cell and target==0:return "A raider is approaching this post"
	if not Book.GARRISONS.has(b.get("kind")) or b.closing or not b.ready:
		return "Choose a finished garrison"
	if committed(s,cell):
		return "Wait for the party to return"
	if not incoming(s,cell).is_empty():
		return "Wait for the change of watch"
	if target < 0 or target > Book.GARRISONS[b.kind].capacity:
		return "Choose a number of available beds"
	var assigned := roster(s,cell,true)
	if target < assigned.size():
		if marching(s,cell):
			return "Wait for the guards to arrive"
		var left: Dictionary = town.coverage(cell,target,removing)
		for n in town.territory:
			if not left.has(n) and (s.roads.has(n) or (n != cell and s.sites.has(n))):
				return "This garrison still supports nearby plots"
		var road: Array = town.route(cell,town.depot(cell))
		if road.is_empty():
			return "Reconnect this garrison to the Hall"
	return ""

static func set_staff(town, cell: int, target: int) -> String:
	var reason:=staffing_problem(town,cell,target)
	if reason:return reason
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	var assigned:=roster(s,cell,true)
	if target<assigned.size():
		var road:Array=town.route(cell,town.Warehouses.lodge(town,cell,town.Warehouses.SOLDIER))
		# Keep veterans at their post. Extra guards become available on reaching home.
		settle(assigned)
		assigned.sort_custom(func(a,b2): return a.xp > b2.xp)
		for g in assigned.slice(target):
			g.erase("stand")
			g.erase("arrived")
			g.station = road.back()
			g.path = road
			g.position = 0.0
		town.reindex()
	b.beds = target
	return ""

# Resolve the whole class first. A promotion cannot open another place
# for the same person in the rank above.
static func pupils(s: Dictionary, cell: int) -> Array:
	var by_rank := {}
	for g in roster(s,cell):
		if g.xp >= MAX_XP:
			continue
		var grade := rank(g)
		if not by_rank.has(grade) or s.guards[by_rank[grade]].xp > g.xp:
			by_rank[grade] = g.id
	return by_rank.values()

static func train(town, cell: int, b: Dictionary) -> void:
	if not b.train or town.available(cell,"coin") < 1:
		return
	var trainees := pupils(town.s,cell)
	if trainees.is_empty():
		return
	b.drill += town.STEP
	if b.drill + 0.0001 < TRAIN_SECONDS:
		return
	b.drill = 0.0
	b.stock.coin -= 1
	for id in trainees:
		var g: Dictionary = town.s.guards[id]
		g.trained += 1
		g.rank_drills = g.get("rank_drills",0)+1
		g.xp = mini(MAX_XP,g.xp+RANK_STEP)
	var first: Dictionary = town.s.guards[trainees.front()]
	var message := "%s promoted to %s" % [full_name(town.s,first),title(town.s,first)]
	if trainees.size() > 1:
		message = "%d guards promoted in one drill" % trainees.size()
	town.notice("Watch",cell,message,"promotion")

static func assign(town) -> void:
	var idle:={}
	for hub in G.hubs(town.s):
		var here:=roster(town.s,hub)
		if here:idle[hub]=here
	for i in idle.size():
		if not dispatch(town,idle):return

# The post with the fewest guards calls one from the nearest warehouse
# that has any (GamePlayer::orderTroops).
static func dispatch(town,idle:Dictionary) -> bool:
	var s:Dictionary=town.s
	var best := -1
	var from := -1
	var fewest := 100
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if b.has("captor") or not b.has("beds") or not b.ready or b.closing or not town.connected(cell) or not town.open_trip(town.depot(cell),cell):
			continue
		var number := roster(s,cell,true).size()
		if number>=b.beds or number>=fewest:continue
		var hub:int=town.Warehouses.nearest(town,cell,func(at):return not idle.get(at,[]).is_empty() and town.open_trip(at,cell))
		if hub<0:continue
		fewest = number
		best = cell
		from = hub
	if best<0:return false
	var g: Dictionary = idle[from].pop_front()
	g.station = best
	g.path = town.route(from,best)
	assert(g.path.size() >= 3)
	return true

static func advance(town) -> void:
	var s: Dictionary = town.s
	var changed := false
	var reliefs := []
	for g in s.guards:
		if g.path.is_empty():
			continue
		g.position=G.walk(s,g.path,g.position,G.PACE)
		if g.position + 0.0001 >= g.path.size()-1:
			if g.has("replacing"):
				reliefs.append(g)
				continue
			if not G.hub(s,g.station):
				var present:=roster(s,g.station)
				present.append(g)
				settle(present)
			g.path = []
			g.erase("footpath")
			g.position = 0.0
			if not G.hub(s,g.station):
				g.arrived = s.tick
				s.sites[g.station].secured=true
				changed = true
				if roster(s,g.station).size() == 1:
					town.notice("Watch",g.station,Book.NAMES[s.sites[g.station].kind] + " staffed  ·  Border extended","border")
	# Swap after movement so the returning guard gets no extra step based
	# on roster order. The reverse route is still protected from demolition.
	for arrival in reliefs:
		var leaving: Dictionary = s.guards[arrival.replacing]
		settle(roster(s,arrival.station))
		arrival.stand=leaving.stand
		leaving.erase("stand")
		leaving.erase("arrived")
		leaving.station = arrival.path.front()
		leaving.path = arrival.path.duplicate()
		leaving.path.reverse()
		# The storehouse the relief came from may be closing by now.
		if not G.hub(s,leaving.station):
			leaving.station=town.Warehouses.lodge(town,arrival.station,town.Warehouses.SOLDIER)
			leaving.path=town.route(arrival.station,leaving.station)
		leaving.position = 0.0
		if arrival.has("footpath"):
			leaving.footpath=true
			arrival.erase("footpath")
		arrival.path = []
		arrival.position = 0.0
		arrival.erase("replacing")
		arrival.arrived = s.tick
		town.notice("Watch",arrival.station,"%s took over from %s" % [full_name(s,arrival),full_name(s,leaving)])
	if changed:
		town.reindex()
	if s.tick % 8 == 0:
		assign(town)

static func warehouse(s:Dictionary,cell) -> bool:
	return cell is int and s.sites.get(cell,{}).get("kind") in ["hall","store"]

static func valid(s: Dictionary) -> bool:
	if not s.get("guards") is Array or s.guards.size() < 4:
		return false
	var counts := {}
	var changes := {}
	var occupied:={}
	for id in s.guards.size():
		var g = s.guards[id]
		if not g is Dictionary or g.get("id") != id or not s.sites.has(g.get("station")):
			return false
		if g.get("arm","sword") not in Book.WEAPONS:return false
		if g.has("stand"):
			var kind:String=s.sites[g.station].kind
			if not g.stand is int or g.stand<0 or not kind in Book.GARRISONS or g.get("path")!=[]:
				return false
			if g.stand>=Book.GARRISONS[kind].capacity:return false
			var key:=Vector2i(g.station,g.stand)
			if occupied.has(key):return false
			occupied[key]=true
		if g.has("arrived"):
			if not g.arrived is int or g.arrived<0 or g.arrived>s.tick or G.hub(s,g.station) or g.get("path")!=[]:
				return false
		var origin = g.get("origin",s.culture)
		if not origin is int or origin < 0 or origin >= People.NAMES.size():
			return false
		for field in ["xp","wins","trained"]:
			if not g.get(field) is int or g[field] < 0:
				return false
		var medals = g.get("medals",0)
		if not medals is int or medals<0 or medals>s.tick:
			return false
		var drills = g.get("rank_drills",0)
		if not drills is int or drills < 0 or drills > mini(g.trained,RANKS[0].size()-1):
			return false
		if g.xp != mini(MAX_XP,g.trained+drills*(RANK_STEP-1)+g.wins*RANK_STEP+medals*MEDAL_XP):
			return false
		if not G.hub(s,g.station):
			var b: Dictionary = s.sites[g.station]
			if not Book.GARRISONS.has(b.kind) or b.closing or not b.ready:
				return false
			if not g.has("replacing"):
				counts[g.station] = counts.get(g.station,0) + 1
		if g.has("replacing"):
			if not g.replacing is int or g.replacing < 0 or g.replacing >= s.guards.size():
				return false
			if G.hub(s,g.station) or changes.has(g.station):
				return false
			var other = s.guards[g.replacing]
			if not other is Dictionary or other.get("station") != g.station or other.get("path") != []:
				return false
			if not g.get("path") is Array or g.path.is_empty() or not warehouse(s,g.path.front()):
				return false
			changes[g.station] = true
		if not g.get("path") is Array or not g.get("position") is float or not is_finite(g.position):
			return false
		if g.has("footpath") and (not is_same(g.footpath,true) or g.path.is_empty()):return false
		if g.path.is_empty():
			if g.position != 0.0:
				return false
			continue
		if g.path.size() < 3 or g.path[-1] != g.station or g.position < 0 or g.position >= g.path.size()-1:
			return false
		# A recruit sets out from the village that sends them.
		var home:bool=s.sites.has(g.path[0]) or (g.has("levy") and s.get("landmarks",{}).has(g.path[0]))
		if not home or (not warehouse(s,g.path[0]) and not G.hub(s,g.station)):
			return false
		for i in range(1,g.path.size()):
			if not g.path[i] is int or g.path[i]-g.path[i-1] not in G.STEPS:
				return false
			if i < g.path.size()-1 and not s.roads.has(g.path[i]):
				if not g.has("footpath") or not s.land.has(g.path[i]) or s.sites.has(g.path[i]):return false
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if Book.GARRISONS.has(b.kind):
			if not b.get("beds") is int or b.beds < counts.get(cell,0) or b.beds > Book.GARRISONS[b.kind].capacity:
				return false
			if not b.get("train") is bool or not b.get("drill") is float or not is_finite(b.drill) or b.drill < 0.0 or b.drill >= TRAIN_SECONDS:
				return false
	return true
