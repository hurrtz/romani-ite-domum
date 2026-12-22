extends RefCounted

# For ordinary playthroughs, advance the entire island until the event
# being checked. Return false on timeout so the caller can name the site.
static func until(town, condition: Callable, limit:=2400) -> bool:
	for i in limit:
		if condition.call(): return true
		town.advance()
	return condition.call()

# Stage a single workstation for a close-up or a clock test. Leave stock
# and production fixed. Use actual people, assignments, roads and tools
# from this island and walk the crew all the way from their homes.
static func staff(town, cell: int) -> void:
	var b: Dictionary=town.s.sites[cell]
	assert(town.connected(cell))
	for i in 900:
		if town.Assignments.ready(b): return
		if i%5==0:
			town.Assignments.offer(town,town.Hiring.new(town.s),cell,b)
		step(town)
	assert(false,"Unable to staff %s at %s, %s"%[b.kind,town.G.offset(cell),town.Assignments.status(b)])

static func step(town) -> void:
	town.s.tick+=1
	town.Residents.advance(town)

# A geologist is a real order: he walks to the flag (the Hall's when none
# is given), places his signs around it and comes back. Mines need no
# survey in Settlers II; this exercises the walk and the signs.
static func survey(town,flag:=-1,isolate:=false) -> void:
	if flag<0:flag=town.front(town.G.HOME)
	var why:String=town.Patrol.order(town,flag,"survey",flag)
	assert(not why,why)
	if isolate:
		for i in 6000:
			if not town.s.has("patrols"):break
			step(town)
			town.Patrol.advance(town)
	else:
		assert(until(town,func():return not town.s.get("patrols",{}).has(flag),6000))

# A road point where a player could plant the flag for an isolated plot,
# or -1. Like town.branch_point, but only on points that take a flag under
# the Settlers II spacing rule (one free point between flags).
static func branch(town, cell: int) -> int:
	var goals:={}
	var empty:Dictionary=town.Entrances.ground(town)
	for r in town.s.roads:
		empty.erase(r)
		if town.linked.has(r) and not town.sections.flags.has(r) and town.flag_issue(r)=="":
			goals[r]=true
	if goals.is_empty():return -1
	var result:Array=town.G.path(cell,-1,empty,goals,false,{},null,town.s,town.G.STEPS)
	if result.is_empty() or town.Roadworks.crosses(town.closing,result): return -1
	return result.back()

# Give a plot its connection the way a player would: nothing if the
# automatic spur already reaches a flag, otherwise a flag on a nearby road.
static func reach(town, cell: int) -> bool:
	if town.spur(cell):return true
	var flag:=branch(town,cell)
	if flag<0:return false
	assert(town.add_flag(flag)=="")
	return not town.spur(cell).is_empty()

# A flag four or more steps from the Hall's, beside a mountain point with
# ore, joined to the Hall by road; -1 when none fits.
static func ridge(town) -> int:
	var G=town.G
	var start:int=town.front(G.HOME)
	for cell in town.veins:
		if not town.Geology.ore(town.s,cell) or not town.territory.has(cell):continue
		for d in G.FAN:
			var n:int=cell+d
			if town.veins.has(n) or town.flag_issue(n)!="" or G.hops(n,start)<4:continue
			if town.pave(start,n)=="":return n
	return -1

# A mountain point for the mine with its ore within reach, nearest to the
# target, or -1. Any mine stands on any mountain point (Settlers II).
static func seam(town, kind: String, target:=-1) -> int:
	var home:int=town.G.HOME if target<0 else target
	var seams:Array=town.veins.keys().filter(func(c):return town.Geology.left(town.s,c,kind)>0 and town.territory.has(c) and not town.border.has(c))
	seams.sort_custom(func(a,b):return [town.G.hops(a,home),a]<[town.G.hops(b,home),b])
	for cell in seams:
		if town.can_build(cell,kind)=="":return cell
	return -1

# Place a funded production building at a legal flag, with the requested
# door position. Skip construction only, leaving the shifts and roads live.
static func fit(town, kind:String, side:int, weapon:="sword") -> int:
	for plot in town.G.near(town.G.HOME,7.5):
		if kind in town.Geology.MINES:
			# Mountain points take only mines; pick one with the ore in reach.
			if not town.veins.has(plot) or not town.Geology.left(town.s,plot,kind):continue
		if town.can_build(plot,kind,true,side):continue
		# Settlers II: a sand pit, salt pans, apiary or gold wash stands
		# anywhere but works only beside coast, trees or granite.
		if town.Book.SHORE_WORK.has(kind) and not town.Fishery.shore(town.s,plot,town.Book.SHORE_WORK[kind]-1):continue
		if town.Book.NEAR_WORK.has(kind) and not town.near_ground(plot,town.Book.NEAR_WORK[kind]):continue
		assert(town.build(plot,kind,true,side)=="")
		var site:Dictionary=town.s.sites[plot]
		site.ready=true
		if kind=="barracks":assert(town.train_as(plot,weapon)=="")
		site.stock=town.needs(site).duplicate()
		town.reindex()
		staff(town,plot)
		return plot
	assert(false,kind+" plot missing")
	return -1
