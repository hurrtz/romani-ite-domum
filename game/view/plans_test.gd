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
	assert(overlay.plots(town).get(target,0)>=2)
	# A hunter or planter can start a shift while the plots are on show.
	# Its protection changes without an edit to the street network.
	var hut:=town.of_kind("forester")
	var b:Dictionary=town.s.sites[hut]
	var track:Array=town.woodland_walks(hut)[target]
	for task in ["hunt","tending"]:
		b[task]={"trail":track}
		assert(town.can_build(target,"saw",false)=="Wait for the worker to return")
		assert(not overlay.plots(town).has(target))
		b.erase(task)
		assert(overlay.plots(town).has(target))
	for step in G.STEPS:
		var n: int = target+step
		if town.can_build(n,"well",false) == "":
			assert(town.build(n,"well",false) == "")
	# Roads and flags hold the other neighbours. A building beside the plot
	# leaves no room for the sawmill, and the flags around leave none for a flag.
	assert(town.can_build(target,"saw",false) == "Only a flag fits. Too close to a building")
	assert(town.flag_issue(target)!="")
	assert(not overlay.plots(town).has(target) and not overlay.flag_only.has(target))
	var sizes:={1:"well",2:"saw",3:"farm"}
	var seen:={}
	for scenario in ["village","shore"]:
		town.begin(144,scenario)
		var plots:=overlay.plots(town)
		for cell in town.territory:
			if overlay.seams.has(cell):
				seen["mine"]=true
				assert(not plots.has(cell))
				continue
			# A badge promises the largest building that fits, and no more.
			for size in sizes:
				assert(town.Blueprint.size_of(sizes[size])==size)
				var fits:=town.can_build(cell,sizes[size],false)==""
				assert(fits==(plots.get(cell,0)>=size),str([cell,size,plots.get(cell,0),town.can_build(cell,sizes[size],false)]))
				if fits:seen[size]=true
			if overlay.flag_only.has(cell):
				seen["flag"]=true
				assert(town.flag_issue(cell)=="" and not plots.has(cell))
	assert(seen.has_all([1,2,3,"flag"]),str(seen.keys()))
	overlay.free()
	print("PASS the badges follow terrain, neighbours, workers on their way and the largest building that fits")
	quit()
