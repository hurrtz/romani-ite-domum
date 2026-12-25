extends RefCounted

# Settlers II gives every triangle of the lattice its own terrain (RttR
# libGamedata/gameData/TerrainDesc.h, data/RTTR/gamedata/world/greenland.lua).
# A point sees the six triangles around it; what it allows follows RttR
# world/BQCalculator.h:31-77, pathfinding/PathConditionReachable.h:16-37 and
# world/GameWorldBase.cpp:126-145.
const G=preload("grid.gd")
const Shores=preload("shores.gd")
const Options=preload("island_options.gd")

enum { WATER, MEADOW, MOUNTAIN, DESERT, SWAMP, LAVA, SNOW }
const NAMES:=["Water","Meadow","Mountain","Desert","Swamp","Lava","Snow"]
# TerrainDesc::getBQ: buildable meadow takes a castle, mineable mountain a
# mine, walkable desert a flag; water and swamp are unwalkable and lava
# and snow are dangerous: nothing may stand on any point touching them.
enum Use { NOTHING, DANGER, FLAG, BUILD, MINE }
const USE:=[Use.NOTHING,Use.BUILD,Use.MINE,Use.FLAG,Use.NOTHING,Use.DANGER,Use.DANGER]
# What the six triangles leave a point (BQCalculator.h:57-77).
enum Point { NOTHING, FLAG, MINE, BUILD }

# Triangle A of a point spans it, its east and its south-east neighbour;
# triangle B its south-east and south neighbour. Index 2*cell for A and
# 2*cell+1 for B. FACES lists the six around a point in G.FAN order: face
# i lies between FAN[i-1] and FAN[i].
const FACES:=G.FACES

static func face(cell:int,i:int) -> int:
	return 2*cell+FACES[posmod(i,6)]

# The centre of a triangle in lattice coordinates.
static func centre(f:int) -> Vector2:
	var o:=G.offset(f>>1)
	return o+(Vector2(2.,1.) if f&1==0 else Vector2(1.,2.))/3.

static func corners(f:int) -> Array:
	var o:=f>>1
	return [o,o+1,o+G.SIDE+1] if f&1==0 else [o,o+G.SIDE+1,o+G.SIDE]

static func kind(s:Dictionary,f:int) -> int:
	if s.has("terrain"):return s.terrain[f]
	# Hand-made fixtures without a terrain layer: dry meadow everywhere.
	for n in corners(f):
		if s.land.has(n):return MEADOW
	return WATER

static func around(s:Dictionary,cell:int) -> Array:
	var result:=[]
	for i in 6:result.append(kind(s,face(cell,i)))
	return result

static func touches(s:Dictionary,cell:int,code:int) -> bool:
	for i in 6:
		if kind(s,face(cell,i))==code:return true
	return false

static func quality(s:Dictionary,cell:int) -> int:
	if not s.land.has(cell):return Point.NOTHING
	var build:=0
	var mine:=0
	var walk:=0
	for i in 6:
		match USE[kind(s,face(cell,i))]:
			Use.DANGER:return Point.NOTHING
			Use.BUILD:build+=1
			Use.MINE:mine+=1
			Use.FLAG:walk+=1
	if mine==6:return Point.MINE
	if build==6:return Point.BUILD
	return Point.FLAG if build+mine+walk else Point.NOTHING

# A flag, a road and a walker need one walkable triangle and no danger.
static func passable(s:Dictionary,cell:int) -> bool:
	return quality(s,cell)!=Point.NOTHING

static func mountain(s:Dictionary,cell:int) -> bool:
	return quality(s,cell)==Point.MINE

# RttR PathConditionHuman.h:30-45: an edge between two flanking triangles
# that are both unwalkable, or beside danger, cannot be crossed off-road.
static func crossing(s:Dictionary,a:int,b:int) -> bool:
	var k:=G.FAN.find(b-a)
	if k<0:return false
	var left:int=USE[kind(s,face(a,k))]
	var right:int=USE[kind(s,face(a,k+1))]
	if left==Use.DANGER or right==Use.DANGER:return false
	return left>=Use.FLAG or right>=Use.FLAG

# The ground of an island never changes, and a search off the road asks for
# it at every step. Remember per point: bit k for a step along G.STEPS[k],
# STAND for the point itself, KNOWN once both are worked out.
const STAND:=1<<6
const KNOWN:=1<<7
static var remembered:={}

static func footing(s:Dictionary) -> PackedByteArray:
	var key:=hash(s.get("terrain"))
	if not remembered.has(key) or not s.has("terrain"):
		if remembered.size()>3:remembered.clear()
		var fresh:=PackedByteArray()
		fresh.resize(G.COUNT)
		remembered[key]=fresh
	return remembered[key]

static func footed(s:Dictionary,cell:int) -> int:
	var bits:=KNOWN
	if quality(s,cell)!=Point.NOTHING:bits|=STAND
	for k in 6:
		if crossing(s,cell,cell+G.STEPS[k]):bits|=1<<k
	return bits

# Every point a figure may cross on foot, for G.path walkable sets.
static func walkable(s:Dictionary) -> Dictionary:
	var result:={}
	for cell in s.land:
		if passable(s,cell):result[cell]=true
	return result

# Why a point takes no building, from its ground alone.
static func reason(s:Dictionary,cell:int) -> String:
	if not s.land.has(cell):return "Choose dry land"
	var seen:=around(s,cell)
	if LAVA in seen:return "Nothing stands beside lava"
	if SNOW in seen:return "Nothing stands beside snow"
	match quality(s,cell):
		Point.NOTHING:return "Swamp takes no flag" if SWAMP in seen else "Choose dry land"
		Point.MINE:return "Mountain ground takes mines"
	if WATER in seen:return "Water touches this point"
	if MOUNTAIN in seen:return "Edge of the mountain"
	if SWAMP in seen:return "Swamp touches this point"
	if DESERT in seen:return "Desert takes only flags"
	return ""

static func flag_reason(s:Dictionary,cell:int) -> String:
	if passable(s,cell):return ""
	var seen:=around(s,cell)
	if LAVA in seen:return "Nothing stands beside lava"
	if SNOW in seen:return "Nothing stands beside snow"
	if SWAMP in seen:return "Swamp takes no flag"
	return "Only a shore can take a flag"

static func glyph(s:Dictionary,cell:int) -> String:
	var seen:=around(s,cell)
	if LAVA in seen:return "L"
	if SNOW in seen:return "S"
	match quality(s,cell):
		Point.MINE:return "M"
		Point.BUILD:return "."
		Point.NOTHING:return "w" if SWAMP in seen else "~"
	if SWAMP in seen:return "w"
	if DESERT in seen:return "d"
	if MOUNTAIN in seen:return "m"
	return ","

# Generation ----------------------------------------------------------

static func noise(number:int,frequency:float) -> FastNoiseLite:
	var source:=FastNoiseLite.new()
	source.seed=number
	source.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.frequency=frequency
	source.fractal_type=FastNoiseLite.FRACTAL_FBM
	source.fractal_octaves=3
	source.fractal_gain=.47
	return source

# Ridges where the long chain noise peaks, and two foothills between the
# landing and the first outlying settlements. Ground coordinates.
static func ridge(s:Dictionary,chain:FastNoiseLite,p:Vector2) -> float:
	var region:int=s.options.get("landscape",0)
	var bend:=.36*sin(s.seed*.043)
	var ranges:=smoothstep(.22,.40,chain.get_noise_2dv(p))
	if region==Shores.Region.WETLANDS:ranges*=.63
	if region==Shores.Region.FJORDS:ranges*=1.24
	var north:=((p-Vector2(-5.+bend,-8.5)).rotated(.35+bend*.55)/Vector2(7.5,4.2)).length()
	var west:=((p-Vector2(-8.4,7.6+bend)).rotated(.55)/Vector2(5.,4.)).length()
	var backbone:=smoothstep(0.,.36,maxf(0.,1.16-minf(north,west)))
	return maxf(ranges/.62,backbone/.3)

# Points of the prepared village and its streets stay meadow.
const PREPARED:=[Vector2(-4,1),Vector2(-3,1),Vector2(-2,1),Vector2(-1,1),Vector2(0,1),Vector2(1,1),
	Vector2(2,1),Vector2(3,1),Vector2(4,1),Vector2(5,1),Vector2(-3,0),Vector2(-1,2),Vector2(0,2),
	Vector2(0,3),Vector2(0,-3),Vector2(1,-2),Vector2(2,-1),Vector2(2,0),Vector2(2,2),Vector2(2,3),
	Vector2(3,3),Vector2(3,2),Vector2(4,3),Vector2(4,4),Vector2(1,-1),Vector2(3,-2),Vector2(3,-1),
	Vector2(3,0),Vector2(2,-3),Vector2(3,-3),Vector2(4,-2)]

# Mountain triangles keep the landing free: none within this many edges
# of the Hall or touching the prepared village.
const OPEN_HEART:=5
# Desert and swamp stay outside the first claim.
const OPEN_CLAIM:=10

static func paint(s:Dictionary) -> PackedByteArray:
	var t:=PackedByteArray()
	t.resize(2*G.COUNT)
	var size:=Options.chart(s)
	var pieces:=Shores.profile(s.seed,s.options)
	var owners:={}
	for cell in s.land:
		for o in [cell,cell-1,cell-G.SIDE,cell-G.SIDE-1]:owners[o]=true
	var order:Array=owners.keys()
	order.sort()
	var faces:=[]
	for o in order:
		for f in [2*o,2*o+1]:
			if corners(f).any(func(n):return s.land.has(n)) and G.elevation(centre(f),s.seed,size,pieces)>=0.:
				t[f]=MEADOW
				faces.append(f)
	var mix:=Options.terrain_mix(s)
	var keep:={}
	for p in PREPARED:keep[G.at(int(p.x),int(p.y))]=true
	# The first granite lies on meadow like all the rest.
	for x in [-1,0,1]:keep[G.at(x,-5)]=true
	var chain:=noise(s.seed^0x9135,.046)
	for f in faces:
		var ends:=corners(f)
		if ends.any(func(n):return keep.has(n) or G.hops(n,G.HOME)<=OPEN_HEART):continue
		if ridge(s,chain,G.ground(centre(f)))>=1.:t[f]=MOUNTAIN
	# Desert on dry ground and swamp in low hollows, by landscape.
	var dry:=noise(s.seed^0x51d3,.11)
	var wet:=noise(s.seed^0x3a77,.13)
	for f in faces:
		if t[f]!=MEADOW:continue
		var ends:=corners(f)
		if ends.any(func(n):return G.hops(n,G.HOME)<=OPEN_CLAIM or not s.land.has(n)):continue
		var p:=G.ground(centre(f))
		if dry.get_noise_2dv(p)>mix.desert:t[f]=DESERT
		elif wet.get_noise_2dv(p)>mix.swamp:t[f]=SWAMP
	# Snow on the highest peaks and, rarely, lava in a crater.
	var depth:=depths(s,t)
	var top:=0
	for n in depth:top=maxi(top,depth[n])
	for f in faces:
		if t[f]!=MOUNTAIN:continue
		var low:=99
		for n in corners(f):low=mini(low,depth.get(n,0))
		if mix.lava>0 and low>=maxi(mix.lava,top):t[f]=LAVA
		elif mix.snow>0 and low>=maxi(mix.snow,top-1):t[f]=SNOW
	unblock(s,t,faces)
	return t

# Edges from the nearest point that is not inside a mountain. A point
# inside has six mountain triangles; points on the rim count zero.
static func depths(s:Dictionary,t:PackedByteArray) -> Dictionary:
	var depth:={}
	var queue:=[]
	var order:Array=s.land.keys()
	order.sort()
	for cell in order:
		var inside:=true
		for i in 6:
			if t[face(cell,i)] not in [MOUNTAIN,SNOW,LAVA]:
				inside=false
				break
		if not inside:
			depth[cell]=0
			queue.append(cell)
	var cursor:=0
	while cursor<queue.size():
		var here:int=queue[cursor]
		cursor+=1
		for d in G.STEPS:
			var n:int=here+d
			if s.land.has(n) and not depth.has(n):
				depth[n]=depth[here]+1
				queue.append(n)
	return depth

# Swamp must never cut off part of the island. Drain any swamp triangle
# beside a walkable point that the Hall cannot reach on foot.
static func unblock(s:Dictionary,t:PackedByteArray,faces:Array) -> void:
	var probe:={"land":s.land,"terrain":t}
	for attempt in 8:
		var reach:={G.HOME:true}
		var queue:=[G.HOME]
		var cursor:=0
		while cursor<queue.size():
			var here:int=queue[cursor]
			cursor+=1
			for d in G.STEPS:
				var n:int=here+d
				if reach.has(n) or not passable(probe,n) or not crossing(probe,here,n):continue
				reach[n]=true
				queue.append(n)
		var drained:=false
		for cell in s.land:
			if reach.has(cell) or not passable(probe,cell):continue
			for i in 6:
				var f:=face(cell,i)
				if t[f]==SWAMP:
					t[f]=MEADOW
					drained=true
		if not drained:return

# Six meadow triangles: ground for trees, granite, shrubs and animals.
static func meadow(s:Dictionary,cell:int) -> bool:
	for i in 6:
		if kind(s,face(cell,i))!=MEADOW:return false
	return true

# Wet ground with a dry side to walk on: beside swamp or water, and nothing
# but meadow otherwise. Paddies lie here (research.gd). With more than two
# triangles of water they would float.
static func wet(s:Dictionary,cell:int) -> bool:
	var dry:=0
	var sea:=0
	for i in 6:
		match kind(s,face(cell,i)):
			MEADOW:dry+=1
			WATER:sea+=1
			SWAMP:pass
			_:return false
	return dry>0 and dry<6 and sea<3

# Meadow down to the waterline, but nothing else beside it.
static func green(s:Dictionary,cell:int) -> bool:
	for i in 6:
		if kind(s,face(cell,i)) not in [MEADOW,WATER]:return false
	return true

# Trees grow on meadow only (RttR mapGenerator/Resources.cpp places them on
# vital land), and so does granite lie: a mountain has ore inside, not
# boulders on top. A boulder on meadow costs the building land around it and
# yields dozens of stones, so what the mountain takes away is made up for
# only where an island would be left with less than three fifths of its
# share: at the foot of the mountain first, then elsewhere.
static func settle(s:Dictionary,land:Dictionary) -> void:
	var lost:=[]
	for cell in land:
		if land[cell] not in ["tree","rock"] or green(s,cell):continue
		if land[cell]=="rock":lost.append(cell)
		land[cell]=""
	# A group cut down to one boulder goes along.
	for cell in lost.duplicate():
		for d in G.STEPS:
			var n:int=cell+d
			if land.get(n)=="rock" and not G.STEPS.any(func(step):return land.get(n+step)=="rock"):
				land[n]=""
				lost.append(n)
	var share:=.6*G.granite(land,s.options.resources)
	var left:=mini(lost.size(),ceili(share)-land.values().count("rock"))
	for foot in [true,false]:
		if left<2:return
		var open:=[]
		for cell in land:
			if land[cell]!="" or G.distance(cell)<=5.7 or not meadow(s,cell):continue
			if not foot or G.STEPS.any(func(d):return touches(s,cell+d,MOUNTAIN)):open.append(cell)
		left=G.scatter(land,open,s.seed^0x2b91,left)

static func valid(s:Dictionary) -> bool:
	if not s.has("terrain"):return true
	if not s.terrain is PackedByteArray or s.terrain.size()!=2*G.COUNT:return false
	for cell in s.land:
		for i in 6:
			if s.terrain[face(cell,i)]>SNOW:return false
	return true
