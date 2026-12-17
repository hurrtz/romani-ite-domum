extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G

func _init() -> void:
	var total:=0
	var rng:=RandomNumberGenerator.new()
	rng.seed=121719
	for region in G.Shores.NAMES.size():
		for trial in 36:
			var town:=Sim.new()
			var options:=G.Options.STANDARD.duplicate()
			G.Options.choose_coast(options,region)
			options["size"]=trial%3
			options.resources=int(trial/3.0)%3
			var number:=rng.randi_range(0,999999)
			town.begin(number,"village",trial%4,options)
			var opening:=town.s.duplicate(true)
			for cell in opening.landmarks:
				var idea:=Sim.Landmarks.suggest(town,cell)
				assert(idea and not idea.placed,str([number,options,cell]))
				var verdict:=town.build(idea.cell,idea.kind)
				assert(verdict=="" and town.connected(idea.cell),str([number,options,cell,idea,verdict]))
				var reach:=Sim.Garrison.radius(idea.kind,idea.staff)
				assert(G.offset(cell).distance_to(G.offset(idea.cell))<=reach)
				total+=1
				town.restore(opening.duplicate(true))
	assert(total==1080)
	print("PASS %d council suggestions with buildable, connected posts and enough reach across all five landscapes"%total)
	quit()
