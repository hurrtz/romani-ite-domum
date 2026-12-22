extends "charter.gd"

# A trading neighbour uses the same production, stocks, road and site commands.
# Decisions are separated by a work shift. Waiting for cargo costs real time.
const SHIFT := 32 * HZ

func begin(world_seed: int, culture := 0, options := Options.STANDARD, original:=false) -> void:
	start(world_seed,culture,options,original)
	s.mode = "guild"

func choose() -> String:
	if s.ribbon:
		return ""
	# The beacon ends the race. It comes before rebuilding a hut that was
	# pulled down to make room for it.
	if s.orders >= 3 and count("loom",false) and count("light",false) == 0:
		return "light"
	if count("lodge",false)==0:
		return "lodge"
	if count("quarry",false)==0:
		return "quarry"
	if count("forester",false) == 0:
		return "forester"
	if count("saw",false) < 1:
		return "saw"
	if count("farm",false)==0:
		return "farm"
	if count("mill",false) < 1:
		return "mill"
	if count("oven",false) < 1:
		return "oven"
	if count("pier",false)==0:
		return "pier"
	if count("wharf",false) < 1:
		return "wharf"
	if count("fold",false) < 1:
		return "fold"
	# The loom needs a medium plot. The well fits anywhere, so it comes
	# after the loom and never takes the last one on a small island.
	if count("loom",false) < 1:
		return "loom"
	# The charter's third milestone draws water.
	if count("well",false) < 1:
		return "well"
	return ""

# Keep a shared quay flag between two coastal workshops. A settlement
# needs both the trading quay and a beacon, even on a narrow inlet.
func quay() -> Array:
	if count("wharf",false):
		var flag:=front(of_kind("wharf"))
		for d in G.STEPS:
			var n:int=flag+d
			if Lots.seaside(s,n) and capacity(n)>=Blueprint.Size.MEDIUM and can_build(n,"well",true,-d)=="":
				return [flag,n]
		return []
	var best:=[]
	for flag in open_land:
		if not G.coast(s.land,flag) or Streets.flag_issue(self,flag):continue
		var docks:=[]
		for d in G.STEPS:
			var n:int=flag+d
			if can_build(n,"wharf",true,-d)=="":docks.append(n)
		if docks.size()>=2 and docks.size()+1>best.size():best=[flag]+docks
	return best

# Workshops that work the shore: the quay stands on it, the fisher,
# shipyard, sand pit and salt pans need a coast within reach.
static func shore_kind(kind:String) -> bool:
	return kind in Book.COASTAL or kind=="pier" or Book.SHORE_WORK.has(kind)

# Any hut may stand anywhere its size fits (Settlers II); the planner
# still picks a plot where the worker finds something to do.
func has_work(cell:int,kind:String) -> bool:
	match kind:
		"lodge","quarry":return not Trails.paths(s,cell,kind).is_empty()
		"pier":return Fishery.any(s,cell)
		"farm":return not Fields.choose(self,cell).is_empty()
	if Book.SHORE_WORK.has(kind):return Fishery.shore(s,cell,Book.SHORE_WORK[kind]-1)
	if Book.NEAR_WORK.has(kind):return near_ground(cell,Book.NEAR_WORK[kind])
	return true

func location(kind: String) -> int:
	var focus := G.HOME
	if kind in ["saw","forester"]:
		focus = of_kind("lodge")
	elif kind == "mill":
		focus = of_kind("farm")
	elif kind == "oven":
		focus = of_kind("mill")
	elif kind == "loom":
		focus = of_kind("fold")
	var port:=quay()
	var best := INF
	var choice := -1
	for cell in open_land:
		if can_build(cell,kind,false) != "" or not has_work(cell,kind):
			continue
		var coast:=not shore_kind(kind) and Lots.seaside(s,cell)
		var dock:bool=port and cell in port.slice(1) and kind in ["wharf","light"]
		var road := Entrances.plan(self,cell,true,port[0]-cell if dock else Entrances.AUTO,kind)
		if road.is_empty():
			continue
		var crosses_cove := false
		for n in road:
			if n != cell and not s.roads.has(n) and G.coast(s.land,n):
				crosses_cove = true
		var score := 3.2 * road.size() + G.distance(cell,focus)
		score += G.distance(cell) * 0.3 + fmod(G.seed_key(cell)*0.577 + s.seed*0.018, 1.0)*0.9
		if dock:
			score-=100.
			if road.slice(2).any(func(n):return n in port):score+=90.
		elif port:
			if road.any(func(n):return n in port):score+=100.
			if not s.markers.has(port[0]) and road[1]-port[0] in G.STEPS:score+=60.
		if coast:score+=35.
		if crosses_cove:score+=25.
		if Blueprint.size_of(kind)==Blueprint.Size.SMALL and capacity(cell)>Blueprint.Size.SMALL:score+=9.
		if score < best:
			best = score
			choice = cell
	return choice

# When a cove lies beyond the middle of an unbroken road, use the
# normal flag order to open that side of the street.
func junction(kind: String) -> int:
	for cell in open_land:
		if not shore_kind(kind) and Lots.seaside(s,cell): continue
		if can_build(cell,kind,false)!="": continue
		var flag:=branch_point(cell)
		if flag>=0: return flag
	return -1

func advance() -> void:
	super.advance()
	if s.tick % SHIFT != 0:
		return
	# Nothing in the plan uses water: the well only serves the milestone
	# and would otherwise fill the roads with buckets.
	var well:=of_kind("well")
	if well>=0 and s.chapter>2:s.sites[well].paused=true
	var kind := choose()
	if kind.is_empty():
		return
	# Establish access to the inlet before placing the first workshop.
	# There are only six exits and the first hut can seal off the cove.
	if kind in ["lodge","pier"]:
		var port:=quay()
		if port and not s.markers.has(port[0]):
			var approach:=Entrances.ground(self)
			for dock in port:approach.erase(dock)
			var lane:=G.path(port[0],-1,approach,s.markers,false,{},null,s)
			lane.reverse()
			if lane:lay_road(lane)
	var plot := location(kind)
	if plot<0:
		var flag:=junction(kind)
		if flag>=0 and add_flag(flag)=="":
			plot=location(kind)
	if plot >= 0:
		var port:=quay()
		var dock:bool=port and plot in port.slice(1) and kind in ["wharf","light"]
		build(plot,kind,true,port[0]-plot if dock else Entrances.AUTO)
	elif count("post",false)+count("picket",false) < 9 and expand(kind):
		pass
	elif kind=="light":
		make_room(kind)

# Under Settlers II rules a cramped claim has no room for workshops.
# Push the border out where it gains the most open land, or the most
# shore for a coastal workshop: a post where a plot allows, else
# a picket, on a short road.
func expand(wanted:String) -> bool:
	var coastal := shore_kind(wanted)
	var best := INF
	var choice := -1
	var kind := ""
	for cell in open_land:
		for option in ["post","picket"]:
			if can_build(cell,option,false) != "":continue
			var road := Entrances.plan(self,cell,true,Entrances.AUTO,option)
			if road.is_empty():break
			var gain := 0
			for n in G.within(cell,Book.GARRISONS[option].reach):
				if territory.has(n) or not s.land.has(n) or s.land[n]!="":continue
				if not coastal:
					gain += 1
				elif Lots.seaside(s,n) and Lots.capacity(s,n)>=Blueprint.Size.MEDIUM and Lots.terrain(s,veins,n)==Lots.Terrain.PLAIN:
					gain += 4
			var score := 1.5*road.size()-gain
			if score < best:
				best = score
				choice = cell
				kind = option
			break
	return choice >= 0 and build(choice,kind)==""

# A small island can fill up to its shores. Like a player, pull down one
# hut when that frees a plot and everything the new building needs is in
# store. The huts whose goods matter least by then come first.
func make_room(wanted:String) -> void:
	for good in Book.COST[wanted]:
		if available(G.HOME,good)<Book.COST[wanted][good]:return
	for b in s.sites.values():
		if b.closing:return
	for spare in ["well","forester","quarry","lodge","pier","fold","farm","mill","oven","saw"]:
		var cell:=of_kind(spare)
		if cell<0 or retirement_problem(cell):continue
		var trial=get_script().new()
		trial.s=s.duplicate(true)
		trial.reindex()
		if trial.retire(cell):continue
		trial.s.sites.erase(cell)
		trial.s.erase("burns")
		trial.reindex()
		if trial.location(wanted)>=0:
			retire(cell)
			return
