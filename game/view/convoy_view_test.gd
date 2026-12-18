extends "../tests/play_scene.gd"

const Convoy=preload("../core/convoy_test.gd")
const Life=preload("life.gd")
const Crews=preload("../tests/crews.gd")

func run() -> void:
	start()
	var sim=game.sim
	var road:=Convoy.setup(sim)
	game.center=G.pos(road.line[1])+Vector2(12,-25)
	game.magnification=3.0
	game.hidden_ui=true
	game.set_speed(0)
	var steps:={}
	var last:=[]
	var peak:=0.
	for i in 95:
		Crews.move(sim)
		if not road.has("staff"):
			if road.runs:break
			continue
		var stage:="approach"
		if road.job<0:stage="arrival"
		elif road.loaded:
			if road.wait:stage="loading"
			elif road.position>1.3:stage="crossing"
			else:stage="leaving"
		for j in 12:
			var pose:=Life.stance(road,sim,j/12.)
			assert(pose.train.size()==2 and pose.train[0].distance_to(pose.train[1])>13.)
			if last:
				for k in 2:peak=maxf(peak,last[k].distance_to(pose.train[k]))
			last=pose.train
		if stage=="crossing":
			for rank in 3:
				for second in [false,true]:
					assert(Life.Haul.goods(sim.s,road,second,rank)=="grain")
		if not steps.has(stage):
			steps[stage]=true
			await frame(stage)
	assert(steps.size()==5 and peak<5.,str([steps,peak]))
	print("PASS three visible mules and six panniers, five stages, %.2f px peak at 120 Hz"%peak)
	await finish()
