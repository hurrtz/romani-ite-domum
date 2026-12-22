extends RefCounted

const G=preload("grid.gd")
const CAPACITY := 8
# Settlers II lets a carrier swap a ware at a full flag: he lifts a ware
# going back along his road and sets his own down (RttR nofCarrier,
# areWareJobs). The arriving ware takes this extra place meanwhile.
const PLACES := CAPACITY+1

# A place can hold one good or be promised to one incoming load.
# Both sets are projections of the waybills. There is no second inventory.
var waiting := {}
var arriving := {}
var sites: Dictionary
var villages: Dictionary

# Two baskets on each animal. Older single-mule saves already store
# the first pair by name.
static func manifest(lane:Dictionary) -> Array:
	if lane.job<0:return []
	if lane.extra<0:return [lane.job]
	return [lane.job,lane.extra]+lane.get("bales",[])

static func grounded(s: Dictionary, q: Dictionary) -> bool:
	if not q.aboard:return false
	if q.runner<0:return true
	var p:Dictionary=s.carriers[q.runner]
	if not p.loaded:return true
	# Only the first basket of each pair is lifted on the first beat.
	if p.mule and p.extra>=0 and p.wait>0 and q.has("slot"):
		var orders:=manifest(p)
		for i in range(1,orders.size(),2):
			if is_same(q,s.freight[orders[i]]):return true
	return false

# Everything at a flag lies in one pile. A second load for the same
# animal takes one more beat to lift or to put down.
static func interval(a:int,b:int) -> int:
	return 0 if a<0 or b<0 else 1

# The approach and the ground share one place number. A reservation
# remains empty until the delivery. Goods keep their place in the pile
# even when another one is taken or a new team is walking up.
static func put_down(s: Dictionary, q: Dictionary) -> void:
	var cell: int=q.path[q.cursor]
	if q.has("berth"):
		q.slot=q.berth
		q.erase("berth")
		return
	if not s.markers.has(cell): return
	# Older saves have a waiting parcel but no recorded slot. A good set
	# down by a worker keeps clear of places promised to arriving wares.
	var used:=0
	for other in s.freight.values():
		if other.has("slot") and other.path[other.cursor]==cell:
			used|=1<<other.slot
		elif other.has("berth") and other.runner>=0:
			var lane:Dictionary=s.carriers[other.runner]
			if target(track(lane),lane.forward)==cell:used|=1<<other.berth
	for i in PLACES:
		if not (used & (1<<i)):
			q.slot=i
			return
	assert(false,"Arrival without an empty place")

static func target(line: Array, forward: bool) -> int:
	return line.back() if forward else line.front()

# A crew crosses the final flag without using its ground space. Keep the
# permanent street separate from the extra step through this one door.
static func destination(line: Array, forward: bool, q: Dictionary, boat:=false) -> int:
	var stop:=target(line,forward)
	# A boat hands freight over on the shore. Only a land porter
	# can take the shortcut through an open door.
	return q.to if not boat and stop==q.path[-2] else stop

static func track(lane: Dictionary) -> Array:
	return lane.get("trip",lane.line)

static func extend(lane: Dictionary, door: int) -> void:
	if lane.forward:
		lane.trip=lane.line+[door]
	else:
		lane.trip=[door]+lane.line

func _init(s: Dictionary) -> void:
	sites=s.sites
	villages=s.get("landmarks",{})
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

# Choose an actual space as soon as the job is booked. The pile fills
# from its middle: take the lowest free number.
func book(s:Dictionary, cell:int, key:int, swap:=false) -> void:
	var place:=room(s,cell,key,swap)
	assert(place>=0,"No space in a reserved flag")
	s.freight[key].berth=place

# The place the next booking at this flag gets, or -1 when it is full.
func room(s:Dictionary, cell:int, key:=-1, swap:=false) -> int:
	var used:=0
	for id in waiting.get(cell,[]):used|=1<<s.freight[id].slot
	for id in arriving.get(cell,[]):
		var other:Dictionary=s.freight[id]
		if id!=key and other.has("berth"):used|=1<<other.berth
	for place in (PLACES if swap else CAPACITY):
		if not (used&(1<<place)):
			return place
	return -1

# May a carrier of this road bring one more ware to a full flag, where
# another waits to go back with him? Count the wares: after an earlier swap
# the ninth place may hold one while a lower place is free.
func swap_open(cell:int, returning:Array) -> bool:
	return not returning.is_empty() and count(cell)==CAPACITY and not leaving(cell)

# Rebuild only missing promises after opening a previous island or
# splitting an active section. Leave existing bookings at other flags.
func reconcile(s:Dictionary) -> void:
	for cell in arriving:
		for key in arriving[cell]:
			var q:Dictionary=s.freight[key]
			# During conversion of a pre-household town the old crews
			# are still anonymous and the flag has no shelves yet.
			# Someone on his way to swap at a full flag keeps the ninth place.
			if not q.has("berth") and s.carriers[q.runner].has("staff"):book(s,cell,key,true)

func count(cell: int) -> int:
	return waiting.get(cell,[]).size()+arriving.get(cell,[]).size()

# Workers on the few steps from their door to this flag with a good.
# They set out for a free place, so it is theirs until they get there.
func leaving(cell: int, but:=-1) -> int:
	var n:=0
	for step in G.STEPS:
		var b=sites.get(cell-step,villages.get(cell-step))
		if cell-step==but or not b is Dictionary or b.get("facing",0)!=step or not b.has("errand"):continue
		if b.errand.leg==0 and b.errand.step>0:n+=1
	return n

func valid(s: Dictionary) -> bool:
	var taken:={}
	for key in s.freight:
		var q:Dictionary=s.freight[key]
		if q.has("berth"):
			if not q.berth is int or q.berth<0 or q.berth>=PLACES or q.runner<0:return false
			var owner:Dictionary=s.carriers[q.runner]
			var dest:=target(track(owner),owner.forward)
			if key not in arriving.get(dest,[]):return false
			var promise:int=dest*PLACES+q.berth
			if taken.has(promise):return false
			taken[promise]=true
		var cell: int=q.path[q.cursor]
		# During pickup the slot is already free. Keep its old number
		# until the end of the crossing, including the last interpolated step.
		if q.has("lift"):
			if q.has("slot") or not q.lift is int or q.lift<0 or q.lift>=PLACES or q.runner<0:return false
			var lane:Dictionary=s.carriers[q.runner]
			if not lane.loaded or not s.markers.has(target(track(lane),not lane.forward)):return false
		if not grounded(s,q) or not s.markers.has(cell):
			if q.has("slot"): return false
			continue
		if not q.get("slot") is int or q.slot<0 or q.slot>=PLACES: return false
		if q.runner>=0 and s.carriers[q.runner].loaded:
			var p:Dictionary=s.carriers[q.runner]
			var first:Dictionary=s.freight[p.job]
			if not first.get("lift") is int or not interval(first.lift,q.slot):return false
		var place: int=cell*PLACES+q.slot
		if taken.has(place): return false
		taken[place]=true
	for places in [waiting,arriving]:
		for cell in places:
			if s.markers.has(cell) and count(cell)>PLACES:
				return false
	return true

# `door`: the building whose own worker asks for the place.
func open(s: Dictionary, dest: int, key: int, door:=-1) -> bool:
	var n:=count(dest)+leaving(dest,door)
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
