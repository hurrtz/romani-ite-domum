extends RefCounted

const G=preload("grid.gd")
const Relief=preload("relief.gd")
const Plan=preload("blueprints.gd")
const Size=Plan.Size

# Measure the real cut and fill on the nine corners of the foundation.
# Retain the benefit of any shovelling already done, even on a vacant site.
static func span(s:Dictionary,cell:int) -> float:
	var low:float=s.rise[cell]
	var high:=low
	for k in 9:
		var altitude:=Relief.vertex(s,cell,k)
		low=minf(low,altitude)
		high=maxf(high,altitude)
	return high-low

# Count neighbouring obstructions in half plots. A lane can share some
# space with a foundation. Water has no buildings or trees to work around.
static func congestion(s:Dictionary,cell:int) -> int:
	var used:=0
	for delta in G.ROADS:
		var other:int=cell+delta
		if s.sites.has(other) or s.plots.has(other) or s.land.get(other,"")!="":
			used+=2
		elif s.roads.has(other):
			used+=1
	return used

static func measure(slope:float,used:int) -> int:
	var work:=slope+.6*maxi(0,used-9)
	if used>=16 or work>16.25:return Size.NONE
	if used>=15 or work>14.:return Size.SMALL
	if used>=14 or work>10.9:return Size.MEDIUM
	return Size.LARGE

# The largest building on the eight plots around, foundations
# included. Lanes, flags and water are no neighbours. The survey above
# weighs trees, outcrops and plantings.
static func neighbour(s:Dictionary,cell:int) -> int:
	var largest:=Size.NONE
	for delta in G.ROADS:
		var other:int=cell+delta
		if s.sites.has(other):
			var kind:String=s.sites[other].kind
			var size:=Size.LARGE if kind=="hall" and not wilderness(s) else Plan.size_of(kind)
			largest=maxi(largest,size)
	return largest

# A broad foundation needs a level centre, an unbroken strip of
# three plots for its wings and at least six clear neighbours in all.
# Only the entrance rotates. The wings can use any side of the site.
static func broad(s:Dictionary,cell:int) -> bool:
	for d in G.STEPS:
		if G.occupied(s,cell+2*d):return false
	var gaps:={}
	for d in G.ROADS:
		var n:int=cell+d
		if s.land.get(n)=="" and not s.roads.has(n) and not s.plots.has(n) and not s.get("landmarks",{}).has(n):
			gaps[d]=true
	if gaps.size()<6:return false
	for i in 4:
		var d:int=G.STEPS[i]
		var side:int=G.STEPS[(i+1)%4]
		if gaps.has(d) and gaps.has(d+side) and gaps.has(d-side):return true
	return false

static func room(s:Dictionary,cell:int) -> int:
	match neighbour(s,cell):
		Size.SPECIAL:return Size.SMALL
		Size.LARGE:return Size.MEDIUM
		Size.NONE:
			if broad(s,cell):return Size.SPECIAL
	return Size.LARGE

static func survey(s:Dictionary,cell:int) -> int:
	var slope:=span(s,cell)
	var used:=congestion(s,cell)
	if slope<=8. and used<=4:return Size.SPECIAL
	return measure(slope,used)

# A Hall-only settlement is surveyed from scratch. The prepared districts
# on the authored charts keep their existing foundation allowances.
static func wilderness(s:Dictionary) -> bool:
	return s.sites.get(G.HOME,{}).get("founding",false)

# The long wall and its two returns are behind the flag. Reflect the
# plan for the other lower door, then reverse both axes for rear doors.
# A Hall also owns both shoulders next to its stair. Its flag stays clear.
static func wings(cell:int,size:int,face:int,hall:=false) -> Array:
	if size<Size.LARGE:return []
	var side:int=signi(face)*(G.SIDE if absi(face)==1 else 1)
	if hall:return [cell-face,cell-side,cell+side,cell-face-side]
	var parts:=[cell-face,cell-side,cell-face+side]
	if size==Size.SPECIAL:parts.append(cell-face-side)
	return parts

static func footprints(s:Dictionary) -> Dictionary:
	var claimed:={}
	if not wilderness(s):return claimed
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		for n in wings(cell,Plan.size_of(b.kind),b.facing,b.kind=="hall"):
			# A road, door or building in an older district stays usable.
			if not s.roads.has(n) and not s.sites.has(n):claimed[n]=cell
	return claimed

static func fits(town,cell:int,size:int,face:int) -> bool:
	if not wilderness(town.s):return true
	for n in wings(cell,size,face):
		if not town.open_land.has(n) or town.s.roads.has(n) or town.entrances.has(n) or town.crossings.has(n):return false
	return true

# Follow the shared a -> a + 1 + width diagonal of the height mesh.
# Cross one triangle edge from a centre to reach FAN, two to reach RING.
const FAN:=[1,G.SIDE+1,G.SIDE,-1,-G.SIDE-1,-G.SIDE]
const RING:=[2,G.SIDE+2,2*G.SIDE+2,2*G.SIDE+1,2*G.SIDE,G.SIDE-1,
	-2,-G.SIDE-2,-2*G.SIDE-2,-2*G.SIDE-1,-2*G.SIDE,1-G.SIDE]
const STEP:=Relief.MAX_STEP
enum Terrain { PLAIN, MIXED, MINE, WATER }

# The vertex spacing in the mesh is one third of a plot. Test the six
# adjacent triangle centres against the same sea level as the renderer.
static func dry(s:Dictionary,cell:int) -> bool:
	if not s.land.has(cell):return false
	if not G.coast(s.land,cell):return true
	var shape:=G.Shores.profile(s.seed,s.options)
	var centre:=G.offset(cell)
	for i in 6:
		var mid:Vector2=(G.offset(cell+FAN[i])+G.offset(cell+FAN[i-1])-2.*centre)/9.
		if G.elevation(centre+mid,s.seed,G.Options.chart(s),shape)<0.:return false
	return true

# An ore plot owns all six faces. On its lower margin a ridge between
# adjacent mountain vertices reaches into the intervening face.
static func terrain(s:Dictionary,veins:Dictionary,cell:int) -> int:
	if not dry(s,cell):return Terrain.WATER
	if veins.has(cell):return Terrain.MINE
	for i in 6:
		if veins.has(cell+FAN[i]) and veins.has(cell+FAN[i-1]):return Terrain.MIXED
	return Terrain.PLAIN

# A diagonal is a legal single road link too. No new flag may make
# neighbouring endpoints, even if a longer route bends between them.
static func spacing(s:Dictionary,cell:int) -> bool:
	if not wilderness(s) or s.markers.has(cell):return true
	for d in G.ROADS:
		if s.markers.has(cell+d):return false
	return true

static func approach(s:Dictionary,cell:int,gate:int) -> bool:
	# Shore buildings keep their slip at sea level, with steps up the bank.
	return s.rise[gate]<=s.rise[cell]+STEP or G.coast(s.land,cell)

static func surroundings(s:Dictionary,cell:int) -> int:
	var h:int=s.rise[cell]
	var limit:=Size.SPECIAL
	var door:=false
	for d in FAN:
		var n:int=cell+d
		var land=s.land.get(n)
		if land==null:
			limit=mini(limit,Size.MEDIUM)
			continue
		if land=="rock" or s.get("burns",{}).has(n):return Size.NONE
		if land=="tree" or s.plots.has(n):limit=Size.SMALL
		var step:int=s.rise[n]-h
		if absi(step)>3*STEP:return Size.NONE
		if d in G.STEPS and approach(s,cell,n) and spacing(s,n) and land=="" and not G.occupied(s,n) and not s.plots.has(n) and (not s.roads.has(n) or s.markers.has(n)):
			door=true
		if G.occupied(s,n):limit=mini(limit,Size.MEDIUM)
	if not door:return Size.NONE
	if limit<=Size.SMALL or G.coast(s.land,cell):return limit
	for d in RING:
		var n:int=cell+d
		if G.occupied(s,n):limit=mini(limit,Size.MEDIUM)
		if not s.land.has(n):continue
		var step:=absi(s.rise[n]-h)
		if step>2*STEP:return Size.SMALL
	if limit>=Size.LARGE and not broad(s,cell):limit=Size.MEDIUM
	if limit==Size.SPECIAL and span(s,cell)>4.:limit=Size.LARGE
	return limit

static func capacity(s:Dictionary,cell:int) -> int:
	var size:=mini(survey(s,cell),room(s,cell))
	if wilderness(s):size=mini(size,surroundings(s,cell))
	return size

# Use the same restrictions in the explicit plot card and on placement.
# A flag can still serve the quarry while the neighbouring seam is active.
static func restriction(s:Dictionary,cell:int) -> String:
	if wilderness(s):
		for d in FAN:
			if s.land.get(cell+d)=="rock":return "Adjacent granite needs room for quarrying"
			if s.get("burns",{}).has(cell+d):return "Wait for the adjacent fire to clear"
			if s.land.has(cell+d) and absi(s.rise[cell+d]-s.rise[cell])>3*STEP:return "The hillside is too steep"
		if surroundings(s,cell)==Size.NONE:return "No clear approach to an entrance"
	if measure(span(s,cell),0)==Size.NONE:return "The slope is too steep for a foundation"
	return "Too little space for a foundation"

static func issue(s:Dictionary,cell:int,kind:String) -> String:
	var needs:=Plan.size_of(kind)
	var slope:=span(s,cell)
	var fits:=capacity(s,cell)
	if fits==Size.NONE:return "Only a flag fits · "+restriction(s,cell)
	if needs<=fits:return ""
	var why:="Tight clearance"
	if slope>8. and needs==Size.SPECIAL:why="Steep slope"
	elif needs==Size.SPECIAL and neighbour(s,cell)==Size.NONE:why="Needs open ground"
	elif needs!=Size.SPECIAL and measure(slope,0)<needs:why="Steep slope"
	elif room(s,cell)<needs:why="Too close to a building"
	elif wilderness(s) and surroundings(s,cell)<needs:why="Needs open ground"
	return "%s · %s plot, needs %s" % [why,Plan.SIZES[fits],Plan.SIZES[needs]]
