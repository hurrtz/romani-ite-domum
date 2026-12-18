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
		if s.sites.has(other):largest=maxi(largest,Plan.size_of(s.sites[other].kind))
	return largest

# A broad foundation needs a level centre, an unbroken strip of
# three plots for its wings and at least six clear neighbours in all.
# Only the entrance rotates. The wings can use any side of the site.
static func broad(s:Dictionary,cell:int) -> bool:
	for d in G.STEPS:
		if s.sites.has(cell+2*d):return false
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

static func capacity(s:Dictionary,cell:int) -> int:
	return mini(survey(s,cell),room(s,cell))

static func issue(s:Dictionary,cell:int,kind:String) -> String:
	var needs:=Plan.size_of(kind)
	var slope:=span(s,cell)
	var fits:=capacity(s,cell)
	if fits==Size.NONE:return "Only a flag fits this ground"
	if needs<=fits:return ""
	var why:="Tight clearance"
	if slope>8. and needs==Size.SPECIAL:why="Steep slope"
	elif needs==Size.SPECIAL and neighbour(s,cell)==Size.NONE:why="Needs open ground"
	elif needs!=Size.SPECIAL and measure(slope,0)<needs:why="Steep slope"
	elif room(s,cell)<needs:why="Too close to a building"
	return "%s · %s plot, needs %s" % [why,Plan.SIZES[fits],Plan.SIZES[needs]]
