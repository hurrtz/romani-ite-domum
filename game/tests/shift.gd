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
