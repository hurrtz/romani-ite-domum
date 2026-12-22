extends SceneTree

const Plan = preload("route.gd")
const Sim = Plan.Sim
const Story = Sim.Lanterns
const Disk = preload("../storage/saves.gd")

func _init() -> void:
	for index in Story.PORTS.size():
		for culture in (Sim.Communities.NAMES.size() if Story.PORTS[index].culture<0 else 1):
			run(index,culture)
	print("PASS The Lantern Route from every starting district including all peaceful final voyages")
	quit()

static func stage_open(s: Dictionary) -> bool:
	return Story.outstanding(s)>=0

func run(index: int, culture: int) -> void:
	var sim := Sim.new()
	Story.start(sim,index,culture)
	var plan := Plan.new()
	var disk := Disk.new()
	plan.plan(sim)
	var steps := {}
	for tick in 60000:
		sim.advance()
		if tick%10!=0:
			continue
		plan.command(sim)
		var stage := Story.outstanding(sim.s)
		if not steps.has(stage):
			steps[stage] = sim.s.tick
			var entry := {"version":Disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}
			assert(disk.valid(entry))
			var copy := Sim.new()
			copy.restore(bytes_to_var(var_to_bytes(sim.s)))
			# The scripted player still knows which workshops were sent to rest.
			for note in ["resting","next_round"]:copy.set_meta(note,sim.get_meta(note))
			sim=copy
		if sim.s.campaign.done>0:
			break
	var s := sim.s
	if s.campaign.done<0 or stage_open(s):
		print(Story.PORTS[index].title," stuck at ",Story.outstanding(s)," ",s.mission)
		for cell in s.sites:
			var b: Dictionary = s.sites[cell]
			print(b.kind," ",Plan.G.offset(cell)," ",sim.status(cell)," ",b.stock)
		print(s.made)
	assert(s.campaign.done>0 and s.campaign.found>=0)
	assert(s.land[s.campaign.gate]==Story.Gate.LAND and sim.territory.has(s.campaign.gate))
	var won: int = s.campaign.done
	if index==4:
		assert(s.has("launch_tick") and s.has("united_tick") and s.ribbon)
		assert(s.landmarks.values().filter(func(e):return e.choice=="offer").size()==3)
	for step in Story.PORTS[index].goals:
		assert(Story.count(s,step[0])>=step[1])
	for i in 200:
		sim.advance()
	assert(s.campaign.done==won)
	print("%s · %s · %.1f s · %d buildings · %d deliveries" % [Story.PORTS[index].title,sim.Communities.NAMES[s.culture],won*.1,s.sites.size(),s.deliveries])
