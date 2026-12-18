extends RefCounted

const Waytimes=preload("waytimes.gd")
const G = preload("grid.gd")
const Herd = preload("wildlife.gd")
const RADIUS = preload("trails.gd").WOODS_RADIUS
enum Phase { LEAVE, TRACK, PURSUIT, WRAP, HOME, STORE }
const LABELS := ["Following the trail","Reading the tracks","Through the brush","Packing meat and hide","Carrying the catch","Unpacking at the flag"]

# Seconds from the moment the animal bolts. Keep the shot inside
# the existing pursuit so a saved walk or wrap retains its schedule.
const DRAW:=-.88
const RELEASE:=.26
const CHASE:=.47
const HIDDEN:=1.12

static func direction(job:Dictionary,turn:=0) -> float:
	var path:Array=job.trail
	return signf(G.pos(path[-1],turn).x-G.pos(path[-2],turn).x)

static func stand(s:Dictionary,job:Dictionary,turn:=0) -> Vector2:
	var animal:Dictionary=s.wildlife[job.animal]
	return Herd.ground(animal,job.trail.back(),turn)+Vector2(-39*direction(job,turn),5)

static func task(job:Dictionary,elapsed:float) -> String:
	var since:float=elapsed-times(job)[Phase.TRACK]
	if since>=DRAW and since<RELEASE:return "Drawing the bow"
	if since>=RELEASE and since<CHASE:return "Releasing the arrow"
	return LABELS[phase(job,elapsed)]

static func choose(s: Dictionary, trails: Dictionary) -> Dictionary:
	var shortest := G.COUNT
	var job := {}
	for index in s.wildlife.size():
		var a: Dictionary = s.wildlife[index]
		if a.has("hunter") or a.has("return_at") or a.arrived>s.tick or not trails.has(a.cell):
			continue
		var path: Array = trails[a.cell]
		if path.size()>=shortest or not Herd.clear(s,a.cell):
			continue
		job = {"animal":index,"trail":path}
		shortest = path.size()
	return job

static func times(job: Dictionary) -> Array:
	var walk:=.85+Waytimes.length(job,job.trail)*.92
	var home:=.85+Waytimes.length(job,job.trail,true)*.92
	return [walk,walk+2.7,walk+4.0,walk+6.6,walk+home+7.7,walk+home+9.1]

static func phase(job: Dictionary, elapsed: float) -> int:
	var ends := times(job)
	for i in ends.size():
		if elapsed+.0001<ends[i]:
			return i
	return Phase.STORE

static func deliver(town, b: Dictionary) -> void:
	var a: Dictionary = town.s.wildlife[b.hunt.animal]
	if phase(b.hunt,b.progress)>=Phase.WRAP:
		var hare: bool = a.kind==Herd.HARE
		town.deposit(b,{"meat":1 if hare else 2,"hide":1})
		# Another animal can return to this range after a rest. Keep the
		# range occupied in the meantime, even if a different hunter is free.
		a.return_at = town.s.tick+(380 if hare else 620)
		a.next = a.return_at
	else:
		a.next = town.s.tick+10
	a.erase("hunter")
	b.erase("hunt")
	b.progress = 0.0

static func work(town, cell: int, b: Dictionary) -> void:
	var s: Dictionary = town.s
	if not b.has("hunt"):
		if (s.tick+G.seed_key(cell))%9 or not town.producing(cell):
			return
		var trails: Dictionary = town.woodland_walks(cell)
		var job := choose(s,trails)
		if job.is_empty():
			return
		s.wildlife[job.animal].hunter = cell
		job.grades=Waytimes.profile(s,job.trail)
		b.hunt = job
	b.progress += town.STEP*town.rate(b.kind)
	if b.progress+.0001>=times(b.hunt).back():
		deliver(town,b)

static func valid(s: Dictionary) -> bool:
	var claimed := {}
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.has("hunt"):
			continue
		if b.kind!="hunter" or not b.ready or b.closing or not b.hunt is Dictionary:
			return false
		var job: Dictionary = b.hunt
		if not job.get("animal") is int or job.animal<0 or job.animal>=s.wildlife.size() or claimed.has(job.animal):
			return false
		var a: Dictionary = s.wildlife[job.animal]
		if a.get("hunter")!=cell or a.arrived>s.tick or a.has("return_at"):
			return false
		if not job.get("trail") is Array or job.trail.size()<2 or job.trail.front()!=cell or job.trail.back()!=a.cell:
			return false
		for i in range(1,job.trail.size()):
			var n = job.trail[i]
			if not n is int or not s.land.has(n) or n-job.trail[i-1] not in G.STEPS:
				return false
			if G.offset(cell).distance_squared_to(G.offset(n))>RADIUS*RADIUS:
				return false
		if not Waytimes.valid(s,job,job.trail):return false
		if b.progress>=times(job).back():
			return false
		claimed[job.animal] = true
	for i in s.wildlife.size():
		if s.wildlife[i].has("hunter")!=claimed.has(i):
			return false
	return true
