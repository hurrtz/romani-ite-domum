extends RefCounted

const G = preload("grid.gd")
# The resident craftsperson opens the site. Other members walk out of the
# Hall as soon as the frame is complete. A previous working site stays staffed.
const JOBS := {
	"stall":["Shopkeeper","Packer"],
	"quartermaster":["Quartermaster","Packer"],
	"factor":["Merchant","Clerk"],
	"sandpit":["Sand digger","Sifter"],
	"olive":["Olive grower","Picker"],
	"oil":["Presser","Jar keeper"],
	"glassworks":["Glassblower","Glazier"],
	"fitter":["Ironmonger","Bellows operator"],
	"joiner":["Joiner","Cabinetmaker"],
	"cooper":["Cooper","Hoop fitter"],
	"saw":["Sawyer","Carriage hand"],
	"brew":["Brewer","Fire tender"],
	"tanner":["Tanner","Hide dresser"],
	"foundry":["Smelter","Bellows operator"],
	"smith":["Smith","Striker"],
	"mill":["Miller","Sack carrier"],
	"loom":["Weaver","Spinner"],
	"market":["Trader","Stall keeper"],
	"inn":["Innkeeper","Server"],
	"wharf":["Dockhand","Stevedore"],
	"yard":["Shipwright","Carpenter","Rigger"],
	"kitchen":["Cook","Kitchen hand"],
	"barracks":["Instructor","Drill leader"]
}

static func size_of(kind: String) -> int:
	return JOBS[kind].size() if JOBS.has(kind) else 1

static func count(b: Dictionary) -> int:
	if not b.ready or b.closing:
		return 0
	if not b.has("hiring"):
		return size_of(b.kind)
	var n := 1
	for pos in b.hiring.positions:
		if pos>=b.hiring.route.size()-1:
			n += 1
	return n

static func begin(town, cell: int, b: Dictionary) -> void:
	if not JOBS.has(b.kind):
		return
	var route: Array = town.route(G.HOME,cell)
	assert(route.size()>=3)
	var positions := []
	for i in range(size_of(b.kind)-1):
		positions.append(-.54*i)
	b.hiring = {"route":route,"positions":positions}

static func position(s: Dictionary, b: Dictionary, i: int, alpha: float) -> float:
	var p: float = b.hiring.positions[i]
	var path: Array = b.hiring.route
	if b.paused or p>=path.size()-1:
		return p
	var edge := maxi(0,floori(p))
	return minf(path.size()-1,p+alpha/G.time_cost(path[edge],path[edge+1],s.paving))

static func arrive(s: Dictionary, b: Dictionary) -> void:
	for i in b.hiring.positions.size():
		b.hiring.positions[i] = position(s,b,i,1.0)
	if count(b)==size_of(b.kind):
		b.erase("hiring")

static func on_route(s: Dictionary, cell: int) -> bool:
	for b in s.sites.values():
		if b.has("hiring") and cell in b.hiring.route:
			return true
	return false

static func valid(s: Dictionary) -> bool:
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.has("hiring"):
			continue
		if not b.ready or b.closing or b.progress!=0.0 or not JOBS.has(b.kind):
			return false
		var h = b.hiring
		if not h is Dictionary or not h.get("route") is Array or not h.get("positions") is Array:
			return false
		if h.positions.size()!=size_of(b.kind)-1 or h.route.size()<3 or h.route.size()>s.roads.size()+2:
			return false
		if h.route.front()!=G.HOME or h.route.back()!=cell:
			return false
		var cells := {}
		for key in h.route:
			if not key is int or (key!=G.HOME and key!=cell and not s.roads.has(key)) or cells.has(key):
				return false
			cells[key] = true
		for i in range(1,h.route.size()):
			if h.route[i]-h.route[i-1] not in G.STEPS:
				return false
		var ahead := float(h.route.size()-1)
		for p in h.positions:
			if not p is float or not is_finite(p) or p<-.54 or p>ahead:
				return false
			ahead = p
		if count(b)>=size_of(b.kind):
			return false
	return true
