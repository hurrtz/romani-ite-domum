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
				assert(G.hops(cell,idea.cell)<=reach)
				total+=1
				town.restore(opening.duplicate(true))
	assert(total==1080)
	trap()
	print("PASS %d council suggestions with buildable, connected posts and enough reach across all five landscapes"%total)
	quit()

# In the third chapter only two plots reach Skeld, and both stand within
# five steps of the picket once suggested for the reed chest. Whichever
# suggestion a player follows first, every other place keeps a plot.
func trap() -> void:
	for port in Sim.Lanterns.PORTS.size():
		var town:=Sim.new()
		Sim.Lanterns.start(town,port,0)
		var opening:=town.s.duplicate(true)
		for first in opening.landmarks:
			var idea:=Sim.Landmarks.suggest(town,first)
			assert(idea and town.build(idea.cell,idea.kind)=="")
			for other in opening.landmarks:
				assert(Sim.Landmarks.suggest(town,other),"Port %d: %s takes the last plot for %s"%[port,
					Sim.Landmarks.NAMES[opening.landmarks[first].id],Sim.Landmarks.NAMES[opening.landmarks[other].id]])
			town.restore(opening.duplicate(true))
