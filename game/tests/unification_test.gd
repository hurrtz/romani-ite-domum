extends SceneTree

const Town = preload("../core/voyage.gd")
const Plan = preload("unification.gd")
const Disk = preload("../storage/saves.gd")

func _init() -> void:
	for origin in 4:
		play(origin)
	print("PASS charter and unification for all four communities")
	quit()

func play(origin: int) -> void:
	var sim := Town.new()
	sim.begin(144,"village",origin)
	Plan.start(sim)
	var stage := 0
	var last := -1
	var disk := Disk.new()
	for i in 38000:
		sim.advance()
		if i%10 != 0:
			continue
		Plan.expand(sim)
		if sim.s.mission.is_empty() and stage < Plan.JOURNEYS.size() and Plan.order(sim,stage):
			stage += 1
			print("Journey %d begins after %.1f s with %d guards" % [stage,sim.s.tick*sim.STEP,sim.s.guards.size()])
		if sim.s.has("report") and sim.s.report.tick != last:
			last = sim.s.report.tick
			print(sim.s.report.label)
			assert(sim.s.report.result != "defeat")
			assert(disk.valid({"version":disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
		if sim.s.has("united_tick") and sim.s.ribbon:
			break
	if not sim.s.has("united_tick") or not sim.s.ribbon:
		print(sim.s.mission," guard count ",sim.s.guards.size()," stage ",stage)
		for cell in sim.s.sites:
			print(sim.s.sites[cell].kind,"  ",sim.status(cell),"  ",sim.s.sites[cell].stock)
		print(sim.total_stock())
	assert(sim.s.has("united_tick") and sim.s.ribbon)
	assert(sim.relics.size()==6 and stage==6)
	assert(sim.s.guards.filter(func(g): return g.wins > 0).size()==7)
	assert(sim.s.sites[Plan.CAMP].output >= 11)
	assert(sim.manifest_limit() == 7+3*6+2)
	for culture in 4:
		for kind in sim.Communities.SPECIALTIES[culture]:
			assert(sim.rate(kind) >= 1.25)
	print("%s united in %.1f min with %d guards and %d deliveries" % [sim.Communities.NAMES[origin],sim.s.tick/600.0,sim.s.guards.size(),sim.s.deliveries])
