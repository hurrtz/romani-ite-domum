extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Farm = preload("husbandry.gd")
const Pen = preload("brush.gd")
const Activity = preload("activity.gd")

# The legal plot nearest the hall, ties by map address.
func plot_for(sim,kind:String) -> int:
	var cells:Array=sim.territory.keys()
	cells.sort_custom(func(a,b):return [G.hops(a,G.HOME),a]<[G.hops(b,G.HOME),b])
	for cell in cells:
		if sim.can_build(cell,kind)=="":return cell
	return -1

func run() -> void:
	start()
	var sim = game.sim
	var barn: int = sim.of_kind("farm")
	var ground: Dictionary = Farm.plots(sim)
	# The street and the door flag take two neighbours. Three of the four
	# open neighbours become fields, all touching the farm.
	assert(ground[barn].size()==3)
	for n in ground[barn]:assert(G.adjacent(n,barn))
	assert(G.at(2,2) not in ground[barn] and G.at(2,3) not in ground[barn])
	var house:Dictionary=sim.s.sites[barn].duplicate(true)
	var village:={"sites":{barn:house},"culture":sim.s.culture}
	for d in G.STEPS:
		house.facing=d
		for e in G.STEPS:
			var crop:=G.pos(barn+e)
			var path:=Farm.trail(village,barn,crop,crop)
			assert(path[0]==G.pos(barn)+Farm.Way.Doors.entry(village,barn))
			assert(path[1]==G.pos(barn)+Farm.Way.Doors.landing(village,barn))
			assert(path[-1]==crop)
			for i in range(2,path.size()):
				for j in 17:
					# Stay half an edge from the barn on the equilateral ground.
					var here:=G.unproject(path[i-1].lerp(path[i],j/16.)-G.pos(barn))
					assert(G.ground(here).length()>.5)
	Shift.staff(sim,barn)
	Shift.staff(sim,sim.of_kind("quarry"))
	var field := Farm.field(barn,ground[barn])
	var door := Farm.farmer(sim.s,barn,field,0,1)
	var end := Farm.farmer(sim.s,barn,field,1,1)
	assert(door[2]==G.pos(barn)+Farm.Way.Doors.entry(sim.s,barn))
	assert(door[2]==end[2] and end[5]==Pen.Pose.LADEN)
	var prior: Vector2 = door[2]
	for i in 151:
		var hand := Farm.farmer(sim.s,barn,field,i/150.0,1)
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
	# No building may stand beside the farm any more. A road from its flag
	# round the barn to the main street takes all four open neighbours.
	var lane:=[G.at(2,3),G.at(3,4),G.at(4,4),G.at(4,3),G.at(3,2),G.at(2,1)]
	for plot in ground[barn]:assert(plot in lane)
	assert(sim.lay_road(lane)=="")
	assert(Farm.plots(sim)[barn].is_empty())
	await frame("garden")
	var grain: int = b.output
	assert(Shift.until(sim,func():return b.output==grain+2,480))
	var added := plot_for(sim,"fold")
	assert(sim.build(added,"fold")=="")
	game.act("inspect/"+str(added))
	game.act("watch")
	var fold: Dictionary=sim.s.sites[added]
	assert(Shift.until(sim,func():return fold.ready and fold.progress>10.9,1850))
	assert(sim.Assignments.ready(fold))
	await frame("shearing")
	print("PASS farm plots, continuous walking, watering, paused tools, yard and shearing")
	await finish()
