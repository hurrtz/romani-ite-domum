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

static func capacity(s:Dictionary,cell:int) -> int:
	return measure(span(s,cell),congestion(s,cell))

static func issue(s:Dictionary,cell:int,kind:String) -> String:
	var needs:=Plan.size_of(kind)
	if needs==Size.SMALL:return ""
	var slope:=span(s,cell)
	var fits:=measure(slope,congestion(s,cell))
	if needs<=fits:return ""
	var why:="Steep slope" if measure(slope,0)<needs else "Tight clearance"
	return "%s · %s plot, needs %s" % [why,Plan.SIZES[fits],Plan.SIZES[needs]]
