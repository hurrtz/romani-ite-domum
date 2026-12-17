extends RefCounted

const G = preload("../core/grid.gd")
const BUILD_ORDER := ["lodge","saw","quarry","mill","house","farm","oven","house","fold","loom","house","pier","house"]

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
		if not town.spur(cell) and town.branch_point(cell)<0:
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
		var point: int=town.branch_point(cell)
		if point<0: continue
		var span:=G.offset(cell).distance_squared_to(G.offset(point))
		if span>most:
			chosen=point
			most=span
	if chosen>=0: assert(town.add_flag(chosen)=="")
	var longest := []
	for cell in town.open_land:
		var spur: Array = town.spur(cell)
		if spur.size()>longest.size():
			longest = spur
	if longest.size()>3:
		assert(town.pave(longest.front(),longest.back())=="")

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
				var point: int=town.branch_point(cell)
				if point<0:continue
				assert(town.add_flag(point)=="")
			if town.build(cell,kind) == "":
				break
		if i % 2 == 0:
			for cell in town.s.roads:
				if town.upgrade_road(cell) == "":
					break
		for j in 340:
			race.advance()
