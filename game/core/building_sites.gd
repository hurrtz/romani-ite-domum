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

# A large building stands on more ground than its own plot. No second
# one fits on the eight plots around it.
static func room(s:Dictionary,cell:int) -> int:
	return Size.MEDIUM if neighbour(s,cell)==Size.LARGE else Size.LARGE

# The ground alone: slope and natural crowding.
static func survey(s:Dictionary,cell:int) -> int:
	return measure(span(s,cell),congestion(s,cell))

static func capacity(s:Dictionary,cell:int) -> int:
	return mini(survey(s,cell),room(s,cell))

static func issue(s:Dictionary,cell:int,kind:String) -> String:
	var needs:=Plan.size_of(kind)
	if needs==Size.SMALL:return ""
	var slope:=span(s,cell)
	var fits:=capacity(s,cell)
	if needs<=fits:return ""
	var why:="Tight clearance"
	if measure(slope,0)<needs:why="Steep slope"
	elif room(s,cell)<needs:why="Too close to a building"
	return "%s · %s plot, needs %s" % [why,Plan.SIZES[fits],Plan.SIZES[needs]]
