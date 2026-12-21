extends SceneTree

const G = preload("../core/grid.gd")
const Town = preload("../core/voyage.gd")
const Plans = preload("plans.gd")

func _init() -> void:
	var town := Town.new()
	town.begin(144,"village")
	var overlay := Plans.new()
	# The forester's walk to this legal sawmill plot crosses it.
	var target := G.at(1,2)
	assert(overlay.plots(town,"saw",true).has(target))
	# A hunter or planter can start a shift while placement stays open.
	# Its protection changes without an edit to the street network.
	var hut:=town.of_kind("forester")
	var b:Dictionary=town.s.sites[hut]
	var track:Array=town.woodland_walks(hut)[target]
	for task in ["hunt","tending"]:
		b[task]={"trail":track}
		assert(town.can_build(target,"saw",true)=="Wait for the worker to return")
		assert(not overlay.plots(town,"saw",true).has(target))
		b.erase(task)
		assert(overlay.plots(town,"saw",true).has(target))
	for step in G.STEPS:
		var n: int = target+step
		if town.can_build(n,"house",false) == "":
			assert(town.build(n,"house",false) == "")
	# Roads and flags hold the other neighbours. A building beside the plot
	# leaves no room for the sawmill, and the flags around leave none for a flag.
	assert(town.can_build(target,"saw") == "Only a flag fits · Too close to a building")
	assert(town.flag_issue(target)!="")
	assert(not overlay.plots(town,"saw",true).has(target))
	assert(not overlay.plots(town,"saw",false).has(target)) # No space even for a flag.
	assert(overlay.plots(town,"light",true).is_empty())
	town.s.orders = 3
	assert(not overlay.plots(town,"light",true).is_empty())
	for scenario in ["village","shore"]:
		town.begin(144,scenario)
		for pairs in town.Book.GROUPS.values():
			for kind in pairs:
				for auto_road in [false,true]:
					var eligible := overlay.plots(town,kind,auto_road)
					for cell in town.territory:
						assert(eligible.has(cell) == (town.can_build(cell,kind,auto_road) == ""))
	overlay.free()
	print("PASS plot visibility follows road mode, terrain, openings and unlocks")
	quit()
