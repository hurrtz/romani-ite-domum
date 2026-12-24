extends RefCounted

const G=preload("grid.gd")
const Relief=preload("relief.gd")
const Plan=preload("blueprints.gd")
const Ground=preload("terrain.gd")
const Size=Plan.Size

# Settlers II rules for a building point (RttR BQCalculator). One of its
# height steps is 5 pixels on rows 28 pixels apart; ours are 27.7 apart.
const ALTITUDE:=5

# Reserve the three points behind the building relative to the flag.
# A fourth shoulder protects the Hall stair and other special sites.
static func wings(cell:int,size:int,face:int,hall:=false) -> Array:
	if size<Size.LARGE:return []
	var front:=G.FAN.find(face)
	var parts:=[]
	for i in [2,3,4]:parts.append(cell+G.FAN[(front+i)%6])
	if hall or size==Size.SPECIAL:
		parts.append(cell+G.FAN[posmod(front+(1 if absi(face)==G.SIDE else -1),6)])
	return parts

static func footprints(s:Dictionary) -> Dictionary:
	var claimed:={}
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		for n in wings(cell,Plan.size_of(b.kind),b.facing,b.kind=="hall"):
			# A road, door or building in an older district stays usable.
			if not s.roads.has(n) and not s.sites.has(n):claimed[n]=cell
	return claimed

static func fits(town,cell:int,size:int,face:int) -> bool:
	for n in wings(cell,size,face):
		if not town.open_land.has(n) or town.s.roads.has(n) or town.entrances.has(n):return false
	return true

enum Terrain { PLAIN, MIXED, MINE, WATER }

# The six triangles around a point. A water triangle leaves a flag on the
# shore, as in Settlers II, but no building.
static func wet_faces(s:Dictionary,cell:int) -> int:
	if not s.land.has(cell):return 6
	if s.has("terrain"):
		var count:=0
		for i in 6:
			if s.terrain[Ground.face(cell,i)]==Ground.WATER:count+=1
		return count
	if not G.coast(s.land,cell):return 0
	return 6-G.land_faces(G.offset(cell),s.seed,G.Options.chart(s),G.Shores.profile(s.seed,s.options))

static func dry(s:Dictionary,cell:int) -> bool:
	return s.land.has(cell) and wet_faces(s,cell)==0

# A coastal workshop stands on dry ground beside a shore point, whose
# water triangles take its jetty or slip.
static func seaside(s:Dictionary,cell:int) -> bool:
	if not dry(s,cell):return false
	for d in G.FAN:
		if wet_faces(s,cell+d)>0:return true
	return false

# What the six triangles allow (RttR BQCalculator.h:31-77): all meadow takes
# a building, all mountain a mine, anything walkable a flag.
static func terrain(s:Dictionary,_veins:Dictionary,cell:int) -> int:
	match Ground.quality(s,cell):
		Ground.Point.BUILD:return Terrain.PLAIN
		Ground.Point.MINE:return Terrain.MINE
		Ground.Point.FLAG:return Terrain.MIXED
	return Terrain.WATER

# A flag, a road or a walker: no danger beside it, one walkable triangle.
static func flag_ground(s:Dictionary,cell:int) -> bool:
	return Ground.passable(s,cell)

# A flag never has a neighbouring flag, even where the road bends.
static func spacing(s:Dictionary,cell:int) -> bool:
	if s.markers.has(cell):return true
	for d in G.STEPS:
		if s.markers.has(cell+d):return false
	return true

# The flag point of a building may be at most one height step above it,
# that of a mine three (BQCalculator.h:88-91,120-125).
static func approach(s:Dictionary,cell:int,gate:int) -> bool:
	return s.rise[gate]<=s.rise[cell]+(3 if Ground.mountain(s,cell) else 1)*ALTITUDE

# The houses of a village take as much room as a building.
const VILLAGE:=3
static func village(s:Dictionary,cell:int) -> bool:
	return s.has("landmarks") and s.landmarks.get(cell,{}).get("id",0)>=VILLAGE

# Ground and neighbours, before ownership and the trade's own needs.
# A mine keeps the neighbour rules but no altitude reductions
# (BQCalculator.h:84-125) and is a small building.
static func surroundings(s:Dictionary,cell:int,mine:=false) -> int:
	var h:int=s.rise[cell]
	var limit:=Size.SMALL if mine else Size.SPECIAL
	var door:=false
	for d in G.FAN:
		var n:int=cell+d
		var land=s.land.get(n)
		if land==null:continue
		# Granite, grain fields and fire leave room for flags only
		# (BQCalculator.h FlagsAround). Buildings never touch.
		if land=="rock" or land=="field" or s.get("burns",{}).has(n) or s.sites.has(n) or village(s,n):return Size.NONE
		if land=="tree":limit=mini(limit,Size.SMALL)
		# The gate's own point is two steps away, like that of a building.
		# A house beside a cairn leaves it in view.
		if land in ["gate","cairn"]:limit=mini(limit,Size.MEDIUM)
		if not mine and absi(s.rise[n]-h)>3*ALTITUDE:return Size.NONE
		if approach(s,cell,n) and flag_ground(s,n) and spacing(s,n) and land=="" and not G.occupied(s,n) and (not s.roads.has(n) or s.markers.has(n)):
			door=true
	if not door:return Size.NONE
	if mine:return limit
	for d in G.RING:
		var n:int=cell+d
		if s.sites.has(n):limit=mini(limit,Size.MEDIUM)
		if s.land.has(n) and absi(s.rise[n]-h)>2*ALTITUDE:limit=mini(limit,Size.SMALL)
	return limit

static func capacity(s:Dictionary,cell:int) -> int:
	match Ground.quality(s,cell):
		Ground.Point.BUILD:return surroundings(s,cell)
		Ground.Point.MINE:return surroundings(s,cell,true)
	return Size.NONE

# Use the same restrictions in the explicit plot card and on placement.
# A flag can still serve the quarry while the neighbouring seam is active.
static func restriction(s:Dictionary,cell:int) -> String:
	var mine:=Ground.mountain(s,cell)
	if not mine:
		var ground:=Ground.reason(s,cell)
		if ground:return ground
	for d in G.FAN:
		if s.sites.has(cell+d):return "Too close to a building"
		if village(s,cell+d):return "Too close to a village"
		if s.land.get(cell+d)=="rock":return "Adjacent granite needs room for quarrying"
		if s.land.get(cell+d)=="field":return "A grain field grows beside it"
		if s.get("burns",{}).has(cell+d):return "Wait for the adjacent fire to clear"
		if not mine and s.land.has(cell+d) and absi(s.rise[cell+d]-s.rise[cell])>3*ALTITUDE:return "The hillside is too steep"
	return "No clear approach to an entrance"

static func issue(s:Dictionary,cell:int,kind:String) -> String:
	var needs:=Plan.size_of(kind)
	var fits:=capacity(s,cell)
	if fits==Size.NONE:return "Only a flag fits. "+restriction(s,cell)
	if needs<=fits:return ""
	var why:="Needs open ground"
	for d in G.FAN:
		if s.land.get(cell+d)=="tree":why="Trees nearby"
	for d in G.RING:
		if s.sites.has(cell+d):why="Too close to a building"
	if fits==Size.SMALL:
		for d in G.RING:
			if s.land.has(cell+d) and absi(s.rise[cell+d]-s.rise[cell])>2*ALTITUDE:why="Steep slope"
	return "%s. %s plot, needs %s" % [why,Plan.SIZES[fits],Plan.SIZES[needs]]
