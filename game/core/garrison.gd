extends RefCounted

const G = preload("grid.gd")
const Book = preload("catalog.gd")
const People = preload("communities.gd")
const Trails = preload("trails.gd")
const Command = preload("command.gd")
const Clash = preload("clash.gd")
const Research = preload("research.gd")
const Ground = preload("terrain.gd")
# The five Settlers II ranks. Its names suit the Romans alone, so each people
# has its own five for the same steps (owner's decision 2026-12-22).
const RANKS := [
	["Private","Private First Class","Sergeant","Officer","General"],
	["Levy","Shield Bearer","Medjay","Standard Bearer","Pelmos"],
	["Karl","Drengr","Huskarl","Hersir","Jarl"],
	["Foot Soldier","Leader of Five","Leader of a Hundred","Commandant","Grand General"],
	["Kern","Spear Bearer","Champion","Chieftain","Warlord"]
]
const TOP := 4
# Settlers II: coins a building has room for (RttR
# gameData/MilitaryConsts.h:42) and the game frames from having one to the
# promotion (MilitaryConsts.h:96).
const COINS := {"picket":1,"post":2,"fort":4,"citadel":6}
const LESSON := 100
const LESSON_MORE := 300
const RECRUIT_SECONDS := 22.0
# How near the mountain has to be for a hill fort.
const HILLS := 1
# Settlers II: the headquarters opens with 46 privates beside its 52
# helpers (RttR normal start, buildings/nobHQ.cpp:237). Owner's decision
# 2026-12-22.
const START_GUARDS := 46
# The advanced settings of an island offer fewer or twice as many.
const FOUNDING := [20,START_GUARDS,92]

static func founding(s: Dictionary) -> int:
	return FOUNDING[s.get("options",{}).get("guards",1)]

static func prepare(s: Dictionary,b: Dictionary) -> void:
	b.beds = Research.quarters(s,b.kind)
	b.coins = true

# A recruit takes the place of the first one who has died, or a new one.
static func recruit(s: Dictionary, station := G.HOME, road := [], origin := -1) -> Dictionary:
	var g := {}
	for other in s.guards:
		if other.has("dead"):
			g = other
			break
	var id: int = g.id if g else s.guards.size()
	if not g:s.guards.append(g)
	g.clear()
	g.merge({
		"id":id, "station":station, "path":road, "position":0.0,
		"rank":0, "wins":0, "origin":s.culture if origin < 0 else origin
	})
	return g

static func living(s: Dictionary) -> Array:
	return s.guards.filter(func(g):return not g.has("dead"))

# One volunteer per allied community. Keep their face on the return trip
# even if the barracks adds a different recruit before the envoy gets home.
static func identity(s: Dictionary, g: Dictionary) -> int:
	if g.has("resident") or g.get("origin",s.culture) == s.culture:
		return g.get("resident",g.id)
	return posmod(s.seed+g.origin*17+g.get("levy",0)*41,144)

static func full_name(s: Dictionary, g: Dictionary) -> String:
	return People.citizen(g.get("origin",s.culture),identity(s,g),not g.has("resident"))

static func start(s: Dictionary) -> void:
	s.guards = []
	for i in founding(s):
		recruit(s,G.home(s))

static func upgrade(s: Dictionary) -> void:
	start(s)
	var sent := 0
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if b.kind == "post":
			prepare(s,b)
			if b.ready and not b.closing:
				if sent == s.guards.size():
					recruit(s,G.home(s))
				s.guards[sent].station = cell
				sent += 1

static func rank(g: Dictionary) -> int:
	return g.rank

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

# The same for a place on the map. Hill forts beside a mountain reach one
# point further (research.gd).
static func holds(s: Dictionary, cell: int, people: int, kind: String = "") -> int:
	var reach := radius(kind if kind else s.sites[cell].kind,people)
	return reach+int(reach>0 and Research.has(s,"hillforts") and G.within(cell,HILLS).any(func(n):return Ground.MOUNTAIN in Ground.around(s,n)))

static func origins(m:Dictionary) -> Dictionary:
	if m.has("columns"):return m.columns
	return {m.post:m} if m else {}

static func committed(s:Dictionary,cell:int) -> bool:
	return s.get("marches",[]).any(func(m):return m.columns.has(cell)) or invited(s,cell)

# The one party for a village or a treasure leaves from here.
static func invited(s:Dictionary,cell:int) -> bool:
	return s.mission.get("post")==cell or s.mission.get("columns",{}).has(cell)

static func present(s:Dictionary,cell:int) -> Array:
	var here:=roster(s,cell).filter(func(g):return not g.has("away"))
	if invited(s,cell) and s.mission.stage!="packing" and not s.mission.has("rally"):
		return here.filter(func(g):return g.id not in s.mission.crew)
	return here

static func roster(s: Dictionary, cell: int, include_travellers := false) -> Array:
	var people := []
	for g in s.guards:
		if g.station == cell and not g.has("replacing") and not g.has("sea") and (include_travellers or g.path.is_empty()):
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
	for hub in hubs:
		if not fighting(town.s,hub):people.append_array(roster(town.s,hub))
	return people

# Whoever is inside while a duel is on at the gate stays there.
static func fighting(s: Dictionary, cell: int) -> bool:
	return s.get("under_attack",{}).has(cell) or (s.has("raid") and s.raid.post==cell and s.raid.stage!="back")

static func relief_issue(town, cell: int, outgoing: int, reserve: int) -> String:
	var s: Dictionary = town.s
	var b: Dictionary = s.sites.get(cell,{})
	if b.has("captor") or not b.has("beds") or not b.ready or b.closing or not town.connected(cell) or not town.open_trip(town.depot(cell),cell):
		return "Choose a connected garrison"
	if committed(s,cell):
		return "Wait for the party to return"
	if fighting(s,cell):return "They are fighting at the gate"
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

static func staffing_problem(town, cell: int, target: int) -> String:
	var s: Dictionary = town.s
	var b: Dictionary = s.sites.get(cell,{})
	if b.has("captor"):return "This garrison is occupied"
	if not Book.GARRISONS.has(b.get("kind")) or b.closing or not b.ready:
		return "Choose a finished garrison"
	if committed(s,cell):
		return "Wait for the party to return"
	if fighting(s,cell):return "They are fighting at the gate"
	if not incoming(s,cell).is_empty():
		return "Wait for the change of watch"
	# Settlers II: one always stays (nobMilitary.cpp:635).
	if target < 1 or target > Research.quarters(s,b.kind):
		return "One guard always stays" if target==0 else "Choose a number of available beds"
	var assigned := roster(s,cell,true)
	if target < assigned.size():
		if marching(s,cell):
			return "Wait for the guards to arrive"
		var road: Array = town.route(cell,town.depot(cell))
		if road.is_empty():
			return "Reconnect this garrison to the Hall"
	return ""

# Settlers II lets the player pull down any garrison of their own. The land
# it alone holds goes with it (charter.gd, forfeit).
static func closing_problem(town,cell:int) -> String:
	if town.s.sites[cell].has("captor"):return "This garrison is occupied"
	if town.s.get("under_attack",{}).has(cell):return "Your garrison is under attack"
	if committed(town.s,cell):return "Wait for the party to return"
	if incoming(town.s,cell):return "Wait for the change of watch"
	return ""

static func abandon(town,cell:int) -> void:
	var s:Dictionary=town.s
	if s.get("raid",{}).get("post")==cell:s.erase("raid")
	for g in roster(s,cell,true):
		# Whoever is away with an army has no home any more.
		if g.has("away"):
			g.station=-1
			g.erase("stand")
		else:town.Warehouses.shelter(town,g,cell)

static func set_staff(town, cell: int, target: int) -> String:
	var reason:=staffing_problem(town,cell,target)
	if reason:return reason
	staff(town,cell,target)
	town.s.sites[cell].fixed=true
	return ""

static func staff(town, cell: int, target: int) -> void:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	var assigned:=roster(s,cell,true)
	if target<assigned.size():
		var road:Array=town.route(cell,town.Warehouses.lodge(town,cell,town.Warehouses.SOLDIER))
		# Keep veterans at their post. Extra guards become available on reaching home.
		settle(assigned)
		# Whoever is stronger stays, unless the settings say otherwise.
		var strong:bool=Command.setting(s,"strong")>Command.SCALE.strong/2
		assigned.sort_custom(func(a,b2): return a.rank>b2.rank if strong else a.rank<b2.rank)
		for g in assigned.slice(target):leave(g,road)
		town.reindex()
	b.beds = target

static func leave(g:Dictionary,road:Array) -> void:
	g.erase("stand")
	g.erase("arrived")
	g.station = road.back()
	g.path = road
	g.position = 0.0

# Settlers II: a coin promotes one soldier of every rank below the highest
# (RttR buildings/nobMilitary.cpp:334). Resolve all of them first, so that
# nobody rises twice. Whoever is away with a party is not in the building.
static func pupils(s: Dictionary, cell: int) -> Array:
	var by_rank := {}
	for g in present(s,cell):
		if g.rank<TOP and not by_rank.has(g.rank):by_rank[g.rank] = g.id
	return by_rank.values()

# What the building keeps in store. Switched off, it orders nothing more and
# uses up the coins it has.
static func purse(s: Dictionary, b: Dictionary) -> int:
	if not b.coins:return mini(b.stock.get("coin",0),COINS[b.kind])
	return COINS[b.kind] if s.guards.any(func(g):return g.path.is_empty() and not g.has("dead") and is_same(s.sites.get(g.station),b)) else 0

# Let coins in or stop them. Stopping sends back those on their way, except
# one that is being carried in (RttR nobMilitary::SetCoinsAllowed).
static func accept(town, cell: int, on: bool) -> void:
	var s: Dictionary = town.s
	s.sites[cell].coins = on
	if on:return
	for key in s.freight.keys():
		var q: Dictionary = s.freight[key]
		if q.to!=cell or q.good!="coin":continue
		if not q.aboard and q.runner<0:s.freight.erase(key)
		elif q.has("slot"):q.reroute = true

# Who gets the next coin: every one held or due counts 30 against a building,
# every soldier who can still rise 20 for it, every step of the way one
# against it (RttR nobMilitary::calcCoinsPoints).
static func coin_points(s: Dictionary, cell: int, held: int, way: int) -> int:
	return roster(s,cell).filter(func(g):return g.rank<TOP).size()*20-held*30-way

static func best(town, claims: Dictionary) -> int:
	var first := -1
	var most := 0
	for cell in claims:
		var points := coin_points(town.s,cell,claims[cell][0],claims[cell][1])
		if first<0 or points>most:
			first = cell
			most = points
	return first

# Hand the coins in store to the garrisons, one after the other.
static func pay(town, capacity: int) -> void:
	var s: Dictionary = town.s
	var short := {}
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.kind in Book.GARRISONS or not b.ready or b.closing or b.paused or b.has("captor") or packing(s,cell) or not town.connected(cell):continue
		var held: int = town.input_count(cell,"coin")+town.incoming(cell,"coin")
		if held<purse(s,b):short[cell] = held
	while short and s.freight.size()<capacity:
		var from := {}
		var claims := {}
		for cell in short:
			var src: int = town.source_for(cell,"coin")
			if src<0:continue
			from[cell] = src
			claims[cell] = [short[cell],town.shipment(src,cell).path.size()-1]
		var next := best(town,claims)
		if next<0:return
		town.request(from[next],next,"coin")
		short[next] += 1
		if short[next]>=purse(s,s.sites[next]):short.erase(next)

# How far the next promotion has come, from 0 to 1.
static func lesson(s: Dictionary, b: Dictionary) -> float:
	if not b.has("promotion"):return 0.
	return clampf(float(s.tick-b.promotion.from)/maxi(1,b.promotion.at-b.promotion.from),0.,1.)

# While a party packs, its post keeps the coins of a gift or a trade.
static func packing(s: Dictionary, cell: int) -> bool:
	return invited(s,cell) and s.mission.stage=="packing"

static func promote(town, cell: int, b: Dictionary) -> void:
	var s: Dictionary = town.s
	if packing(s,cell):
		b.erase("promotion")
		return
	if fighting(s,cell):return
	if b.has("promotion"):
		if s.tick<b.promotion.at:return
		b.erase("promotion")
		var risen := pupils(s,cell)
		if risen and town.available(cell,"coin")>0:
			b.stock.coin -= 1
			for id in risen:s.guards[id].rank += 1
	if town.available(cell,"coin")>0 and pupils(s,cell):
		var wait := LESSON+posmod(hash([s.seed,s.tick,G.seed_key(cell)]),LESSON_MORE)
		b.promotion = {"from":s.tick,"at":s.tick+Trails.ticks(wait)}

# Settlers II: every garrison calls or sends home soldiers until it has as
# many as the settings ask for where it stands (nobMilitary.cpp:566-690).
# A number the player set for one building stays until released.
static func regulate(town) -> void:
	var s:Dictionary=town.s
	var foes:Dictionary=Command.enemies(town)
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if not b.has("beds") or b.has("fixed") or not b.ready or b.closing or b.has("captor"):continue
		var number:=Command.wanted(town,cell,foes)
		if number!=b.beds and staffing_problem(town,cell,number)=="":staff(town,cell,number)

static func release(town,cell:int) -> void:
	town.s.sites[cell].erase("fixed")
	regulate(town)

static func assign(town) -> void:
	var idle:={}
	for hub in G.hubs(town.s):
		if fighting(town.s,hub):continue
		var here:=roster(town.s,hub)
		if here:idle[hub]=here
	for i in idle.size():
		if not dispatch(town,idle):return

# Soldiers go to a building nobody holds yet, then to the border, then
# elsewhere, always from the nearest warehouse that has any
# (GamePlayer.cpp:1345-1383, orderTroops).
static func urgency(town,cell:int,foes:Dictionary) -> int:
	if roster(town.s,cell,true).is_empty():return 2
	return 1 if Command.zone(town,cell,foes)==Command.NEAR else 0

static func dispatch(town,idle:Dictionary) -> bool:
	var s:Dictionary=town.s
	var best := -1
	var from := -1
	var most := -1
	var foes:Dictionary=Command.enemies(town)
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if b.has("captor") or not b.has("beds") or not b.ready or b.closing or not town.connected(cell) or not town.open_trip(town.depot(cell),cell):
			continue
		var number := roster(s,cell,true).size()
		if number>=b.beds:continue
		var need:=urgency(town,cell,foes)
		if need<=most:continue
		var hub:int=town.Warehouses.nearest(town,cell,func(at):return not idle.get(at,[]).is_empty() and town.open_trip(at,cell))
		if hub<0:continue
		most = need
		best = cell
		from = hub
	if best<0:return false
	# nobBaseWarehouse.cpp:926-943: strong ones first, or weak ones.
	var strong:bool=Command.setting(s,"strong")>=Command.SCALE.strong/2
	var g:Dictionary=idle[from].front()
	for other in idle[from]:
		if (other.rank>g.rank) if strong else (other.rank<g.rank):g=other
	idle[from].erase(g)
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
			if g.has("hurt"):Clash.heal(s,g)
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
					town.notice("Watch",g.station,"Soldiers have moved into the %s. The border moves out."%Book.NAMES[s.sites[g.station].kind].to_lower(),"border")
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
	if changed:
		town.reindex()
	if s.tick % 8 == 0:
		regulate(town)
		assign(town)

static func warehouse(s:Dictionary,cell) -> bool:
	return cell is int and s.sites.get(cell,{}).get("kind") in ["hall","store","harbour"]

static func valid(s: Dictionary) -> bool:
	if not s.get("guards") is Array or not Clash.valid(s):
		return false
	var counts := {}
	var changes := {}
	var occupied:={}
	for id in s.guards.size():
		var g = s.guards[id]
		if not g is Dictionary or g.get("id") != id:return false
		if g.has("dead"):
			if g!={"id":id,"dead":true,"station":-1,"path":[],"position":0.,"rank":0,"wins":0}:return false
			continue
		if not s.sites.has(g.get("station")) and not (g.has("away") and is_same(g.station,-1)):
			return false
		if g.has("away") and (not is_same(g.away,true) or g.get("path")!=[] or not s.has("marches")):return false
		if g.get("arm","sword") not in Book.WEAPONS:return false
		if g.has("stand"):
			var kind:String=s.sites[g.station].kind
			if not g.stand is int or g.stand<0 or not kind in Book.GARRISONS or g.get("path")!=[]:
				return false
			if g.stand>=Research.quarters(s,kind):return false
			var key:=Vector2i(g.station,g.stand)
			if occupied.has(key):return false
			occupied[key]=true
		if g.has("arrived"):
			if not g.arrived is int or g.arrived<0 or g.arrived>s.tick or G.hub(s,g.station) or g.get("path")!=[]:
				return false
		var origin = g.get("origin",s.culture)
		if not origin is int or origin < 0 or origin >= People.NAMES.size():
			return false
		for field in ["rank","wins"]:
			if not g.get(field) is int or g[field] < 0:
				return false
		if g.rank>TOP or not Clash.sound(s,g):return false
		var medals = g.get("medals",0)
		if not medals is int or medals<0 or medals>s.tick:
			return false
		if g.station>=0 and not G.hub(s,g.station):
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
		if g.path.size() < (2 if g.has("footpath") else 3) or g.path[-1] != g.station or g.position < 0 or g.position >= g.path.size()-1:
			return false
		# A recruit sets out from the village that sends them.
		var home:bool=s.sites.has(g.path[0]) or (g.has("footpath") and s.land.has(g.path[0])) or (g.has("levy") and s.get("landmarks",{}).has(g.path[0]))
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
			if not b.get("beds") is int or b.beds < counts.get(cell,0) or b.beds > Research.quarters(s,b.kind):
				return false
			if not b.get("coins") is bool:return false
			if b.has("fixed") and (not is_same(b.fixed,true) or not b.ready):return false
			if b.has("promotion"):
				var due=b.promotion
				if not due is Dictionary or not due.get("from") is int or not due.get("at") is int or due.from<0 or due.from>s.tick or due.at<due.from:return false
	return true
