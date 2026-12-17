extends RefCounted

const CAPACITY := 8

# A place can hold one good or be promised to one incoming load.
# Both sets are projections of the waybills. There is no second inventory.
var waiting := {}
var arriving := {}

static func grounded(s: Dictionary, q: Dictionary) -> bool:
	return q.aboard and (q.runner<0 or not s.carriers[q.runner].loaded)

# A ground place belongs to the unit, including while its next team
# walks up. Promises constrain the count but have no physical position.
static func put_down(s: Dictionary, q: Dictionary) -> void:
	var cell: int=q.path[q.cursor]
	if not s.markers.has(cell): return
	var used:=0
	for other in s.freight.values():
		if other.has("slot") and other.path[other.cursor]==cell:
			used|=1<<other.slot
	for i in CAPACITY:
		if not (used & (1<<i)):
			q.slot=i
			return
	assert(false,"Arrival without an empty place")

static func target(line: Array, forward: bool) -> int:
	return line.back() if forward else line.front()

# A crew crosses the final flag without using its ground space. Keep the
# permanent street separate from the extra step through this one door.
static func destination(line: Array, forward: bool, q: Dictionary) -> int:
	var stop:=target(line,forward)
	return q.to if stop==q.path[-2] else stop

static func track(lane: Dictionary) -> Array:
	return lane.get("trip",lane.line)

static func extend(lane: Dictionary, door: int) -> void:
	if lane.forward:
		lane.trip=lane.line+[door]
	else:
		lane.trip=[door]+lane.line

func _init(s: Dictionary) -> void:
	for key in s.freight:
		var q: Dictionary=s.freight[key]
		if grounded(s,q):
			var source: int=q.path[q.cursor]
			if not waiting.has(source): waiting[source]=[]
			waiting[source].append(key)
		if q.runner>=0:
			var lane: Dictionary=s.carriers[q.runner]
			if lane.job<0: continue
			var stop:=target(track(lane),lane.forward)
			if s.markers.has(stop):
				reserve(stop,key)

func reserve(cell: int, key: int) -> void:
	if not arriving.has(cell): arriving[cell]=[]
	arriving[cell].append(key)

func count(cell: int) -> int:
	return waiting.get(cell,[]).size()+arriving.get(cell,[]).size()

func valid(s: Dictionary) -> bool:
	var taken:={}
	for q in s.freight.values():
		var cell: int=q.path[q.cursor]
		# During pickup the slot is already free. Keep its old number
		# just until the crew has raised the load off the rack.
		if q.has("lift"):
			if not q.lift is int or q.lift<0 or q.lift>=CAPACITY or q.runner<0 or not s.markers.has(cell):return false
			var lane:Dictionary=s.carriers[q.runner]
			if not lane.loaded or not lane.wait:return false
		if not grounded(s,q) or not s.markers.has(cell):
			if q.has("slot"): return false
			continue
		if not q.get("slot") is int or q.slot<0 or q.slot>=CAPACITY: return false
		var place: int=cell*CAPACITY+q.slot
		if taken.has(place): return false
		taken[place]=true
	for places in [waiting,arriving]:
		for cell in places:
			if s.markers.has(cell) and count(cell)>CAPACITY:
				return false
	return true

func open(s: Dictionary, dest: int, key: int) -> bool:
	var n:=count(dest)
	if n>=CAPACITY: return false
	if n<CAPACITY-1: return true
	# Do not fill the last gap in a ring of mutually blocked stops.
	# Follow only saturated queues. A pickup already in progress, a
	# building or a flag with room guarantees that a gap can reappear.
	var seen:={dest:true}
	var todo:=[dest]
	while todo:
		var cell: int=todo.pop_back()
		var items: Array=waiting.get(cell,[])+arriving.get(cell,[])
		if cell==dest: items.append(key)
		for order in items:
			var q: Dictionary=s.freight[order]
			var i: int=q.path.find(cell,q.cursor)
			if i==q.cursor and (order==key or q.runner>=0):
				return true
			for j in range(i+1,q.path.size()):
				var next: int=q.path[j]
				if s.sites.has(next): return true
				if not s.markers.has(next): continue
				if not seen.has(next):
					if count(next)<CAPACITY: return true
					seen[next]=true
					todo.append(next)
				break
	return false
