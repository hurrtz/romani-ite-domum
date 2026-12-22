extends RefCounted

const G = preload("../core/grid.gd")
const Shift = preload("shift.gd")
# Settlers II has no homes: everybody lives in the Hall.
const BUILD_ORDER := ["lodge","saw","quarry","mill","farm","oven","fold","loom","pier"]

# Begin the stress run at the same milestone even if labour times change.
static func reach_light(race) -> void:
	for i in race.HZ*1300:
		race.advance()
		if race.rival.s.ribbon:
			return
	assert(false,"Gullhaven did not complete the charter")

# Give the four existing sentries two posts with room for new streets.
# Pick the edge with the most open land beyond it before filling the centre.
static func frontier(town) -> int:
	var best := -1
	var land := 0
	for cell in town.open_land:
		if G.offset(cell).length()<5 or town.can_build(cell,"post",false)!="":
			continue
		if not town.spur(cell) and Shift.branch(town,cell)<0:
			continue
		var score := 0
		for near in G.near(cell,5.7):
			if not town.territory.has(near) and town.s.land.get(near)=="":
				score += 1
		if score>land:
			best = cell
			land = score
	return best

# Open a road into new territory before dense housing blocks the exit.
static func avenue(town) -> void:
	# Plant a junction before opening another street from a closed block.
	var most:=0.0
	var chosen:=-1
	for cell in town.open_land:
		if town.s.roads.has(cell) or town.spur(cell): continue
		var point: int=Shift.branch(town,cell)
		if point<0: continue
		var span:=G.offset(cell).distance_squared_to(G.offset(point))
		if span>most:
			chosen=point
			most=span
	if chosen>=0: assert(town.add_flag(chosen)=="")
	# Roads start at a flag, so lay the longest spur outward from the
	# street. Skip a spur whose far end cannot take a flag.
	var spurs := []
	for cell in town.open_land:
		var spur: Array = town.spur(cell)
		if spur.size()>3:spurs.append(spur)
	spurs.sort_custom(func(a,b):return a.size()>b.size() or (a.size()==b.size() and a.front()<b.front()))
	for spur in spurs:
		if town.pave(spur.back(),spur.front())=="":break

# Expand a finished racing village through ordinary site and road commands.
static func expand(race) -> void:
	var town = race.rival
	var rng := RandomNumberGenerator.new()
	rng.seed = 466
	var edge := 0
	for i in 60:
		if town.territory.size()>edge:
			edge = town.territory.size()
			avenue(town)
			avenue(town)
		var kind: String = "post" if i%10 == 0 else BUILD_ORDER[i%BUILD_ORDER.size()]
		var cells: Array = town.open_land.keys()
		var start := rng.randi_range(0,cells.size()-1)
		if kind=="post" and i<20:
			var plot := frontier(town)
			if plot>=0:
				start = cells.find(plot)
		# Use open frontage before cutting another road through the village.
		for j in cells.size()*2:
			var cell: int = cells[(j+start)%cells.size()]
			if j<cells.size() and kind!="post" and not town.connected(cell):
				continue
			if kind == "post" and G.offset(cell).length() < 5:
				continue
			if town.can_build(cell,kind,false)!="":continue
			if not town.spur(cell):
				var point: int=Shift.branch(town,cell)
				if point<0:continue
				assert(town.add_flag(point)=="")
			if town.build(cell,kind) == "":
				break
		for j in 340:
			race.advance()
		# One sentry holds a post's border; the others go to the next post
		# once everybody called here has arrived.
		for cell in town.s.sites:
			var post:Dictionary=town.s.sites[cell]
			if post.kind=="post" and post.ready and not town.Garrison.marching(town.s,cell) and town.Garrison.roster(town.s,cell).size()>1:
				assert(town.Garrison.set_staff(town,cell,1)=="")
