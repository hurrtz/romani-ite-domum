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
		var plots := []
		for site in town.open_land:
			if G.distance(site) > 2 and town.can_build(site,"picket",false) == "":
				plots.append(site)
		for cell in town.s.landmarks:
			var e: Dictionary = town.s.landmarks[cell]
			assert(not town.territory.has(cell) and e.found < 0 and not town.open_land.has(cell))
			var best := INF
			for p in plots:
				best = minf(best,G.distance(cell,p))
			# Measured from a legal military plot of the first claim: the
			# nearest tier lies within a picket's reach, farther ones within
			# a post's or a fort's once the claim has grown.
			var limit := 7.6
			if e.id == 0 or e.defence == 3:
				limit = 5.2
			elif e.id == 1 or e.defence == 8:
				limit = 6.4
			assert(best <= limit,"Island %d, landmark %d, requires %.2f of %.2f" % [world_seed,e.id,best,limit])
			checked += 1
	print("PASS %d island landmarks in reach, hidden at start, mirrors match" % checked)
	quit()
