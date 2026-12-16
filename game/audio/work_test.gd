extends SceneTree

const Sound = preload("sound.gd")
const Sim = preload("../core/voyage.gd")
const Work = preload("work.gd")
const G = Sim.G

func _init() -> void:
	run.call_deferred()

func run() -> void:
	await process_frame
	await process_frame
	var sound := Sound.new()
	root.add_child(sound)
	sound.setup(true)
	var sim := Sim.new()
	sim.begin(144,"village")
	var fx := sound.work
	var lodge := sim.of_kind("lodge")
	var b: Dictionary = sim.s.sites[lodge]
	var sequence := []
	var screen := Vector2(1440,900)
	for i in 115:
		var old: float = b.progress
		sim.advance()
		var id := Work.work(sim,lodge,old)
		if id:
			sequence.append(id)
		fx.update(sim,lodge,G.pos(lodge),3.2,screen,sound,.1)
	assert(sequence.slice(0,4)==["chop","chop","chop","fall"])
	assert(sequence.has("drag") and sequence.has("planks") and sequence.count("fall")==1)
	assert(fx.players.any(func(p):return p.playing))
	assert(fx.last.has("chop") and fx.last.has("fall"))
	sound.toggle("effects")
	assert(not fx.players.any(func(p):return p.playing))
	b.paused = true
	for i in 30:
		var old: float = b.progress
		sim.advance()
		assert(Work.work(sim,lodge,old)=="")
	sound.toggle("effects")
	sim.begin(144,"village")
	for i in 85:
		sim.advance()
		fx.update(sim,-1,Vector2(1520,-900),3.2,screen,sound,.1)
	assert(fx.last.is_empty())
	for key in Work.SOUNDS:
		for cue in Work.SOUNDS[key]:
			assert(Work.CLIPS.has(cue[0]))
			assert(cue[1]>0 and cue[1]<1)
	# Every production cue must actually trigger at the right speed, including
	# very short phases as the pottery and cider press finish their batches.
	for row in preload("../tests/workshop_town.gd").GARDEN:
		var kind: String = row[2]
		assert(kind in Work.SOUNDS,kind)
		var plot := G.at(2,0)
		sim.put(plot,kind,true)
		var site: Dictionary = sim.s.sites[plot]
		var heard := []
		var span := sim.work_seconds(site)
		while site.progress<span:
			var before: float = site.progress
			site.progress+=sim.STEP*1.5
			var id := Work.work(sim,plot,before)
			if id:
				heard.append(id)
		for cue in Work.SOUNDS[kind]:
			assert(heard.has(cue[0]),kind+": "+str(heard))
	sim.begin(144,"village")
	var next := G.at(-2,2)
	assert(sim.build(next,"saw")=="")
	var played := []
	for i in 1500:
		var old: float = sim.s.sites[next].progress
		sim.advance()
		var id := Work.work(sim,next,old)
		if id:
			played.append(id)
		if played.has("planks"):
			break
	assert(played.has("rake") and played.find("rake")<played.find("hammer"))
	assert(played.has("hammer") and played.has("saw") and played.has("planks"))
	sound.shutdown()
	await create_timer(.14).timeout
	sound.queue_free()
	await process_frame
	print("PASS work sounds follow actions, stages, camera culling and immediate mute")
	quit()
