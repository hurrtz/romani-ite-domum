extends RefCounted

const CAPACITY := 8

# A place can hold one good or be promised to one incoming load.
# Both sets are projections of the waybills. There is no second inventory.
var waiting := {}
var arriving := {}

static func grounded(s: Dictionary, q: Dictionary) -> bool:
	return q.aboard and (q.runner<0 or not s.carriers[q.runner].loaded)

static func target(line: Array, forward: bool) -> int:
	return line.back() if forward else line.front()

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
			var stop:=target(lane.line,lane.forward)
			if s.markers.has(stop):
				reserve(stop,key)

func reserve(cell: int, key: int) -> void:
	if not arriving.has(cell): arriving[cell]=[]
	arriving[cell].append(key)

func count(cell: int) -> int:
	return waiting.get(cell,[]).size()+arriving.get(cell,[]).size()

func valid(s: Dictionary) -> bool:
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
