extends "../tests/play_scene.gd"

const Life=preload("life.gd")
const Crews=preload("../tests/crews.gd")

# The staging of core/convoy_test.gd, on Settlers II roads: a road starts
# at a flag and flags keep a free point between them, so the lane runs
# two edges from (-4,1) to a flag at (-2,1), which leads on to the Hall.
func setup(town) -> Dictionary:
	var Trains=town.PackTrains
	var Store=town.Relay.FlagStore
	town.begin(144,"shore")
	var s:Dictionary=town.s
	var source:=G.at(-4,0)
	var first:=G.at(-4,1)
	var next:=G.at(-2,1)
	assert(town.add_flag(first)=="" and town.pave(first,next)=="" and town.pave(next,G.at(0,1))=="")
	s.land[source]=""
	town.put(source,"lodge",true)
	for b in s.sites.values():b.paused=true
	s.sites[source].stock.grain=8
	s.sites[G.HOME].stock.mule=3
	town.reindex()
	var lane:Dictionary=s.carriers[town.sections.owner[G.edge(first,first+1)]]
	assert(lane.line.front()==first and lane.line.back()==next)
	assert(Trains.capacity(s,lane)==0 and Trains.limit(town,lane.id,1)!="")
	# Settlers II: one donkey on a widened road, also once it is paved.
	for i in 4:
		for tick in town.Relay.Use.WINDOW:town.Relay.Use.sample(town,lane,true)
		assert(Trains.capacity(s,lane)==1 and Trains.limit(town,lane.id,2)!="")
		assert(s.paving.is_empty()==(i<3))
	assert(Trains.limit(town,lane.id,1)=="")
	assert(Trains.assigned(lane).size()==1)
	for id in Trains.assigned(lane):
		var animal:Dictionary=s.mules[id]
		assert(animal.phase=="out" and animal.path.front()==G.HOME and animal.path.back()==town.Posts.station(lane))
	Crews.post(town,lane)
	for i in 145:Crews.move(town)
	assert(lane.mule and lane.crew.size()==1)
	for i in 8:
		var key:int=s.serial
		town.request(source,G.HOME,"grain")
		var q:Dictionary=s.freight[key]
		town.Relay.pickup(s,q)
		town.Relay.pass_edge(town,q)
		town.Relay.unload(s,key)
	assert(Store.new(s).count(first)==8)
	return lane

func run() -> void:
	start()
	var sim=game.sim
	var road:=setup(sim)
	game.center=G.pos(road.line[1])+Vector2(12,-25)
	game.magnification=3.0
	game.hidden_ui=true
	game.set_speed(0)
	var steps:={}
	var last:=[]
	var before:=""
	var peak:=0.
	for i in 95:
		Crews.move(sim)
		if road.runs and (road.job>=0 or not road.has("staff")):break
		if not road.has("staff"):continue
		var stage:="approach"
		if road.job<0:stage="arrival"
		elif road.loaded:
			if road.wait:stage="loading"
			elif road.position>1.3:stage="crossing"
			else:stage="leaving"
		for j in 12:
			var pose:=Life.stance(road,sim,j/12.)
			# Settlers II: one donkey carries on its own, no train behind it.
			assert(pose.train.is_empty() and pose.animal.is_finite(),str([stage,pose]))
			# The view evens out the step from one duty to the next.
			if last and before==stage:peak=maxf(peak,last[0].distance_to(pose.animal))
			before=stage
			last=[pose.animal]
		if stage=="crossing":
			for second in [false,true]:
				assert(Life.Haul.goods(sim.s,road,second,0)=="grain")
		if not steps.has(stage):
			steps[stage]=true
			await frame(stage)
	assert(steps.size()==5 and peak<5.,str([steps,peak]))
	print("PASS one visible donkey and two panniers, five stages, %.2f px peak at 120 Hz"%peak)
	await finish()
