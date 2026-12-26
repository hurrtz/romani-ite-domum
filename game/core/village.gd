extends RefCounted

const Frontier=preload("frontier.gd")
const Blueprint = preload("blueprints.gd")
const Patrol=preload("patrol.gd")
const Geology=preload("geology.gd")
const Reports=preload("reports.gd")
const Annals=preload("annals.gd")
const Vision=preload("vision.gd")
const Lots = preload("building_sites.gd")
const Relief=preload("relief.gd")
const Granite=preload("granite.gd")
const Assignments = preload("assignments.gd")
const Posts = preload("posts.gd")
const PackTrains = preload("pack_trains.gd")
const Residents = preload("residents.gd")
const Hiring = preload("hiring.gd")
const Warehouses = preload("warehouses.gd")
const Harbours = preload("harbours.gd")
const Ships = Harbours.Ships
const Trades = preload("trades.gd")
const Surplus = preload("surplus.gd")
const Options = preload("island_options.gd")
const Landmarks = preload("landmarks.gd")
const Garrison = preload("garrison.gd")
const Allies = preload("allies.gd")
const Communities = preload("communities.gd")
const Trails = preload("trails.gd")
const Builders = preload("builders.gd")
const Crew = preload("crews.gd")
const Forester = preload("forester.gd")
const Woodland = preload("woodland.gd")
const Wildlife = preload("wildlife.gd")
const Roadworks = preload("roadworks.gd")
const Streets = preload("streets.gd")
const Sea=Streets.Sea
const Entrances = Streets.Entrances
var entrances := {}
const Sections = preload("sections.gd")
const Relay = preload("relay.gd")
var sections: RefCounted
var closing := {}

const Fire=preload("fire.gd")
const Climate=preload("climate.gd")
const Research=preload("research.gd")
const Artifacts=preload("artifacts.gd")
const G = preload("grid.gd")
const Book = preload("catalog.gd")
const HALL_RADIUS := G.HALL_RADIUS
# Every further landing claims like an RttR harbour (MilitaryConsts.h:52).
const LANDING_RADIUS := 8
# RttR refuses a military building with another one within four points.
const SPACING := 4

# s owns the saveable world. Indexes below are rebuilt on topology changes.
var s: Dictionary:
	set(value):
		s=value
		veins={}
var linked: Dictionary
var territory: Dictionary
var excluded:={}
var enemies:={}
# Enemy military buildings on the same island, for the catapults.
var forts:={}
var rivals:=[]
# The weather that matters now, the bathhouses at work and whom they reach.
var air:=0
var warmed:=[]
var cosy:={}
# What the towns of one island know of each other (frontier.gd).
var garrisoned:=[]
var taken:={}
var counted:=-1
# Owned points beside land outside the claim carry the border stones.
# As in Settlers II they take no flag, road or building.
var border: Dictionary
var relics: Dictionary
var patrons:={}
var open_land: Dictionary
var footprints:={}
var paths := {}
var footpaths := {}
var revision := 0
var notices := []
var veins:={}
var sea_chart:=PackedByteArray()
var exploring:={}
var sight_revision:=0
var revealed:=false

# Everything is in sight with the playtest key, or where the island was
# opened that way.
func uncover(lifted:=false) -> void:
	revealed=lifted or open_chart()

func open_chart() -> bool:
	return Options.pick(s.get("options",{}),"map")==2

func sees(cell:int) -> bool:
	return revealed or s.sight.get(cell,-2)==Vision.HERE

func charted(cell:int) -> bool:
	return revealed or s.sight.has(cell)

func update_sight() -> void:
	Vision.rebuild(self)
	relics = Landmarks.discover(self)

func empty_town(world_seed:int,culture:int,options:Dictionary) -> void:
	s = {
		"seed": world_seed, "culture":culture, "options":options.duplicate(), "land": {}, "stumps": {}, "regrowth": {}, "fields": {}, "fish": {}, "roads": {}, "sites": {},
		"carriers": [], "markers": {}, "freight": {}, "serial": 0, "badges": 0,
		"contracts":0, "feast_until":0, "fortified": {}, "wear": {}, "handoffs": 0, "team": 2, "tick": 0, "orders": 0, "deliveries": 0,
		"made": {}, "eaten": 0, "history": [], "traffic": {}, "chapter": 0,
		"ribbon": false
	}

func prepare_island(world_seed: int, culture: int, options: Dictionary, original: bool, grouped: bool) -> void:
	assert(Options.valid(options) and (not original or options["size"]==2))
	excluded={}
	enemies={}
	rivals=[]
	sea_chart=PackedByteArray()
	empty_town(world_seed,culture,options)
	uncover()
	s.land=G.generate(world_seed,options,original,grouped)
	if original:s.original_coast=true
	if grouped:
		s.hinterland=true
		# Keep the landing beach and its bank clear for the three quays.
		for x in range(3,6):
			for y in range(-3,4):
				var bank:=G.at(x,y)
				if s.land.get(bank)=="tree":s.land[bank]=""
	# Settlers II terrain per triangle, then the relief it shapes and the
	# ore under every mountain point.
	s.terrain=Geology.Terrain.paint(s)
	if s.options.has("opponents"):Frontier.survey(s)
	Relief.start(s)
	s.deposits=Geology.deposit(s)
	veins=Geology.formations(s)
	Geology.Terrain.settle(s,s.land)
	if s.has("camps"):Frontier.stock(s)
	notices.clear()
	Garrison.start(s)
	put(G.HOME, "hall", true,true,G.SIDE)

# Only the founding Hall houses residents. Its threshold is the first
# flag, leaving the player every other plot and the first street.
func start_at_hall(world_seed: int, culture: int, options: Dictionary, shore: bool) -> void:
	prepare_island(world_seed,culture,options,false,true)
	found(G.HOME,shore)
	Landmarks.populate(s,HALL_RADIUS,func(cell,kind):return can_build(cell,kind)=="")
	if s.has("camps"):
		# Independent villages remain in the peaceful games. Here every
		# rival is a real settlement, and treasure still rewards scouting.
		for n in s.landmarks.keys():
			if s.landmarks[n].id>=Landmarks.CULTURE or s.camps.any(func(k):return G.hops(n,k)<=9):
				s.landmarks.erase(n)
	Harbours.start(s)
	Wildlife.start(s)
	reindex()

func found(hall:int,shore:bool) -> void:
	s.sites[hall].founding=true
	s.roads[front(hall)]=true
	s.links={}
	Entrances.survey(s)
	Residents.start(s)
	Residents.founders(s)
	PackTrains.start(s)
	Options.fund(s,hall,shore)
	s.landmarks={}
	s.mission={}
	reindex()

# The established campaign district leaves room behind its large buildings.
const DISTRICT := [["lodge",-3,0,G.SIDE],["forester",-4,1,1],
	["quarry",0,-3,G.SIDE+1],["farm",3,3,-1],["pier",5,1,-1]]
const STREETS := [[[-3,1],[-2,1],[-1,1],[0,1]],[[0,1],[1,1],[2,1]],[[2,1],[3,1],[4,1]],
	[[0,1],[0,2],[0,3]],[[2,1],[2,2],[2,3]],[[1,-2],[2,-1],[2,0],[2,1]]]
# Settlers II has no homes; the founding Hall houses everybody.
const HOMES := []
const HOME_STREETS := [[[0,1],[1,1],[2,1]],[[2,1],[3,1],[4,1]]]

func district(plan:Array,streets:Array) -> void:
	for part in plan:
		var cell:=G.at(part[1],part[2])
		for n in [cell,cell+part[3]]+Lots.wings(cell,Blueprint.size_of(part[0]),part[3]):
			if s.land.has(n):s.land[n]=""
		put(cell,part[0],true,true,part[3])
	for street in streets:
		var line:=[]
		for p in street:
			var cell:=G.at(p[0],p[1])
			s.land[cell]=""
			line.append(cell)
		Streets.lay(s,line)

func start(world_seed := 144, culture := 0, options := Options.STANDARD, original:=false) -> void:
	prepare_island(world_seed,culture,options,original,false)
	s.links={}
	district(DISTRICT,STREETS)
	founding_homes(false)
	Options.fund(s,G.HOME,false)
	s.sites[G.at(-3, 0)].stock = {"log": 3}
	s.sites[G.at(0, -3)].stock = {"stone": 2}
	s.sites[G.at(3, 3)].stock = {"grain": 3}
	s.sites[G.at(5, 1)].stock = {"fish": 2}
	s.landmarks={}
	s.mission={}
	reindex()
	Landmarks.populate(s,HALL_RADIUS,func(cell,kind):return can_build(cell,kind)=="")
	Harbours.start(s)
	Wildlife.start(s)
	reindex()

# Settlers II: the founding Hall houses the first helpers. A bare landing
# keeps the street east of the Hall.
func founding_homes(shore: bool) -> void:
	if not s.has("links"):s.links={}
	district([],HOME_STREETS.slice(0,2) if shore else [])
	s.sites[G.HOME].founding=true
	Entrances.survey(s)
	Residents.start(s)
	Residents.founders(s)
	PackTrains.start(s)

# Installed districts explicitly include their entrance flags. Player orders
# get only the connections in the chosen preview.
func put(cell: int, kind: String, ready: bool, district := true, facing := Entrances.AUTO, people := true) -> void:
	if facing==Entrances.AUTO:facing=Entrances.district(s,cell)
	if district and s.roads.has(cell+facing):s.markers[cell+facing]=true
	if ready:s.earth[cell]=Relief.flat()
	s.sites[cell] = {
		"facing":facing,
		"kind": kind, "closing": false, "ready": ready, "progress": 0.0, "stock": {},
		"priority": false, "paused": false, "served": 0, "output": 0
	}
	# RttR decides once, when the site is placed, whether it needs a
	# leveller (noBuildingSite.cpp:27-44). Otherwise the builders start.
	if not ready and not Blueprint.uneven(s,cell,kind,facing):
		s.sites[cell].progress=float(Blueprint.grade(kind))
		s.earth[cell]=Relief.flat()
	if not ready and Research.price(s,kind)!=Book.COST[kind]:s.sites[cell].price=Research.price(s,kind)
	if kind == "yard":
		s.sites[cell].stage = 0
	if kind=="stall":
		s.sites[cell].sale=Surplus.start()
	if kind=="factor":
		s.sites[cell].order = -1
		s.sites[cell].repeat = false
	if Book.HOMES.get(kind,0)>1:
		s.sites[cell].meals = []
		s.sites[cell].meals.resize(Book.HOMES[kind])
		s.sites[cell].meals.fill(0)
	if kind in Book.GARRISONS:
		Garrison.prepare(s,s.sites[cell])
	if s.has("people") and people:
		Residents.settle(s,cell)
	if kind in Warehouses.KINDS and ready:Warehouses.register(s)

func reindex() -> void:
	Warehouses.register(s)
	# Session restores and headless replays both need the original map
	# before the next forester chooses a clearing.
	if not veins:veins=Geology.formations(s)
	if not s.has("paving"):
		s.paving = {}
	Entrances.admit(s)
	entrances=Entrances.reserve(s)
	patrons.clear()
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.kind in Book.CIVIC:
			for shop in Book.CIVIC[b.kind].shops:patrons.get_or_add(shop,[]).append(cell)
	sections = Sections.new(s)
	assert(sections.complete)
	for key in s.fortified.keys():
		if not sections.owner.has(key):
			s.fortified.erase(key)
	for key in s.wear.keys():
		if not sections.owner.has(key):
			s.wear.erase(key)
	for key in s.paving.keys():
		if not sections.owner.has(key) or not sections.walking.has(key):
			s.paving.erase(key)
	Relay.rebuild(s,sections)
	linked = G.connected(s.roads,sections.walking,G.hubs(s))
	closing = Roadworks.plan(self,s.get("cuts",{}))
	set_claim(coverage())
	Climate.refresh(self)
	Posts.stray(self)
	if Research.on(s):Research.review(s)

func set_claim(claim:Dictionary) -> void:
	territory=claim
	if s.has("camps"):s.domain=territory
	border = {}
	for cell in territory:
		for d in G.FAN:
			if s.land.has(cell+d) and not territory.has(cell+d):
				border[cell]=true
				break
	update_sight()
	paths.clear()
	refresh_land()

# Cutting, planting and quarrying change which plots and footpaths
# are available without breaking up any of the existing road crews.
func refresh_land() -> void:
	# A road, a site or a sown field covers the clearing.
	for plot in s.stumps.keys():
		if s.roads.has(plot) or s.sites.has(plot) or s.land.get(plot)!="":s.stumps.erase(plot)
	footpaths.clear()
	open_land = {}
	footprints=Lots.footprints(s)
	for gate in entrances:footprints.erase(gate)
	revision += 1
	for cell in territory:
		if s.land[cell] == "" and not border.has(cell) and Lots.flag_ground(s,cell) and not footprints.has(cell) and not G.occupied(s,cell) and not Landmarks.blocks(s,cell):
			open_land[cell] = true

# The first soldier inside claims the land, with or without a road to the
# building (RttR buildings/nobMilitary.cpp:863). Use the same rule for map
# coverage and for flying the roof standard.
# Once soldiers have moved in, a building holds its land until it is captured
# or pulled down, even while nobody is left inside.
func on_watch(cell:int,change_cell:=-1,staff:=0) -> int:
	var b:Dictionary=s.sites[cell]
	if b.has("captor") or not b.has("beds") or not b.ready or b.closing:
		return 0
	return staff if cell==change_cell else maxi(int(b.has("secured")),Garrison.roster(s,cell).size())

# Claims count edges as in RttR, so each one is a hexagon (G.within).
func hall_reach(hall:int) -> int:
	return int(HALL_RADIUS) if hall==G.home(s) else LANDING_RADIUS

# Where ships can sail. The coast never changes.
func waters() -> PackedByteArray:
	if not sea_chart:sea_chart=Harbours.sea(s)
	return sea_chart

# A harbour holds the land around it, as a Hall does. A site founded from
# the sea holds it from the first day.
func havens() -> Array:
	return s.sites.keys().filter(func(cell):
		var b:Dictionary=s.sites[cell]
		return b.kind==Harbours.KIND and not b.closing and (b.ready or b.has("sea")))

func coverage(change_cell := -1, staff := 0) -> Dictionary:
	var land:=claimable(change_cell,staff)
	for cell in excluded:land.erase(cell)
	return land

func claimable(change_cell := -1, staff := 0) -> Dictionary:
	var land := {}
	for hall in G.halls(s):
		for cell in G.within(hall,hall_reach(hall)):
			if s.land.has(cell):land[cell]=true
	for cell in havens():
		for n in G.within(cell,Harbours.REACH):
			if s.land.has(n):land[n]=true
	for cell in s.sites:
		var number:=on_watch(cell,change_cell,staff)
		if number == 0:
			continue
		for n in G.within(cell,Garrison.holds(s,cell,number)):
			if s.land.has(n):
				land[n] = true
	for cell in Allies.villages(s):
		for n in G.within(cell,Allies.REACH):
			if s.land.has(n):land[n]=true
	return land

# Distances include street grades, bridges and both doors. A missing
# path costs more than any valid journey. Never bridge the gap by air.
func depot(cell:int) -> int:
	return closest(cell,G.hubs(s))

# Landmarks, treasures and envoys belong to a Hall, never to a storehouse.
func nearest_hall(cell:int) -> int:
	return closest(cell,G.halls(s))

func closest(cell:int,places:Array) -> int:
	var choice:int=places[0]
	if places.size()==1:return choice
	var best:float=journey(cell,choice).time
	for hub in places:
		var cost:float=journey(cell,hub).time
		if cost<best:
			choice=hub
			best=cost
	return choice

func population() -> int:
	var total:=0
	for b in s.sites.values():
		if b.has("family"):total+=b.family.size()
	return total

func hall_stock(good:String) -> int:
	var total:=0
	for hub in G.hubs(s):
		total+=amount(hub,good)
	return total

# Unassigned goods in all warehouses, or in those with a road to a site.
func reserve(good:String,cell:=-1) -> int:
	var total:=0
	for hub in G.hubs(s):
		if cell<0 or Warehouses.reachable(self,cell,hub):total+=available(hub,good)
	return total

# A colony brings everything along and needs no road until it stands.
func connected(cell: int) -> bool:
	return s.sites.get(cell,{}).has("sea") or Entrances.connected(s,linked,cell)

func front(cell: int) -> int:
	return Entrances.front(s,cell)

func count(kind: String, ready_only := true) -> int:
	var total := 0
	for b in s.sites.values():
		if not b.closing and b.kind == kind and (not ready_only or b.ready):
			total += 1
	return total

func households(expansion := false) -> int:
	var homes := 0
	for b in s.sites.values():
		if b.ready and not b.closing and not (expansion and b.has("founding")):
			homes += Book.HOMES.get(b.kind,0)
	return homes

func of_kind(kind: String) -> int:
	for cell in s.sites:
		if s.sites[cell].kind == kind and not s.sites[cell].closing:
			return cell
	return -1

# A message for the player, about a place. The game takes the notice for
# the sound that goes with it.
func notice(topic:String,cell:int,message:String,event:="") -> void:
	Reports.record(s,topic,cell,message)
	notices.push_back({"text":message,"event":event})
	if notices.size() > 8:
		notices.pop_front()

func journey(start_cell: int, end_cell: int) -> Dictionary:
	var key := start_cell * G.COUNT + end_cell
	if not paths.has(key):
		var path := G.path(start_cell, end_cell, linked, {}, true, s.paving, sections.walking,{},[],s.rise,s.fortified)
		paths[key] = {"path":path, "time":G.duration(path,s.paving,s.rise,s.fortified)}
	return paths[key]

# Ferries give cargo a shortcut. People, mules and guards need a
# continuous walk to a Hall to work on either side of the water.
func shipment(start_cell:int,end_cell:int) -> Dictionary:
	if not sections.ferries:return journey(start_cell,end_cell)
	var key:=-1-start_cell*G.COUNT-end_cell
	if not paths.has(key):
		var path:=G.path(start_cell,end_cell,s.roads,{},true,s.paving,sections.owner,{},[],s.rise,s.fortified)
		paths[key]={"path":path,"time":G.duration(path,s.paving,s.rise,s.fortified)}
	return paths[key]

func route(start_cell: int, end_cell: int) -> Array:
	return journey(start_cell,end_cell).path

func spur(cell: int, facing := Entrances.AUTO) -> Array:
	return Entrances.plan(self,cell,true,facing)

# Suggest one optional stop for an otherwise isolated building. Looking
# at a preview never changes a road. A player must order the flag first.
# Only a way through a door this plot allows helps, and its own flag may not
# touch the new one: any other flag leaves the building without a road.
func branch_point(cell: int) -> int:
	var goals:={}
	var empty:=Entrances.ground(self)
	for r in s.roads:
		empty.erase(r)
		if linked.has(r) and not sections.flags.has(r) and not Streets.flag_issue(self,r):
			goals[r]=true
	return Entrances.stop(self,cell,empty,goals)

func woodland_walks(cell: int) -> Dictionary:
	var key := [cell,"woods"]
	if not footpaths.has(key):
		footpaths[key] = Forester.paths(s,cell)
	return footpaths[key]

func gathering_routes(cell: int, kind: String) -> Array:
	var key := [cell,kind]
	if not footpaths.has(key):
		footpaths[key] = Trails.paths(s,cell,kind)
	return footpaths[key]

# Keep both halves of an outdoor shift clear until the worker returns.
func field_trips() -> Dictionary:
	var trips:={}
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.has("harvest"):trips[cell]=b.harvest.trail
		elif b.has("tending"):trips[cell]=b.tending.trail
		elif b.has("hunt"):trips[cell]=b.hunt.trail
		elif b.has("cutting"):trips[cell]=b.cutting.trail
		elif b.has("farming"):trips[cell]=b.farming.trail
		elif b.has("fishing"):trips[cell]=b.fishing.trail
	# Cancelling a plot or clearing a lodge does not remove a route
	# while the resident is still on it. Another job may start here.
	for p in s.people.values():
		if not p.has("outing") or p.phase!="back":continue
		if trips.get(p.site)==p.outing.trail:continue
		var key:int=p.site if not trips.has(p.site) else -1-p.id
		trips[key]=p.outing.trail
	for p in s.people.values()+s.mules+s.guards:
		if p.has("detour") or p.has("footpath"):trips[-G.COUNT*3-trips.size()]=p.path
	for flag in s.get("patrols",{}):trips[-G.COUNT-flag]=s.patrols[flag].trail
	for path in Garrison.origins(s.mission).values():trips[path.post]=path.route
	for m in s.get("marches",[]):
		for path in m.columns.values():trips[-G.COUNT*4-trips.size()]=path.route
	if s.has("raid"):trips[-G.COUNT*2]=s.raid.route
	return trips

func can_build(cell: int, kind: String, auto_road := true, facing := Entrances.AUTO) -> String:
	var reason:=site_issue(cell,kind,auto_road,facing)
	if reason:return reason
	for path in field_trips().values():
		if not path.has(cell):continue
		return "Wait for the party to return" if Garrison.committed(s,path.front()) else "Wait for the worker to return"
	return ""

# The instrument measures the ground. Ownership, field workers in transit,
# supply routes and requirements of individual trades are checked separately.
func capacity(cell:int) -> int:
	if not s.land.has(cell) or s.land[cell]!="" or s.roads.has(cell) \
		or G.occupied(s,cell) or footprints.has(cell) or entrances.has(cell) or Landmarks.blocks(s,cell):
		return Blueprint.Size.NONE
	if border.has(cell):return Blueprint.Size.NONE
	# Terrain, neighbours and heights; a mine point takes a small mine.
	var size:=Lots.capacity(s,cell)
	if Lots.terrain(s,veins,cell)==Lots.Terrain.MINE:return size
	if size>=Blueprint.Size.LARGE and territory.has(cell):
		var possible:=Blueprint.Size.MEDIUM
		for face in Entrances.choices(self,cell,Entrances.AUTO):
			if size==Blueprint.Size.SPECIAL and Lots.fits(self,cell,Blueprint.Size.SPECIAL,face):return size
			if Lots.fits(self,cell,Blueprint.Size.LARGE,face):possible=Blueprint.Size.LARGE
		return possible
	return size

# These conditions last until a board change, unlike a trip in progress.
func site_issue(cell: int, kind: String, auto_road := true, facing := Entrances.AUTO) -> String:
	if s.get("burns",{}).has(cell):return Fire.status(s,cell)
	if not Book.NAMES.has(kind) or kind == "hall" or kind in Book.HOMES:
		return "Choose a building"
	if kind in Book.CIVIC:
		if Book.CIVIC[kind].shore!=s.culture:return "This landmark belongs to another community"
		if count(kind,false):return "This landmark already has a site"
	if kind==Climate.KIND and not Climate.on(s):return "Nobody is cold on this island"
	if kind==Research.KIND and not Research.on(s):return "Nobody studies on this island"
	if not s.land.has(cell):
		return "Choose dry land"
	if not territory.has(cell):
		return "Staff a guardhouse to reach this plot"
	if border.has(cell):
		return "Border stones stand here"
	if Landmarks.blocks(s,cell):
		return "Visit this place in the council"
	if s.sites.has(cell) or s.roads.has(cell):
		return "This plot is in use"
	if footprints.has(cell):return "Leave room for the neighbouring building"
	if entrances.has(cell):return "Leave the building entrance clear"
	if s.land[cell] == "field":
		return "A grain field grows here"
	if s.land[cell] == "gate":
		return "The old gate stands here"
	if s.land[cell] == "cairn":
		return "An old cairn stands here"
	if s.land[cell] != "":
		return "Choose an open meadow"
	if kind==Harbours.KIND and cell not in Harbours.points(s):return "Choose a harbour point on the coast"
	if not Lots.capacity(s,cell):return "Only a flag fits. "+Lots.restriction(s,cell)
	# As in Settlers II any mine may stand on any mountain point; a mine
	# without ore within reach idles (BQCalculator.h:66-67).
	match Lots.terrain(s,veins,cell):
		Lots.Terrain.MINE:
			if kind not in Geology.MINES:return "Mountain ground takes only mines"
		Lots.Terrain.PLAIN:
			if kind in Geology.MINES:return "Mines stand on mountain ground"
	# As in Settlers II, no military building within three edges of another.
	if kind in Book.GARRISONS:
		for other in s.sites:
			var held:String=s.sites[other].kind
			if (held in Book.GARRISONS or held=="hall") and G.hops(cell,other)<=SPACING:
				return "Too close to another military building"
	# Settlers II lets a hut stand anywhere its size fits; it idles while
	# nothing is in reach. Only the trading quay needs the shore.
	if kind in Book.COASTAL and not Lots.seaside(s, cell):
		return "Choose a plot beside the sea"
	if kind in ["wharf", "light","market","inn",Research.KIND] and count(kind, false) > 0:
		return "There is already one on the island"
	if kind == "light" and s.orders < 3:
		return "Fulfil three orders at the trading quay"
	var path:=Entrances.plan(self,cell,auto_road,facing,kind)
	if path.is_empty():
		if facing!=Entrances.AUTO:
			if s.roads.has(cell+facing) and not s.markers.has(cell+facing):
				return "Place a flag here with F or turn with R"
			return "No entrance this way. Turn with R."
		if Entrances.choices(self,cell,Entrances.AUTO).is_empty():
			return "Only a flag fits. No clear entrance inside your border"
		return "No route to a flag. Place a flag with F."
	if Roadworks.crosses(closing,path):
		return "Wait for the road to clear"
	return Lots.issue(s,cell,kind)

func build(cell: int, kind: String, auto_road := true, facing := Entrances.AUTO) -> String:
	var reason := can_build(cell, kind, auto_road, facing)
	if reason != "":
		return reason
	var link:=Entrances.plan(self,cell,auto_road,facing,kind)
	put(cell, kind, false, false,link[1]-cell)
	Streets.lay(s,link)
	reindex()
	return ""

# A new landing is a Hall with its flag, as a Settlers II harbour. The
# landing party lives in the Hall.
func landing(cell:int) -> Dictionary:
	if excluded.has(cell) or territory.has(cell) or not sees(cell) or capacity(cell)<Blueprint.Size.LARGE:return {}
	var busy:={}
	for trail in field_trips().values():
		for point in trail:busy[point]=true
	if busy.has(cell):return {}
	for face in Entrances.PREFERENCE:
		var reserved:=Lots.wings(cell,Blueprint.Size.SPECIAL,face,true)
		if reserved.any(func(n):return s.land.get(n)!="" or G.occupied(s,n) or s.roads.has(n) or s.landmarks.has(n) or busy.has(n) or footprints.has(n) or entrances.has(n)):continue
		var flag:int=cell+face
		if not Lots.spacing(s,flag) or footprints.has(flag) or s.land.get(flag)!="" or G.occupied(s,flag) or s.roads.has(flag) or s.landmarks.has(flag) or busy.has(flag):continue
		if not Lots.approach(s,cell,flag):continue
		return {"cell":cell,"flag":flag}
	return {}

func found_hall(cell:int) -> String:
	var plan:=landing(cell)
	if not plan:return "Choose a visible large plot beyond the border with room for a flag"
	if not s.has("landings"):s.landings=[]
	s.landings.append(cell)
	put(cell,"hall",true,true,plan.flag-cell)
	s.roads[plan.flag]=true
	s.markers[plan.flag]=true
	for i in Garrison.founding(s):
		Residents.watch(s,Garrison.recruit(s,cell),s.sites[cell].family[i])
	Options.fund(s,cell,s.mode=="shore")
	reindex()
	return ""

func road_point(cell: int) -> bool:
	return cell >= 0 and not Sea.channel(s,cell) and not s.get("burns",{}).has(cell) and (open_land.has(cell) or s.sites.has(cell) or s.roads.has(cell))

func plan_road(first: int, last: int) -> Array:
	if not road_point(first) or not road_point(last):
		return []
	return Entrances.road(self,first,last)

func pave(first: int, last: int) -> String:
	var line := plan_road(first, last)
	if line.is_empty():
		return "No clear path between those plots"
	var road:=line.slice(int(s.sites.has(first)),line.size()-int(s.sites.has(last)))
	if road.size()>1:
		var why:=Streets.warning(self,road)
		if why:return why
	if Roadworks.crosses(closing,line):
		return "Wait for the road to clear"
	if line.size()<2 or (line.size()==2 and s.sites.has(first) and s.sites.has(last)):
		return "Leave room for a flag at the door"
	if line.size()==2 and sections.owner.has(G.edge(first,last)):
		return "This link is already open"
	Streets.lay(s,line)
	reindex()
	return ""

func lay_road(draft:Array) -> String:
	var problem:=Streets.warning(self,draft)
	if problem:return problem
	Streets.lay(s,draft)
	reindex()
	return ""

func amount(cell: int, good: String) -> int:
	return s.sites[cell].stock.get(good, 0)

func available(cell: int, good: String) -> int:
	var left := amount(cell, good)
	for person in s.freight.values():
		if person.from == cell and not person.aboard and person.good == good:
			left -= 1
	return left

func flag_issue(cell:int) -> String:
	if s.markers.has(cell):
		return "There is already a flag here"
	var problem:=Streets.flag_issue(self,cell)
	if problem:return problem
	if closing and closing.cells.has(cell):
		return "Wait for the road to clear"
	return ""

func add_flag(cell: int) -> String:
	var problem:=flag_issue(cell)
	if problem:return problem
	s.roads[cell]=true
	s.markers[cell]=true
	reindex()
	return ""

func remove_road(cell: int) -> String:
	return Roadworks.order(self,cell)

func open_trip(a: int,b: int) -> bool:
	if (s.has("landings") or s.has("stores")) and a!=b and route(a,b).is_empty():return false
	return closing.is_empty() or (not closing.disconnected.has(a) and not closing.disconnected.has(b) and not Roadworks.crosses(closing,route(a,b)))
