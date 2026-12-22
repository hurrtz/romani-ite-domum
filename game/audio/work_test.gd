extends SceneTree

const Shift=preload("../tests/shift.gd")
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
	# Let incidental speech through after the initial six quiet seconds.
	sound.narrator.update(6.1)
	assert(Shift.until(sim,func():return b.has("harvest"),300))
	for i in 115:
		var old: float = b.progress
		sim.advance()
		var id := Work.work(sim,lodge,old)
		if id:
			sequence.append(id)
		fx.update(sim,lodge,G.pos(lodge),3.2,screen,sound,.1)
	assert(sequence.slice(0,4)==["chop","chop","chop","fall"])
	assert(sequence.has("drag") and not sequence.has("planks") and sequence.count("fall")==1)
	assert(fx.players.any(func(p):return p.playing))
	assert(fx.last.has("chop") and fx.last.has("fall"))
	assert(sound.narrator.event=="timber")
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
	# A knife cutting apples must neither use a logging trip nor call
	# out a warning to the woodcutters. Exercise the live close-up mix.
	var bakery:=G.at(-2,2)
	sim.put(bakery,"pastryshop",true)
	sim.reindex()
	var tray:Dictionary=sim.s.sites[bakery]
	sound.narrator.clear()
	sound.narrator.update(6.1)
	var strikes:=0
	assert(not tray.has("harvest"))
	for i in 84:
		var old:float=tray.progress
		tray.progress+=sim.STEP
		sim.s.tick+=1
		fx.update(sim,bakery,G.pos(bakery),3.2,screen,sound,.1)
		if Work.work(sim,bakery,old)=="slice":strikes+=1
	assert(strikes==4 and fx.last.has("slice") and not fx.last.has("chop"))
	assert(sound.narrator.event!="timber")
	for kind in Work.Anchors.DISTRICT:
		assert(kind in Work.SOUNDS and Work.SOUNDS[kind].size()>=2,kind)
	# A skipped frame may contain the contact. Revisiting that same
	# instant or pausing the workshop must not play it twice.
	var near:=G.at(-2,2)
	sim.put(near,"papermill",true)
	sim.reindex()
	var paper: Dictionary=sim.s.sites[near]
	var contact:float=.47/Work.Batches.DONE.papermill*sim.work_seconds(paper)
	paper.progress=contact+.1
	assert(Work.work(sim,near,contact-.1)=="deckle")
	assert(Work.work(sim,near,contact+.1)=="")
	paper.paused=true
	assert(Work.work(sim,near,contact-.1)=="")
	for key in Work.SOUNDS:
		for cue in Work.SOUNDS[key]:
			assert(Work.CLIPS.has(cue[0]))
			assert(cue[1]>0 and cue[1]<1)
	# Every production cue must actually trigger at the right speed, including
	# very short phases as the pottery and cider press finish their batches.
	for kind in Work.SOUNDS:
		var plot := G.at(2,0)
		sim.put(plot,kind,true)
		if kind=="factor":
			assert(sim.commission(plot,0,false)=="")
		var site: Dictionary = sim.s.sites[plot]
		var heard := []
		var span := sim.work_seconds(site)
		while site.progress<span:
			var before: float = site.progress
			site.progress+=sim.STEP*1.5
			var id := Work.work(sim,plot,before)
			if id:
				heard.append(id)
		# Whatever a drawing shows after the last piece is done is not played.
		for cue in Work.SOUNDS[kind]:
			if cue[1]<Work.Batches.DONE.get(kind,1.):assert(heard.has(cue[0]),kind+": "+str(heard))
	sim.begin(144,"village")
	# Cues follow the trip rather than the texture or the rendered speed.
	var trips:=0
	var heard:={}
	var frame_hits:=0
	for kind in sim.Blueprint.PLANS:
		var beats:=0
		for i in sim.Blueprint.seconds(kind)*sim.HZ:
			var clip:=Work.builders(kind,i*sim.STEP,(i+1)*sim.STEP)
			if clip:heard[clip]=true
			var end:float=(i+1)*sim.STEP-sim.Blueprint.grade(kind)
			for j in Work.Assembly.sections(kind):
				var span:=Work.Assembly.framing(kind,j)
				if end<span.x or end-sim.STEP>=span.y:continue
				assert(clip not in ["hammer","mallet"])
				if clip in ["strain","sill"]:
					var f:=Work.Assembly.SWING if clip=="strain" else Work.Assembly.LOWER_SILL
					var at:=lerpf(span.x,span.y,f/float(Work.Assembly.PICKS))
					assert(at<=end+.0001 and at>=end-sim.STEP-.0001)
					frame_hits+=1
			if clip in ["hammer","mallet"]:
				var right:=clip=="mallet"
				var phase:=Work.Assembly.swing(end-.05,right)
				assert(floori(phase*8) in [4,5,6])
			if clip=="winch":
				var stage:=sim.Blueprint.built(kind,(i+1)*sim.STEP)
				var view:=Work.Assembly.place(kind,stage,sim.Book.COST[kind])
				assert(view.rig and not view.cargo.is_empty() and view.time>=Work.Assembly.RISE)
				beats+=1
		assert(beats==(Work.Assembly.batches(kind).size() if sim.Blueprint.crew(kind)>=4 else 0))
		trips+=beats
	assert(frame_hits>=150 and heard.has_all(["hammer","mallet","strain","sill","winch","rake"]))
	print("%d pulley cues and %d frame cues, both hammer strokes stop while carrying"%[trips,frame_hits])
	var next := G.at(1,2)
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
	assert(played.has("winch") and played.has("hammer") and played.has("saw") and played.has("planks"))
	var blade:=Work.source_point(sim,next,"saw")
	var boards:=Work.source_point(sim,next,"planks")
	assert(is_equal_approx(absf(boards.x-blade.x),19.*Work.Places.Way.FOLK_SIZE))
	assert(boards.y>blade.y)
	sound.shutdown()
	await sound.drain()
	sound.queue_free()
	await process_frame
	print("PASS work sounds follow actions, stages, camera culling and immediate mute")
	quit()
