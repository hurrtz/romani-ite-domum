extends RefCounted

const Lots=preload("building_sites.gd")
const G = preload("grid.gd")
const People = preload("communities.gd")
const Watch = preload("garrison.gd")
const Cairn = preload("cairn.gd")
const DIRECTIONS := ["East","South-east","South","South-west","West","North-west","North","North-east"]
const NAMES := ["The reed chest","Old ferry stones","The bell garden","Vela","Banta","Skeld","Linhai","Dunbarra"]
const RELICS := ["Amber clasp","Caravan ledger","Harbour bell","Bronze sun","Indigo sash","Whale brooch","Jade leaf","Bronze torc"]
const REWARDS := [
	{"board":5,"bread":3,"ration":2}, {"iron":3,"coin":2,"cloth":4}, {"gold":3,"honey":4,"iron":3},
	{"board":5,"iron":6}, {"coin":6,"leather":5}, {"mule":2,"board":8}, {"cloth":5,"grain":10},
	{"stone":8,"ale":4}
]
const GIFTS := [
	{"ale":3,"leather":2,"cloth":1}, {"iron":2,"honey":3,"bread":3},
	{"iron":2,"ale":3,"cloth":2}, {"honey":3,"leather":3,"coin":2},
	{"iron":2,"bread":3,"honey":2}
]
const DEFENCE := [3,8,14]
const MOVEMENT := 0
const FREIGHT := 1
const TRADE := 2
const CULTURE := 3

static func direction(cell: int) -> String:
	return DIRECTIONS[posmod(roundi(G.pos(cell).angle()*8/TAU),8)]

static func description(id: int) -> String:
	match id:
		MOVEMENT: return "Carriers move 10% faster."
		FREIGHT: return "Donkeys walk 25% faster."
		TRADE: return "One extra good from each ship, market or trading house order."
	return "Gain the specialties of the %s community." % People.NAMES[id-CULTURE]

# Where a good comes from: the kind of building, or the allied village
# whose people carried it to their flag.
static func origin(s: Dictionary, cell: int) -> String:
	return s.sites[cell].kind if s.sites.has(cell) else "ally/%d"%s.landmarks[cell].id

static func title(kind: String) -> String:
	return NAMES[int(kind.trim_prefix("ally/"))] if ally(kind) else Watch.Book.NAMES[kind]

static func ally(kind) -> bool:
	return kind is String and kind.begins_with("ally/") and kind.trim_prefix("ally/") in ["3","4","5","6","7"]

# A chest, a village or the buried find of a campaign island.
static func place(s:Dictionary,cell:int) -> Dictionary:
	if s.landmarks.has(cell):return s.landmarks[cell]
	return Cairn.record(s) if cell>=0 and Cairn.at(s)==cell else {}

# Something a carrier from the Hall can fetch.
static func treasure(e:Dictionary) -> bool:
	return e.id<CULTURE or e.id==Cairn.ID

static func blocks(s: Dictionary, cell: int) -> bool:
	var place: Dictionary = s.landmarks.get(cell,{})
	return not place.is_empty() and (place.id >= CULTURE or place.choice == "")

# Reserve each site on a meadow within reach of an initial garrison.
# Vary the bearings without changing the map's terrain or random stream.
# Claims count edges (a hexagon), so reach is measured in edges too.
static func populate(s: Dictionary, hall_radius: float, legal:=Callable()) -> void:
	s.mission = {}
	s.landmarks = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = s.seed ^ 0x63ac47
	var turn := rng.randf_range(0,TAU)
	var ground := {}
	var places := []
	var targets := []
	for cell in s.land:
		if s.land[cell] != "" or s.sites.has(cell):
			continue
		var distance := G.hops(cell,G.HOME)
		if distance <= hall_radius:
			ground[cell] = true
		elif not s.roads.has(cell) and distance > hall_radius and distance <= hall_radius+6 and not G.coast(s.land,cell):
			targets.append(cell)
	var near := G.connected(ground)
	# New charts ask the real site rules (inside the border, four edges
	# from the Hall, room for the garrison) through `legal`. Old charts
	# made before the relief survey keep their original draws.
	var surveyed := s.has("rise") and legal.is_valid()
	var garrisons := {}
	for kind in Watch.Book.GARRISONS:garrisons[kind]=[]
	for cell in near:
		if s.roads.has(cell) or G.distance(cell)<2.:continue
		if not surveyed:
			if s.has("rise") and (G.distance(cell)<=2. or Lots.capacity(s,cell)<Lots.Size.MEDIUM):continue
			places.append(cell)
			continue
		for kind in garrisons:
			if legal.call(cell,kind):garrisons[kind].append(cell)
	var distances := {}
	for cell in targets:
		var best := INF
		for site in places:
			best = minf(best,G.distance_squared(cell,site))
		distances[cell] = sqrt(best)
	for i in 6:
		var angle := turn + i * TAU / 6
		var village := i%2 == 1
		var tier := floori(i/2.0)
		var offset := hall_radius+1. + tier*0.8 + (0.75 if village else 0.0)
		var goal := G.lattice(Vector2.from_angle(angle)*offset)
		var nearest := INF
		var pick := -1
		# Keep seeded treasure and village placement stable across
		# balance changes. Live Council advice uses staffed radii below.
		var survey_range: float = [5.2,6.4,7.6][tier]
		for cell in targets:
			if s.landmarks.has(cell):
				continue
			var p := G.offset(cell)
			var score := G.squared(p-goal)
			if surveyed:
				var short := shortfall(cell,garrisons)
				if short > 0.:score += 1000.0 + minf(short,100.)*10
			elif not places.is_empty() and distances[cell] > survey_range:
				score += 150.0 + distances[cell]*10
			for other in s.landmarks:
				if G.distance_squared(cell,other) < 14:
					score += 50.0
			if score < nearest:
				pick = cell
				nearest = score
		if pick == -1:
			continue
		# Three of the other peoples: each island leaves one of them out.
		var other_culture: int = (s.culture+1+tier)%People.NAMES.size()
		var id := CULTURE+other_culture if village else tier
		s.landmarks[pick] = {
			"id":id, "found":-1, "resolved":-1, "choice":"", "attempts":0,
			"defence":DEFENCE[tier] if village else 0
		}

# How far a landmark lies beyond the best garrison the first claim can
# raise at full strength. A settlement may be found by a picket when
# the claim has no room for a post.
static func shortfall(cell:int, garrisons:Dictionary) -> float:
	var best := INF
	for kind in garrisons:
		var reach := Watch.radius(kind,Watch.Book.GARRISONS[kind].capacity)
		for site in garrisons[kind]:
			best = minf(best,G.hops(cell,site)-reach)
	return best

static func discover(town) -> Dictionary:
	var s: Dictionary = town.s
	var relics := {}
	for id in s.get("spoils",[]):relics[id]=true
	for cell in s.landmarks:
		var e: Dictionary = s.landmarks[cell]
		# Villages cannot hide on an open map. Treasure still needs a scout.
		if e.found < 0 and (town.territory.has(cell) or town.exploring.has(cell) or e.id >= CULTURE and town.open_chart()):
			e.found = s.tick
			if s.tick:town.notice("Council",cell,"Found: %s." % NAMES[e.id],"discovery")
		if e.resolved >= 0 and not s.sites[e.get("hall",G.HOME)].get("ruined",false):
			relics[e.id] = true
	return relics

static func joined(s: Dictionary) -> int:
	var count := 0
	for e in s.landmarks.values():
		if e.id >= CULTURE and e.resolved >= 0:
			count += 1
	return count

static func posts(town, cell: int) -> Array:
	var choices := []
	for site in town.s.sites:
		var b: Dictionary = town.s.sites[site]
		if b.has("captor") or not b.has("beds") or not b.ready or b.closing or not town.connected(site):
			continue
		var squad := Watch.roster(town.s,site)
		if G.hops(cell,site) <= Watch.holds(town.s,site,squad.size()):
			choices.append(site)
	return choices

static func suggest(town, cell: int) -> Dictionary:
	# Return an order the player can choose to place. Prefer additional
	# staffing to a new building and a cheaper garrison to a larger one.
	for site in town.s.sites:
		var b: Dictionary = town.s.sites[site]
		if b.has("captor") or not b.has("beds") or b.closing:
			continue
		var distance := G.hops(cell,site)
		for size in range(1,town.Research.quarters(town.s,b.kind)+1):
			if distance <= Watch.holds(town.s,site,size):
				return {"placed":true,"cell":site,"staff":size,"kind":b.kind}
	var rest := pending(town,cell)
	var spare := {}
	# A picket can reveal a cache. Suggest a larger site for a settlement
	# so the player also has the option of sending a party, and a picket
	# only when the claim has no room for one.
	var kinds: Array = town.Book.GARRISONS.keys()
	if town.s.landmarks[cell].id>=CULTURE:
		kinds.erase("picket")
		kinds.append("picket")
	for kind in kinds:
		var best := INF
		var plan := {}
		for site in town.open_land:
			var distance := G.hops(cell,site)
			if distance > Watch.holds(town.s,site,town.Research.quarters(town.s,kind),kind):
				continue
			if town.can_build(site,kind,false) != "":
				continue
			var road: Array = town.spur(site)
			if road.is_empty():
				continue
			var size := 1
			while distance > Watch.holds(town.s,site,size,kind):
				size += 1
			var score := 10.0 * size + 2.0 * road.size() + distance
			if score >= best:
				continue
			var idea := {"placed":false,"cell":site,"staff":size,"kind":kind}
			if strands(town,site,kind,rest):
				if spare.is_empty(): spare = idea
				continue
			best = score
			plan = idea
		if not plan.is_empty():
			return plan
	# Every plot costs another destination its last one. Still better than none.
	return spare

# The other places that still need a garrison in reach, each with the plots
# that could hold one now. Places without any such plot are left out.
static func pending(town, cell: int) -> Dictionary:
	var result := {}
	for place in town.s.landmarks:
		var e: Dictionary = town.s.landmarks[place]
		if place == cell or (e.id < CULTURE and e.found >= 0):
			continue
		var served := false
		for site in town.s.sites:
			var b: Dictionary = town.s.sites[site]
			if b.has("beds") and not b.has("captor") and not b.closing and G.hops(place,site) <= Watch.holds(town.s,site,1):
				served = true
				break
		if served:
			continue
		var plots := []
		for site in town.open_land:
			var distance := G.hops(place,site)
			for kind in town.Book.GARRISONS:
				if distance <= Watch.holds(town.s,site,1,kind) and town.can_build(site,kind,false) == "":
					plots.append(site)
					break
		if not plots.is_empty():
			result[place] = plots
	return result

# Military buildings keep their distance from one another. Would this one
# take the last plot from which another place can be reached?
static func strands(town, site: int, kind: String, rest: Dictionary) -> bool:
	for place in rest:
		if G.hops(place,site) <= Watch.holds(town.s,site,1,kind):
			continue
		if rest[place].all(func(plot): return G.hops(plot,site) <= town.SPACING):
			return true
	return false

static func valid(s: Dictionary) -> bool:
	if not s.get("landmarks") is Dictionary or s.landmarks.size() > 6:
		return false
	var seen := {}
	for cell in s.landmarks:
		var e = s.landmarks[cell]
		if s.land.get(cell) != "" or not e is Dictionary:
			return false
		for field in ["id","found","resolved","defence","attempts"]:
			if not e.get(field) is int:
				return false
		if e.id < 0 or e.id >= NAMES.size() or e.id == CULTURE+s.culture or seen.has(e.id):
			return false
		seen[e.id] = true
		if e.has("hall") and (e.resolved<0 or not e.hall is int or not G.hall(s,e.hall)):return false
		if e.found < -1 or e.found > s.tick or e.attempts < 0 or e.resolved < -1 or e.resolved > s.tick:
			return false
		if not e.get("choice") is String or (e.choice == "") != (e.resolved == -1):
			return false
		if e.resolved >= 0 and (e.found < 0 or e.resolved < e.found):
			return false
		for key in ["trades","games","medals"]:
			var n = e.get(key,0)
			if not n is int or n<0 or n>s.tick or (n>0 and (e.id<CULTURE or e.resolved<0)):
				return false
		if e.get("medals",0)>e.get("games",0):
			return false
		if e.id < CULTURE:
			if e.choice not in ["","search"] or e.defence != 0:
				return false
		elif e.choice not in ["","offer","battle"] or e.defence not in DEFENCE:
			return false
		if blocks(s,cell) and (s.roads.has(cell) or s.sites.has(cell)):
			return false
	return true
