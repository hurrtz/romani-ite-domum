extends SceneTree

const Town = preload("voyage.gd")
const G = Town.G
const Atlas = Town.Landmarks

func _init() -> void:
	var checked := 0
	for world_seed in 256:
		var town := Town.new()
		town.begin(world_seed,["village","shore","race"][world_seed%3],world_seed%4)
		assert(Atlas.valid(town.s) and town.s.landmarks.size() == 6)
		if town.rival != null:
			assert(town.s.landmarks == town.rival.s.landmarks)
		var garrisons := {}
		for kind in Town.Book.GARRISONS:
			garrisons[kind]=[]
			for site in town.open_land:
				if G.distance(site) > 2 and town.can_build(site,kind,false) == "":
					garrisons[kind].append(site)
		for cell in town.s.landmarks:
			var e: Dictionary = town.s.landmarks[cell]
			assert(not town.territory.has(cell) and e.found < 0 and not town.open_land.has(cell))
			# A full garrison on a legal plot of the first claim reaches it.
			var short := Atlas.shortfall(cell,garrisons)
			assert(short <= 0.,"Island %d, landmark %d, %.2f beyond reach" % [world_seed,e.id,short])
			checked += 1
	print("PASS %d island landmarks in reach, hidden at start, mirrors match" % checked)
	quit()
