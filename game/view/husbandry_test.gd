extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Farm = preload("husbandry.gd")
const Pen = preload("brush.gd")
const Activity = preload("activity.gd")

func run() -> void:
	start()
	var sim = game.sim
	var barn: int = sim.of_kind("farm")
	var ground: Dictionary = Farm.plots(sim)
	# The terrace now occupies the north plot in a guided village.
	assert(ground[barn].size()==2)
	assert(G.at(2,-2) not in ground[barn])
	Shift.staff(sim,barn)
	Shift.staff(sim,sim.of_kind("quarry"))
	var field := Farm.field(barn,ground[barn])
	var door := Farm.farmer(barn,field,0,1)
	var end := Farm.farmer(barn,field,1,1)
	assert(door[2]==end[2] and end[5]==Pen.Pose.LADEN)
	var prior: Vector2 = door[2]
	for i in 151:
		var hand := Farm.farmer(barn,field,i/150.0,1)
		assert(prior.distance_to(hand[2])<8.5)
		prior = hand[2]
		if i>=47 and i<=83:
			assert((prior.x-field.x)*hand[3].x<=0)
	game.act("inspect/"+str(barn))
	game.act("watch")
	for i in 72:
		sim.advance()
	await frame("watering")
	var b: Dictionary = sim.s.sites[barn]
	var quarry: int = sim.of_kind("quarry")
	var rock: Dictionary = sim.s.sites[quarry]
	var path := Activity.tour(sim,quarry)
	b.paused = true
	rock.paused = true
	var moment := Farm.clock(sim,barn,0)
	var patient := Activity.worker(sim,quarry,path,0)
	for i in 30:
		sim.advance()
	assert(Farm.clock(sim,barn,.9)==moment)
	assert(Activity.worker(sim,quarry,path,.9)==patient)
	b.paused = false
	rock.paused = false
	for plot in ground[barn]:
		assert(sim.build(plot,"house",false)=="")
	assert(Farm.plots(sim)[barn].is_empty())
	await frame("garden")
	var grain: int = b.output
	assert(Shift.until(sim,func():return b.output==grain+2,480))
	var added := G.at(-2,2)
	assert(sim.build(added,"fold")=="")
	game.act("inspect/"+str(added))
	game.act("watch")
	var fold: Dictionary=sim.s.sites[added]
	assert(Shift.until(sim,func():return fold.ready and fold.progress>10.9,1850))
	assert(sim.Assignments.ready(fold))
	await frame("shearing")
	print("PASS farm plots, continuous walking, watering, paused tools, yard and shearing")
	await finish()
