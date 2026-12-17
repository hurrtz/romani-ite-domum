extends "../tests/play_scene.gd"

const Work=preload("../audio/work.gd")
const Fleet=preload("fleet.gd")
const Activity=Fleet.Activity
const Berths=Activity.Berths
const Shift=preload("../tests/shift.gd")
const PLOT:=4+2*G.SIDE+G.HOME
const VIEWS:=[
	[.07,.23,.38,.54,.75,.93],
	[.17,.29,.45,.61,.8,.93],
	[.13,.34,.58,.68,.78,.96],
	[.08,.42,.83,1.]
]

func dock(kind:String,nation:int):
	var sim=game.Sim.new()
	sim.begin(144,"village",nation)
	if kind=="yard":
		sim.s.chapter=7
		sim.s.ribbon=true
	sim.put(PLOT,kind,true)
	sim.reindex()
	var b:Dictionary=sim.s.sites[PLOT]
	b.stock=sim.needs(b).duplicate()
	Shift.staff(sim,PLOT)
	var pier:Dictionary=Berths.survey(sim.s).docks[PLOT]
	game.replace_game(sim,pier.berth+Vector2(0,-53 if kind=="yard" else -42),3.2)
	game.set_speed(0)
	game.hidden_ui=true
	return sim

func look(sim,key:String,again:bool) -> void:
	await frame(key)
	if again:
		await restore_shot(key,key+"-resume")
		game.replace_game(sim,game.center,game.magnification)
		game.set_speed(0)
		game.hidden_ui=true

func shipyard(nation:int) -> void:
	var sim=dock("yard",nation)
	var s:Dictionary=sim.s
	var lane:PackedVector2Array=Activity.harbour(sim)[PLOT]
	var b:Dictionary=s.sites[PLOT]
	assert(Activity.skylark(sim,PLOT,s.tick*sim.STEP,lane).is_empty())
	var frames:={}
	for stage in 4:
		if stage<3:
			b.stock=sim.needs(b).duplicate()
		var total:=roundi((sim.work_seconds(b) if stage<3 else Activity.UNFURL)/sim.STEP)
		var heard:=[]
		var prev:=0.
		var sample:=0
		for i in total:
			var elapsed:float=s.tick*sim.STEP
			if stage<3 and i==total/3:
				b.paused=true
				sim.work(PLOT)
				var pose:=Activity.skylark(sim,PLOT,elapsed+sim.STEP*.95,lane)
				assert(is_equal_approx(pose[7],prev))
				b.paused=false
			for j in 3:
				var phase:=(i+(j+1)/3.)/total
				var vessel:=Activity.skylark(sim,PLOT,elapsed+sim.STEP*(j+1)/3.,lane)
				if vessel.is_empty():
					assert(stage==0 and i==0)
					continue
				assert(vessel[3]==stage)
				var progress:float=vessel[7]
				# Before the first tick of work on a new order the crew waits.
				if i>0 or stage==3:
					assert(is_equal_approx(progress,phase) and progress>prev,str([phase,progress,prev]))
				prev=progress
				var id:=Fleet.assembling(vessel)
				if id>=0:frames[id]=true
			s.tick+=1
			var old:float=b.progress
			sim.work(PLOT)
			var cue:=Work.work(sim,PLOT,old)
			if cue:
				assert(Work.CLIPS.has(cue))
				var source:=Work.source_point(sim,PLOT,cue)
				assert(source.distance_to(lane[0])<64.)
				heard.append(cue)
			if sample<VIEWS[stage].size() and float(i+1)/total>=VIEWS[stage][sample]:
				await look(sim,"%d-%d-%d"%[nation,stage,sample],sample==2)
				sample+=1
		assert(sample==VIEWS[stage].size())
		match stage:
			0:
				assert(heard.count("hammer")>=20 and heard.count("saw")>=12,str(heard))
				assert(heard.count("winch")==6 and heard.count("planks")==6)
			1:
				assert(heard.count("strain")>=2 and heard.count("cloth")>=2)
				assert(heard.count("planks")==2 and heard.count("winch")==4)
			2:assert(heard==["winch","flag","winch","flag"])
			3:assert(heard.is_empty())
		if stage<3:assert(b.stage==stage+1 and b.progress==0.)
	for i in 144:assert(frames.has(i),str(i))
	assert(s.launch_tick==s.tick-roundi(Activity.UNFURL/sim.STEP))
	assert(Activity.skylark(sim,PLOT,s.tick*sim.STEP+22.,lane).is_empty())

func run() -> void:
	start()
	for nation in 4:
		await shipyard(nation)
	print("PASS each rib, strake, mast and sail through 144 shipbuilding poses on four shores with exact resumes")
	await finish()
