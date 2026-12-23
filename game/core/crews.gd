extends RefCounted

const G = preload("grid.gd")
# Only for validating earlier workshop arrivals before conversion.
const Trades = preload("trades.gd")
const JOBS := Trades.JOBS

static func size_of(kind: String) -> int:
	return JOBS[kind].size() if JOBS.has(kind) else 1

static func count(b: Dictionary) -> int:
	if not b.ready or b.closing:
		return 0
	var n := 1
	for pos in b.hiring.positions:
		if pos>=b.hiring.route.size()-1:
			n += 1
	return n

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
		if h.route.front()!=G.home(s) or h.route.back()!=cell:
			return false
		var cells := {}
		for key in h.route:
			if not key is int or (key!=G.home(s) and key!=cell and not s.roads.has(key)) or cells.has(key):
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
