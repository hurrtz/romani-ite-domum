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

# A survey is a real order. Wait until the flag is free for another
# commission, including the return walk across the hills.
static func survey(town,cell:int,isolate:=false) -> void:
	if town.s.get("assays",{}).has(cell):return
	var flag:int=town.front(town.G.HOME)
	var why:String=town.Patrol.order(town,flag,"survey",cell)
	assert(not why,str([town.G.offset(cell),why]))
	if isolate:
		for i in 900:
			if not town.s.has("patrols"):break
			step(town)
			town.Patrol.advance(town)
	else:
		assert(until(town,func():return not town.s.get("patrols",{}).has(flag),4500))
	assert(town.s.assays.has(cell))

# Place a funded production building at a legal flag, with the requested
# door position. Skip construction only, leaving the shifts and roads live.
static func fit(town, kind:String, side:int, weapon:="sword") -> int:
	for plot in town.G.near(town.G.HOME,7.5):
		if kind in town.Geology.MINES:
			if town.veins.get(plot)!=kind or town.can_build(plot,"well",true,side):continue
			survey(town,plot,true)
		if town.can_build(plot,kind,true,side):continue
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
