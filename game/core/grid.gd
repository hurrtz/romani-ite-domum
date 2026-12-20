extends RefCounted

const Shores = preload("shores.gd")
const Options = preload("island_options.gd")

# Cells use integer keys. The origin of the public offsets is the Hall.
const SIDE := 117
const COUNT := SIDE * SIDE
const CENTER := 58
const HOME := CENTER * SIDE + CENTER
const STEPS := [1, SIDE, -1, -SIDE]
# Keep field trails and shoreline sampling cardinal in map space. Roads
# also cross a plot diagonal, which reads as vertical or horizontal.
const ROADS := [1, SIDE, -1, -SIDE, SIDE+1, SIDE-1, 1-SIDE, -SIDE-1]
const HALF := Vector2(64, 32)
const FIRST_GROVES := [Vector2i(-4, 0), Vector2i(-3, -1), Vector2i(-4, -1),
	Vector2i(-3, 3), Vector2i(-2, 4), Vector2i(1, 5), Vector2i(2, 4),
	Vector2i(-2, -3), Vector2i(2, -4), Vector2i(3, -4)]

static func at(x: int, y: int) -> int:
	if abs(x) > CENTER or abs(y) > CENTER:
		return -1
	return HOME + x + y * SIDE

static func offset(cell: int) -> Vector2:
	return Vector2(cell % SIDE - CENTER, floori(float(cell) / SIDE) - CENTER)

# Preserve draws in the original square when enlarging the address space.
# New cells get disjoint keys even on the first and last rows.
static func seed_key(cell:int) -> int:
	var p:=offset(cell)
	if absf(p.x)<=18 and absf(p.y)<=18:return 684+int(p.x)+37*int(p.y)
	return 1369+cell

# The stored map always has bearing zero. A quarter turn in grid
# space preserves depth and foreshortening in an isometric projection.
static func spin(p:Vector2,turn:int) -> Vector2:
	match turn & 3:
		1:return Vector2(-p.y,p.x)
		2:return -p
		3:return Vector2(p.y,-p.x)
	return p

static func side(step:int,turn:int) -> int:
	if not step or not turn:return step
	return STEPS[(STEPS.find(step)+turn)&3]

static func reorient(flat:Vector2,turn:int) -> Vector2:
	if not turn or not flat.is_finite():return flat
	return project(spin(unproject(flat),turn))

static func project(p: Vector2,turn:=0) -> Vector2:
	if turn:p=spin(p,turn)
	return Vector2(p.x - p.y, p.x + p.y) * HALF

static func pos(cell: int,turn:=0) -> Vector2:
	return project(offset(cell),turn)

static func unproject(screen: Vector2,turn:=0) -> Vector2:
	var p := screen / HALF
	var point:=Vector2(p.y + p.x, p.y - p.x) * 0.5
	return spin(point,-turn) if turn else point

static func pick(screen: Vector2,turn:=0) -> int:
	var p := unproject(screen,turn)
	return at(roundi(p.x), roundi(p.y))

static func point(line: Array, distance: float,turn:=0) -> Vector2:
	if line.size()==1:
		return pos(line.front(),turn)
	var i := clampi(floori(distance),0,line.size()-2)
	return pos(line[i],turn).lerp(pos(line[i+1],turn),clampf(distance-i,0,1))

static func near(cell: int, radius: float) -> Array:
	var result := []
	var p := offset(cell)
	var limit := ceili(radius)
	for x in range(-limit, limit + 1):
		for y in range(-limit, limit + 1):
			if x * x + y * y <= radius * radius:
				var target := at(int(p.x) + x, int(p.y) + y)
				if target != -1:
					result.append(target)
	return result

# A continuous shoreline shared by the land mask and terrain renderer.
static func elevation(p: Vector2, world_seed: int, size := 1, pieces := PackedVector4Array()) -> float:
	var a := (world_seed % 1009) * 0.063
	var scale:=Options.extent(size,not pieces.is_empty())
	var q:=p/scale
	var v := q + Vector2(1.7, 1.8)
	var angle := v.angle()
	var r: float = Options.RADII[size] + 1.15 * sin(5 * angle + a) + 0.73 * cos(8 * angle - a)
	r += 0.45 * sin(q.x * 1.25 - q.y * 0.62 + a) + 0.35 * sin(q.y * 1.65 + a)
	var level:=r-v.length()
	if not pieces.is_empty():
		level=Shores.shape(q,level,pieces)
	# Keep the landing, beach and first sea lane at their usual scale.
	var inlet := (p - Vector2(10.3, 0.55)).length() - 5.38
	var reef := 0.24 * sin(p.y * 1.3 + a) * smoothstep(0.0, 4.0, absf(p.y))
	if scale>1.0:
		level=level*scale+.32*sin(p.y*1.1+a)*cos(p.x*.9-a)+.17*sin(p.x*1.55+p.y*.63)
	level=minf(level,inlet+reef)
	if size>=2 or not pieces.is_empty():
		var rim := 17.76*scale-maxf(absf(p.x),absf(p.y))
		var mix_rim := maxf(0.0,1.6-absf(level-rim))
		level = minf(level,rim)-mix_rim*mix_rim/6.4
		if p.x>10.3:
			var gulf:=p.y-.55
			var width:=3.5
			if scale>1.0:
				var east:=p.x-10.3
				gulf-=2.2*sin(east*.23)*smoothstep(0.,8.,east)
				width+=east*.22
			level = minf(level,absf(gulf)-width+reef)
	return level

static func generate(world_seed: int, options := Options.STANDARD, original:=false, grouped:=true) -> Dictionary:
	var land := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	var pieces:=Shores.profile(world_seed,options)
	var size:int=Options.ORIGINAL if original else options["size"]
	var radius:=ceili(17.76*Options.extent(size,not pieces.is_empty()))
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var p:=Vector2(x,y)
			var altitude := elevation(p,world_seed,size,pieces)
			if altitude < 0.36:
				continue
			var i:=at(x,y)
			var grove := 0.25 + 0.19 * cos(p.x * 0.76 + world_seed) + 0.21 * sin(p.y * 0.88)
			var chance := rng.randf()
			var feature := ""
			if altitude >= 1.0 and p.length() > 4.15:
				if chance < 0.065:
					feature = "rock"
				elif chance < grove + 0.09:
					feature = "tree"
				var sample := posmod(hash(Vector2i(seed_key(i),world_seed)),1000)
				if options.resources==0 and sample<468:
					feature = ""
				elif options.resources==2 and feature=="" and sample<195:
					feature = "rock" if sample<41 else "tree"
			land[i] = feature
	# Frame the village and guarantee nearby timber and granite on every seed.
	for off in FIRST_GROVES:
		land[at(off.x, off.y)] = "tree"
	for off in [Vector2i(-1, -4), Vector2i(0, -4), Vector2i(1, -4)]:
		land[at(off.x, off.y)] = "rock"
	for off in [Vector2i(-4, 1), Vector2i(4, -1), Vector2i(4, 0), Vector2i(4, 1), Vector2i(4, 2), Vector2i(3, 3)]:
		land[at(off.x, off.y)] = ""
	if size==2 or not pieces.is_empty():
		# A beach may include offshore sandbars. No plot, tree, animal
		# or discovery belongs there if a road cannot reach it.
		var mainland:=connected(land)
		if mainland.size()!=land.size():
			for cell in land.keys():
				if not mainland.has(cell):land.erase(cell)
	if grouped:outcrops(land,world_seed,options.resources)
	return land

# Keep the stream for coasts, seed timber and historical ore intact.
# Give each fresh site a connected fan of two to six exposed faces.
static func outcrops(land:Dictionary,number:int,richness:int) -> void:
	var starter:=[at(-1,-4),at(0,-4),at(1,-4)]
	var candidates:=[]
	for n in land:
		if n in starter:continue
		if land[n]=="rock":land[n]=""
		if land[n]=="" and offset(n).length()>5.7 and not coast(land,n):candidates.append(n)
	var rng:=RandomNumberGenerator.new()
	rng.seed=number^0x8673
	var left:=roundi(land.size()*[.014,.026,.038][richness])
	while left>=2 and candidates:
		var i:=rng.randi_range(0,candidates.size()-1)
		var base:int=candidates[i]
		candidates[i]=candidates.back()
		candidates.pop_back()
		if land[base]!="":continue
		var vacant:=true
		for d in ROADS:
			if land.get(base+d)=="rock":
				vacant=false
				break
		if not vacant:continue
		var remaining:=mini(left,rng.randi_range(3,6))
		if left-remaining==1:remaining-=1
		var patch:=[base]
		var openings:=[]
		while patch.size()<remaining:
			for d in STEPS:
				var p:int=patch.back()+d
				if land.get(p)!="" or p in patch or p in openings:continue
				if offset(p).length()<=5.7 or coast(land,p) or offset(p).distance_squared_to(offset(base))>4.:continue
				if STEPS.any(func(step):return land.get(p+step)=="rock"):continue
				openings.append(p)
			if not openings:break
			patch.append(openings.pop_at(rng.randi_range(0,openings.size()-1)))
		if patch.size()<2:continue
		if left-patch.size()==1 and patch.size()>2:patch.pop_back()
		for n in patch:land[n]="rock"
		left-=patch.size()

static func coast(land: Dictionary, cell: int) -> bool:
	for step in STEPS:
		if not land.has(cell + step):
			return true
	return false

# Grade the bare ground first. Keep fractional ticks for the multiplicative
# surface bonus, even on a one-link road or a diagonal across a slope.
static func time_cost(a:int,b:int,paving:Dictionary,rise:=PackedByteArray(),fortified:={}) -> float:
	var length:=span(a,b)
	var cost:=roundi(10.*length)
	if not rise.is_empty() and rise[a]!=rise[b]:
		var change:=rise[b]-rise[a]
		var grade:=clampf(change/length,-13.,13.)
		var extra:=roundi(cost*grade*(.036 if change>0 else .019))
		cost+=maxi(1,extra) if change>0 else mini(-1,extra)
	if paving.has(a) and paving.has(b):return cost/2.25
	if fortified and fortified.has(edge(a,b)):return cost/1.5
	return float(cost)

static func duration(route:Array,paving:Dictionary,rise:=PackedByteArray(),fortified:={}) -> float:
	if route.is_empty():return COUNT*24.
	var cost:=0.
	for i in range(1,route.size()):
		cost+=time_cost(route[i-1],route[i],paving,rise,fortified)
	return cost

static func span(a:int,b:int) -> float:
	return 1. if b-a in STEPS else sqrt(2.)

# Time for one plot of ground at the even pace of a whole walk. Paving
# and slopes shorten or lengthen the trip. They never change the stride
# from one plot to the next, so nobody lurches ahead on a stone.
static func tempo(s:Dictionary,path:Array,reverse:=false) -> float:
	var cost:=0.
	var length:=0.
	var rise:PackedByteArray=s.get("rise",PackedByteArray())
	var wide:Dictionary=s.get("fortified",{})
	for i in range(1,path.size()):
		cost+=time_cost(path[i],path[i-1],s.paving,rise,wide) if reverse else time_cost(path[i-1],path[i],s.paving,rise,wide)
		length+=span(path[i-1],path[i])
	return cost/length if length else 10.

# Spend this step at the pace of the trip. Rendering uses the identical
# operation with a fractional budget between ticks. A walker who noted
# the pace on setting out passes it in and keeps it to the end.
static func walk(s:Dictionary,path:Array,pos:float,budget:float,until:=-1,pace:=0.) -> float:
	var end:=until if until>=0 else path.size()-1
	if pos>=end or budget<=0.:return pos
	if pace<=0.:pace=tempo(s,path)
	while pos<end and budget>0.:
		var i:=floori(pos)
		var rate:=pace*span(path[i],path[i+1])
		var needed:float=(i+1.-pos)*rate
		if budget+.000001<needed:return pos+budget/rate
		budget-=needed
		pos=i+1.
	return pos

# Cover a distance of ground along a road towards a plot. Return the
# new position and the part of the distance that was left over.
static func cover(path:Array,pos:float,target:int,reach:float) -> Array:
	while reach>0. and pos!=target:
		var ahead:=target>pos
		var i:=floori(pos) if ahead else ceili(pos)-1
		var stop:=float(i+1 if ahead else i)
		var length:=span(path[i],path[i+1])
		var room:=absf(stop-pos)*length
		if reach+.000001<room:
			return [pos+(reach if ahead else -reach)/length,0.]
		reach=maxf(0.,reach-room)
		pos=stop
	return [pos,reach]

# Road links have the same key in either direction. A null index means open
# terrain for a proposed road, animal trail or mainland search.
static func edge(a: int, b: int) -> int:
	return mini(a,b) * COUNT + maxi(a,b)

static func road_edge(land: Dictionary, links: Dictionary, a: int, b: int) -> bool:
	var d:=b-a
	if d not in ROADS or absi(b%SIDE-a%SIDE)>1:return false
	if d in STEPS:return true
	# Two sloping grid links can cross halfway between plots. There is
	# no flag there, so they cannot intersect. Never bridge the water.
	var x:=a+(b%SIDE-a%SIDE)
	var y:=b-(b%SIDE-a%SIDE)
	return land.has(x) and land.has(y) and not links.has(edge(x,y))

# Find a path through empty cells or follow an existing road graph.
# A negative end means the nearest cell already connected to the Hall.
static func path(start: int, end: int, walkable: Dictionary, goals := {}, freight := false, paving := {}, edges = null, survey: Dictionary = {}, exits: Array = [], rise:=PackedByteArray(), fortified:={}) -> Array:
	if start < 0 or (end < 0 and goals.is_empty()):
		return []
	var streets:bool=edges!=null or not survey.is_empty()
	if not survey.is_empty() and rise.is_empty():rise=survey.get("rise",PackedByteArray())
	var weighted:=streets or not rise.is_empty() or (freight and (paving or fortified))
	var cost := {start: 0}
	var parent := {start: -1}
	var queue := [start]
	var cursor := 0
	while cursor < queue.size():
		if weighted:
			# Dijkstra with a small frontier and deterministic tie breaking.
			var first := cursor
			for i in range(cursor+1,queue.size()):
				if cost[queue[i]] < cost[queue[first]]:
					first = i
			var chosen: int = queue[first]
			queue[first] = queue[cursor]
			queue[cursor] = chosen
		var here: int = queue[cursor]
		cursor += 1
		if here == end or goals.has(here):
			var result := []
			while here != -1:
				result.append(here)
				here = parent[here]
			result.reverse()
			return result
		for step in ROADS if streets else STEPS:
			if here==start and exits and step not in exits:continue
			var n: int = here + step
			if edges != null and not edges.has(edge(here,n)):
				continue
			if edges == null and freight and (here == start or here == HOME) and (n == end or n == HOME):
				continue
			if not (n == end or walkable.has(n) or goals.has(n)):
				continue
			if survey and step not in STEPS:
				if survey.sites.has(here) or survey.sites.has(n) or not road_edge(survey.land,survey.links,here,n):continue
			if not weighted and parent.has(n):
				continue
			if weighted:
				var next_time: float = cost[here] + time_cost(here,n,paving,rise,fortified)
				if next_time >= cost.get(n,COUNT*24):
					continue
				cost[n] = next_time
			if not parent.has(n):
				queue.append(n)
			parent[n] = here
	return []

static func hall(s:Dictionary, cell:int) -> bool:
	return cell==HOME or (s.has("landings") and cell in s.landings)

static func halls(s:Dictionary) -> Array:
	return [HOME]+s.landings if s.has("landings") else [HOME]

static func connected(roads: Dictionary, edges = null, roots:=[HOME]) -> Dictionary:
	var seen := {}
	var queue := roots.duplicate()
	for root in roots:seen[root]=true
	var cursor := 0
	while cursor < queue.size():
		var here: int = queue[cursor]
		cursor += 1
		for step in ROADS if edges!=null else STEPS:
			var n: int = here + step
			if roads.has(n) and not seen.has(n) and (edges == null or edges.has(edge(here,n))):
				queue.append(n)
				seen[n] = true
	return seen

# Once a building stops trading its fire still occupies the ground.
static func occupied(s:Dictionary,cell:int) -> bool:
	return s.sites.has(cell) or (s.has("burns") and s.burns is Dictionary and s.burns.has(cell))
