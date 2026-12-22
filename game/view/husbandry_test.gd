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
	# The farm draws no stand-in beds: its crops are the real fields.
	assert(Farm.plots(sim)[barn].is_empty())
	Shift.staff(sim,barn)
	Shift.staff(sim,sim.of_kind("quarry"))
	game.act("inspect/"+str(barn))
	game.act("watch")
	for i in 72:
		sim.advance()
	await frame("watering")
	var b: Dictionary = sim.s.sites[barn]
	var quarry: int = sim.of_kind("quarry")
	var rock: Dictionary = sim.s.sites[quarry]
	assert(Shift.until(sim,func():return Activity.out(sim,quarry),900))
	b.paused = true
	rock.paused = true
	var moment := Farm.clock(sim,barn,0)
	var patient := Activity.worker(sim,quarry,0)
	for i in 30:
		sim.advance()
	assert(Farm.clock(sim,barn,.9)==moment)
	assert(Activity.worker(sim,quarry,.9)==patient)
	b.paused = false
	rock.paused = false
	# The farmer sows within two points; the drawn crop follows growth.
	assert(Shift.until(sim,func():return sim.s.fields.keys().any(func(c):return G.hops(c,barn)<=2),900))
	var field:int=sim.s.fields.keys().filter(func(c):return G.hops(c,barn)<=2)[0]
	var young:=Farm.phase(sim.s,field)
	sim.s.fields[field]-=sim.Fields.ripens(sim.s)/2
	var older:=Farm.phase(sim.s,field)
	sim.s.fields[field]=sim.s.tick-sim.Fields.ripens(sim.s)
	var ripe:=Farm.phase(sim.s,field)
	assert(young<older and older<ripe and ripe*63>=33)
	await frame("fields")
	var added := plot_for(sim,"fold")
	assert(sim.build(added,"fold")=="")
	game.act("inspect/"+str(added))
	game.act("watch")
	var fold: Dictionary=sim.s.sites[added]
	assert(Shift.until(sim,func():return fold.ready and fold.progress>10.9,1850))
	assert(sim.Assignments.ready(fold))
	await frame("shearing")
	print("PASS real grain fields drawn by growth, paused tools, yard and shearing")
	await finish()
