extends RefCounted

const Shores = preload("shores.gd")
const Options = preload("island_options.gd")

# Cells use integer keys. The origin of the public offsets is the Hall.
# The address space is a rhombus of the triangle lattice. It holds the
# widest coast, 56 edges from the Hall in every direction.
const SIDE := 135
const COUNT := SIDE * SIDE
const CENTER := 67
const HOME := CENTER * SIDE + CENTER
# Each triangle uses the same diagonal as Relief.ground. STEPS orders
# search ties along the chart axes first. FAN orders the same edges
# clockwise for rotation, face samples and the dual cells of the map.
const AXES := [1, SIDE, -1, -SIDE]
const FAN := [1, SIDE+1, SIDE, -1, -SIDE-1, -SIDE]
# The triangles around a point, face i between FAN[i-1] and FAN[i], as
# offsets from twice its cell (terrain.gd).
const FACES:=[1-2*SIDE,0,1,-2,-1-2*SIDE,-2-2*SIDE]
const FORWARD := [FAN[0],FAN[2],FAN[1]]
const STEPS := [FAN[0],FAN[2],FAN[3],FAN[5],FAN[1],FAN[4]]
const RING := [2,SIDE+2,2*SIDE+2,2*SIDE+1,2*SIDE,SIDE-1,
	-2,-SIDE-2,-2*SIDE-2,-2*SIDE-1,-2*SIDE,1-SIDE]
# Keep both banks of the starting inlet and the first channel inside
# the claim when measured on the oblique axes.
const HALL_RADIUS := 9.0
# Settlers II walks every figure one flat edge in 20 game frames, one second
# at normal speed (RttR figures/noFigure.cpp:228). Ten ticks are three wall
# seconds, so one edge takes 10/3 ticks for everybody.
const EDGE_TICKS := 10.0/3.0
# Walkers spend a budget of ten units per flat edge (time_cost); PACE is
# that budget per tick at the Settlers II speed.
const PACE := 10.0/EDGE_TICKS

# RttR nodeObjs/noMovable.cpp:73-97: uphill by one height step (5 px) takes
# 1.5 times as long, two or three steps twice, four or more three times.
# Walking downhill is never faster.
static func climb(change:float) -> float:
	var steps:=roundi(change/5.)
	if steps<=0:return 1.
	if steps==1:return 1.5
	if steps<=3:return 2.
	return 3.
# The artwork is drawn on a 2:1 isometric plane. Its four walls face
# the diagonals of this box; heading and the chart still use it.
const HALF := Vector2(64, 32)
# Every edge is the same length on the ground, as in Settlers II. At the
# first bearing the rows run straight across the screen: neighbours on a
# row are EDGE apart, the rows above and below half an edge to the side.
const EDGE := 64.0
const RISE := 0.8660254037844386
const SQUASH := 0.5
const WOOD := .40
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

# Lattice coordinates to the ground plane in edge lengths, and back.
# The x axis runs along a row; y steps down-left and x+y down-right.
static func ground(p:Vector2) -> Vector2:
	return Vector2(p.x-.5*p.y,RISE*p.y)

static func lattice(g:Vector2) -> Vector2:
	var y:=g.y/RISE
	return Vector2(g.x+.5*y,y)

# The stored map always has bearing zero. A quarter turn of the ground
# preserves depth and foreshortening in the 2:1 projection.
static func spin(p:Vector2,turn:int) -> Vector2:
	match turn & 3:
		1:return Vector2(-p.y,p.x)
		2:return -p
		3:return Vector2(p.y,-p.x)
	return p

# Screen-facing art has four walls on the isometric diagonals. Four of
# the six edges lie 15 degrees from a wall. The two along a row lie
# between two walls and use the front one, so a door faces the viewer.
# A quarter turn moves every edge on by one wall. The flag stays on its edge.
const WALLS := {1:0, SIDE+1:0, SIDE:1, -1:1, -SIDE-1:2, -SIDE:3}
static func side(step:int,turn:int) -> int:
	if not step or not WALLS.has(step):return 0
	return AXES[(WALLS[step]+turn)&3]

# The middle of a drawn wall, on the 2:1 diagonals of the artwork.
static func wall(side_step:int) -> Vector2:
	match side_step:
		1:return HALF
		SIDE:return Vector2(-HALF.x,HALF.y)
		-1:return -HALF
		-SIDE:return Vector2(HALF.x,-HALF.y)
	return Vector2.ZERO

static func reorient(flat:Vector2,turn:int) -> Vector2:
	if not turn or not flat.is_finite():return flat
	return project(unproject(flat),turn)

static func project(p: Vector2,turn:=0) -> Vector2:
	var g:=ground(p)*EDGE
	if turn:g=spin(g,turn)
	return Vector2(g.x,g.y*SQUASH)

static func pos(cell: int,turn:=0) -> Vector2:
	return project(offset(cell),turn)

static func unproject(screen: Vector2,turn:=0) -> Vector2:
	var g:=Vector2(screen.x,screen.y/SQUASH)
	if turn:g=spin(g,-turn)
	return lattice(g/EDGE)

# Consecutive triangle centres form a shared boundary across an edge.
static func corner(index:int,turn:=0) -> Vector2:
	var a:int=FAN[posmod(index,6)]
	var b:int=FAN[posmod(index+1,6)]
	return (pos(HOME+a,turn)+pos(HOME+b,turn))/3.

# Heights only move a point straight up the screen. Search the lattice
# under a vertical strip from the pointer down to the highest summit and
# compare actual screen distances, breaking ties by stable map address.
static func pick(screen:Vector2,turn:=0,rise:=PackedByteArray(),summit:=0) -> int:
	if not screen.is_finite():return -1
	var radius:=EDGE
	var closest:=-1
	var best:=radius*radius
	var a:=unproject(screen+Vector2(-radius,-radius),turn)
	var b:=unproject(screen+Vector2(radius,-radius),turn)
	var c:=unproject(screen+Vector2(-radius,summit+radius),turn)
	var d:=unproject(screen+Vector2(radius,summit+radius),turn)
	var low:=Vector2(minf(minf(a.x,b.x),minf(c.x,d.x)),minf(minf(a.y,b.y),minf(c.y,d.y))).floor()
	var high:=Vector2(maxf(maxf(a.x,b.x),maxf(c.x,d.x)),maxf(maxf(a.y,b.y),maxf(c.y,d.y))).ceil()
	for y in range(int(low.y),int(high.y)+1):
		for x in range(int(low.x),int(high.x)+1):
			var cell:=at(x,y)
			if cell<0:continue
			var h:=0 if rise.is_empty() else rise[cell]
			var projected:=project(Vector2(x,y),turn)-Vector2(0,h)
			var dist:=projected.distance_squared_to(screen)
			if dist<best or (dist==best and (closest<0 or cell<closest)):
				best=dist
				closest=cell
	return closest

static func point(line: Array, distance: float,turn:=0) -> Vector2:
	if line.size()==1:
		return pos(line.front(),turn)
	var i := clampi(floori(distance),0,line.size()-2)
	return pos(line[i],turn).lerp(pos(line[i+1],turn),clampf(distance-i,0,1))

# Ground distance in units of one edge. The two positive basis vectors
# enclose 120 degrees. Projection and altitude never change a radius.
static func squared(p:Vector2) -> float:
	return p.x*p.x+p.y*p.y-p.x*p.y

static func distance_squared(a:int,b:int) -> float:
	return squared(offset(a)-offset(b))

# Edges on the shortest walk across the lattice, as RttR's CalcDistance.
static func hops(a:int,b:int) -> int:
	var d:=offset(a)-offset(b)
	if d.x*d.y>=0.:return int(maxf(absf(d.x),absf(d.y)))
	return int(absf(d.x)+absf(d.y))

static func distance(a:int,b:=HOME) -> float:
	return sqrt(distance_squared(a,b))

static func near(cell: int, radius: float) -> Array:
	var result := []
	var p := offset(cell)
	var limit := ceili(2.*radius/sqrt(3.))
	for x in range(-limit, limit + 1):
		for y in range(-limit, limit + 1):
			if squared(Vector2(x,y)) <= radius*radius:
				var target := at(int(p.x) + x, int(p.y) + y)
				if target != -1:
					result.append(target)
	return result

# All points at most r edges away: the hexagon RttR claims territory in
# (world/MapBase.cpp:121-138, TerritoryRegion.cpp:154). 3r(r+1)+1 points.
static func within(cell: int, r: float) -> Array:
	var result := []
	var p := offset(cell)
	var limit := floori(r)
	for x in range(-limit, limit + 1):
		for y in range(-limit, limit + 1):
			var edges := maxi(absi(x),absi(y)) if x*y>=0 else absi(x)+absi(y)
			if edges <= limit:
				var target := at(int(p.x) + x, int(p.y) + y)
				if target != -1:
					result.append(target)
	return result

# A continuous shoreline shared by the land mask and terrain renderer.
# Callers pass lattice coordinates. The coast is shaped on the ground,
# so circles stay round on the equilateral triangles.
static func elevation(lattice_point: Vector2, world_seed: int, size := 1, pieces := PackedVector4Array()) -> float:
	var p:=ground(lattice_point)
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

# Settlers II gives each triangle its own terrain. Sample a face at its
# centre, one third of the way to each of its corners.
static func land_faces(p:Vector2, world_seed:int, size:int, pieces:PackedVector4Array, altitude:=INF) -> int:
	if altitude==INF:altitude=elevation(p,world_seed,size,pieces)
	if altitude>=1.:return 6
	if altitude<-1.:return 0
	var count:=0
	for i in 6:
		var mid:Vector2=(offset(HOME+FAN[i])+offset(HOME+FAN[i-1]))/3.
		if elevation(p+mid,world_seed,size,pieces)>=0.:count+=1
	return count

static func generate(world_seed: int, options := Options.STANDARD, original:=false, grouped:=true) -> Dictionary:
	var land := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	var pieces:=Shores.profile(world_seed,options)
	var size:int=Options.ORIGINAL if original else Options.map_size(options)
	# A ground circle of this radius spans 2/sqrt(3) as many lattice steps.
	var radius:=mini(CENTER-1,ceili(17.76*Options.extent(size,not pieces.is_empty())/RISE)+1)
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var p:=Vector2(x,y)
			var altitude := elevation(p,world_seed,size,pieces)
			# A point belongs to the land when any of its triangles is dry.
			if land_faces(p,world_seed,size,pieces,altitude)==0:
				continue
			var i:=at(x,y)
			# Trees stand in woods with open meadow between, as on a
			# Settlers II map: a lone tree leaves its six neighbours huts.
			var q:=ground(p)
			var grove := 0.25 + 0.19 * cos(q.x * 0.76 + world_seed) + 0.21 * sin(q.y * 1.02 + q.x * .31)
			var chance := rng.randf()
			var feature := ""
			if altitude >= 1.0 and q.length() > 4.15:
				if chance < 0.065:
					feature = "rock"
				elif chance < 0.065 + 0.9*smoothstep(WOOD-.07, WOOD+.07, grove):
					feature = "tree"
				var sample := posmod(hash(Vector2i(seed_key(i),world_seed)),1000)
				if options.resources==0 and sample<468:
					feature = ""
				elif options.resources==2 and feature=="" and sample<195 and grove>WOOD-.12:
					feature = "rock" if sample<41 else "tree"
			land[i] = feature
	# Frame the village and guarantee nearby timber and granite on every seed.
	for off in FIRST_GROVES:
		land[at(off.x, off.y)] = "tree"
	# Two points from the prepared quarry: Settlers II takes only a flag
	# beside granite.
	for off in [Vector2i(-1, -5), Vector2i(0, -5), Vector2i(1, -5)]:
		land[at(off.x, off.y)] = "rock"
	for off in [Vector2i(-4, 1), Vector2i(4, -1), Vector2i(4, 0), Vector2i(4, 1), Vector2i(4, 2), Vector2i(3, 3)]:
		land[at(off.x, off.y)] = ""
	if size>=2 or not pieces.is_empty():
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
	var starter:=[at(-1,-5),at(0,-5),at(1,-5)]
	var candidates:=[]
	for n in land:
		if n in starter:continue
		if land[n]=="rock":land[n]=""
		if land[n]=="" and distance(n)>5.7 and not coast(land,n):candidates.append(n)
	scatter(land,candidates,number^0x8673,granite(land,richness))

# Granite faces on an island of this size.
static func granite(land:Dictionary,richness:int) -> int:
	return roundi(land.size()*[.014,.026,.038][richness])

# Lay up to this many granite faces in groups of two to six on the
# candidates. → how many found no place.
static func scatter(land:Dictionary,candidates:Array,number:int,left:int) -> int:
	var rng:=RandomNumberGenerator.new()
	rng.seed=number
	var room:={}
	for n in candidates:room[n]=true
	while left>=2 and candidates:
		var i:=rng.randi_range(0,candidates.size()-1)
		var base:int=candidates[i]
		candidates[i]=candidates.back()
		candidates.pop_back()
		if land[base]!="":continue
		var vacant:=true
		for d in STEPS:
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
				if not room.has(p) or distance_squared(p,base)>4.:continue
				if STEPS.any(func(step):return land.get(p+step)=="rock"):continue
				openings.append(p)
			if not openings:break
			patch.append(openings.pop_at(rng.randi_range(0,openings.size()-1)))
		if patch.size()<2:continue
		if left-patch.size()==1 and patch.size()>2:patch.pop_back()
		for n in patch:land[n]="rock"
		left-=patch.size()
	return left

static func coast(land: Dictionary, cell: int) -> bool:
	for step in STEPS:
		if not land.has(cell + step):
			return true
	return false

# Ten units per flat edge, times the Settlers II climb factor of the
# height change per edge. An improved road speeds every walker on it:
# 1.25 times on a widened road and 1.5 times on stone (owner, 2026-12-21).
static func time_cost(a:int,b:int,paving:Dictionary,rise:=PackedByteArray(),fortified:={}) -> float:
	var length:=span(a,b)
	var cost:=10.*length
	if not rise.is_empty() and rise[a]!=rise[b]:
		cost*=climb((rise[b]-rise[a])/length)
	if paving.has(edge(a,b)):return cost/1.5
	if fortified and fortified.has(edge(a,b)):return cost/1.25
	return cost

static func duration(route:Array,paving:Dictionary,rise:=PackedByteArray(),fortified:={}) -> float:
	if route.is_empty():return COUNT*24.
	var cost:=0.
	for i in range(1,route.size()):
		cost+=time_cost(route[i-1],route[i],paving,rise,fortified)
	return cost

static func span(a:int,b:int) -> float:
	return 1. if b-a in STEPS else distance(a,b)

# Time for one plot of ground at the even pace of a whole walk. Paving
# and slopes shorten or lengthen the trip. They never change the stride
# from one plot to the next, so nobody lurches ahead on a stone.
# On roads laid in bends a slope costs a carrier half as much (research.gd).
static func tempo(s:Dictionary,path:Array,reverse:=false,bends:=false) -> float:
	var cost:=0.
	var length:=0.
	var rise:PackedByteArray=s.get("rise",PackedByteArray())
	var wide:Dictionary=s.get("fortified",{})
	for i in range(1,path.size()):
		var step:=time_cost(path[i],path[i-1],s.paving,rise,wide) if reverse else time_cost(path[i-1],path[i],s.paving,rise,wide)
		if bends:step=(step+time_cost(path[i-1],path[i],s.paving,PackedByteArray(),wide))/2.
		cost+=step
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

# Stone lies on a link between two points. A flag stands on paved
# ground when any of its own links is paved; a crossing dirt road stays dirt.
static func stone(paving:Dictionary,cell:int) -> bool:
	for d in STEPS:
		if paving.has(edge(cell,cell+d)):return true
	return false

static func pave(paving:Dictionary,line:Array) -> bool:
	var changed:=false
	for i in range(1,line.size()):
		var key:=edge(line[i-1],line[i])
		if not paving.has(key):
			paving[key]=true
			changed=true
	return changed

# Road links have the same key in either direction. A null index means open
# terrain for a proposed road, animal trail or mainland search.
static func edge(a: int, b: int) -> int:
	return mini(a,b) * COUNT + maxi(a,b)

static func adjacent(a:int,b:int) -> bool:
	return a>=0 and a<COUNT and b>=0 and b<COUNT and b-a in STEPS and absi(b%SIDE-a%SIDE)<=1

# Find a path through empty cells or follow an existing road graph.
# A negative end means the nearest cell already connected to the Hall.
# The coast is drawn as a smooth line, so a stretch between two water
# triangles lies in the sea even where both its ends touch the shore. RttR
# PathConditionHuman.h:30-45 keeps walkers off it, and here roads too.
static func awash(s:Dictionary,a:int,b:int) -> bool:
	if not s.has("terrain"):return false
	var k:=FAN.find(b-a)
	return k>=0 and s.terrain[2*a+FACES[k]]==0 and s.terrain[2*a+FACES[(k+1)%6]]==0

static func path(start: int, end: int, walkable: Dictionary, goals := {}, freight := false, paving := {}, edges = null, survey: Dictionary = {}, exits: Array = [], rise:=PackedByteArray(), fortified:={}) -> Array:
	if start < 0 or start >= COUNT or end >= COUNT or (end < 0 and goals.is_empty()):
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
		for step in STEPS:
			if here==start and exits and step not in exits:continue
			var n: int = here + step
			if n<0 or n>=COUNT or absi(n%SIDE-here%SIDE)>1:continue
			if edges != null and not edges.has(edge(here,n)):
				continue
			if edges == null and freight and (here == start or here == HOME) and (n == end or n == HOME):
				continue
			if not (n == end or walkable.has(n) or goals.has(n)):
				continue
			if not weighted and parent.has(n):
				continue
			if not survey.is_empty() and awash(survey,here,n):continue
			if weighted:
				var next_time: float = cost[here] + time_cost(here,n,paving,rise,fortified)
				if next_time >= cost.get(n,COUNT*24):
					continue
				cost[n] = next_time
			if not parent.has(n):
				queue.append(n)
			parent[n] = here
	return []

static func home(s:Dictionary) -> int:
	return s.get("home",HOME)

static func hall(s:Dictionary, cell:int) -> bool:
	return cell==home(s) or (s.has("landings") and cell in s.landings)

static func halls(s:Dictionary) -> Array:
	return [home(s)]+s.landings if s.has("landings") else [home(s)]

# Every place that takes in and gives out goods and people: the Halls and
# the finished storehouses (Settlers II warehouses, warehouses.gd).
static func hub(s:Dictionary, cell:int) -> bool:
	return hall(s,cell) or (s.has("stores") and cell in s.stores)

static func hubs(s:Dictionary) -> Array:
	return halls(s)+s.stores if s.has("stores") else halls(s)

static func connected(roads: Dictionary, edges = null, roots:=[HOME]) -> Dictionary:
	var seen := {}
	var queue := roots.duplicate()
	for root in roots:seen[root]=true
	var cursor := 0
	while cursor < queue.size():
		var here: int = queue[cursor]
		cursor += 1
		for step in STEPS:
			var n: int = here + step
			if n<0 or n>=COUNT or absi(n%SIDE-here%SIDE)>1:continue
			if roads.has(n) and not seen.has(n) and (edges == null or edges.has(edge(here,n))):
				queue.append(n)
				seen[n] = true
	return seen

# Once a building stops trading its fire still occupies the ground.
static func occupied(s:Dictionary,cell:int) -> bool:
	return s.sites.has(cell) or (s.has("foreign") and s.foreign.has(cell)) or (s.has("burns") and s.burns is Dictionary and s.burns.has(cell))
