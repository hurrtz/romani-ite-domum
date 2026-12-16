extends RefCounted

const G = preload("../core/grid.gd")
const BUILD_ORDER := ["lodge","saw","quarry","mill","house","farm","oven","house","fold","loom","house","pier","house"]

# Expand a finished racing village through ordinary site and road commands.
static func expand(race) -> void:
	var town = race.rival
	var rng := RandomNumberGenerator.new()
	rng.seed = 466
	for i in 60:
		var kind: String = "post" if i%10 == 0 else BUILD_ORDER[i%BUILD_ORDER.size()]
		var cells: Array = town.open_land.keys()
		var start := rng.randi_range(0,cells.size()-1)
		for j in cells.size():
			var cell: int = cells[(j+start)%cells.size()]
			if kind == "post" and G.offset(cell).length() < 5:
				continue
			if town.build(cell,kind) == "":
				break
		if i % 2 == 0:
			for cell in town.s.roads:
				if town.upgrade_road(cell) == "":
					break
		for j in 145:
			race.advance()
