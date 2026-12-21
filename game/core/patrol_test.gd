extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Patrol=Town.Patrol
const Disk=preload("../storage/saves.gd")
const Shift=preload("../tests/shift.gd")
const FLAG:=G.HOME+G.SIDE
# An iron plot inside the first claim with no granite, tree or building beside it.
const ORE:=G.HOME-5-4*G.SIDE

func valid(s:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.})

func sample() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var s:=sim.s
	var tools:int=s.equipment.chisel
	assert(sim.can_build(ORE,"mine").contains("geologist"))
	assert(sim.can_build(ORE,"copperpit").contains("geologist"))
	assert(Patrol.order(sim,FLAG,"survey",G.at(2,0)).contains("striped"))
	assert(Patrol.order(sim,FLAG,"survey",G.at(-3,-11)).contains("Scout"))
	assert(Patrol.order(sim,FLAG,"survey",ORE)=="")
	var trip:Dictionary=s.patrols[FLAG]
	var id:int=trip.person
	var p:Dictionary=s.people[id]
	assert(p.phase=="fetch" and p.path.front()==p.home and p.path.back()==G.HOME)
	var seen:={}
	for i in 550:
		var step:String=trip.phase+p.phase
		if not seen.has(step):
			seen[step]=true
			assert(valid(s),step)
			var copy:=Town.new()
			copy.restore(bytes_to_var(var_to_bytes(s)))
			copy.advance()
			sim.advance()
			assert(copy.s==s,step)
		else:sim.advance()
		if p.phase=="idle":break
	assert(seen.has_all(["roadfetch","roadcollect","roadout","outready","workready","backready","backback"]))
	assert(not p.trade and not p.tool and s.equipment.chisel==tools and s.assays[ORE]=="mine")
	assert(not sim.can_build(ORE,"mine") and sim.can_build(ORE,"copperpit").contains("iron"))
	var bad:=s.duplicate(true)
	bad.assays[ORE]="copperpit"
	assert(not valid(bad))
	for cell in sim.open_land:
		# Veins take mines only: the plot must be ready for a pit except for the assay.
		if s.assays.has(cell) or sim.veins.get(cell)!="copperpit" or not sim.can_build(cell,"copperpit").contains("geologist"):continue
		assert(not Patrol.order(sim,FLAG,"survey",cell))
		var next:Dictionary=s.people[s.patrols[FLAG].person]
		assert(next.phase=="fetch" and next.path.front()==next.home and next.path.back()==G.HOME)
		assert(Shift.until(sim,func():return not s.has("patrols")))
		assert(Shift.until(sim,func():return sim.can_build(cell,"copperpit")!="Wait for the worker to return"))
		var issue:=sim.build(cell,"copperpit")
		assert(issue=="",str([G.offset(cell),issue]))
		break
	assert(sim.count("copperpit",false)==1 and valid(s))
	print("PASS tool pickup, road and field work, saves in seven phases, iron and copper, returned equipment")

func district() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var s:=sim.s
	assert(not Patrol.order(sim,FLAG,"survey",ORE))
	var trip:Dictionary=s.patrols[FLAG]
	var visited:=[]
	var interrupted:=false
	for tick in 800:
		if not s.has("patrols"):break
		if trip.phase=="work" and trip.delay==Patrol.TEST_TICKS:
			assert(Patrol.motion(s,trip,0.)==G.pos(trip.target))
			assert(not s.get("assays",{}).has(trip.target))
			assert(not trip.target in visited)
			if not visited:assert(trip.target==ORE)
			else:assert(s.assays.has(visited.back()))
			visited.append(trip.target)
			assert(valid(s))
		if not interrupted and trip.phase=="out" and trip.has("probes") and trip.pos>floorf(trip.pos):
			var record:Dictionary=bytes_to_var(var_to_bytes(s))
			assert(valid(record))
			var copy:=Town.new()
			copy.restore(record)
			var active:Dictionary=record.patrols[FLAG]
			var feet:=Patrol.motion(record,active,0.)
			Patrol.recall(copy,FLAG)
			assert(Patrol.motion(record,active,0.).distance_to(feet)<.001 and valid(record))
			assert(Shift.until(copy,func():return not record.has("patrols")))
			assert(record.assays.keys()==[ORE] and valid(record))
			var bad:=s.duplicate(true)
			bad.patrols[FLAG].probes[0]=trip.target
			assert(not valid(bad))
			interrupted=true
		sim.advance()
	assert(interrupted and not s.has("patrols"))
	assert(visited.size()==Patrol.SAMPLES and s.assays.keys()==visited,str(visited))
	for plot in visited:
		assert(s.assays[plot]==sim.veins[plot] and G.distance(plot,ORE)<=Patrol.REACH)
	print("PASS four separate walks and soil tests, saved second leg, mid-step recall and no unearned assays")

func scout() -> void:
	var sim:=Town.new()
	sim.begin(144,"race")
	var s:=sim.s
	# Landmarks moved with the new coast; scout the first one hidden at the start.
	var target:int=s.landmarks.keys().filter(func(cell):return not sim.sees(cell)).front()
	var flag:=G.at(-3,1)
	var before:=sim.territory.duplicate()
	assert(not sim.sees(target))
	assert(not Patrol.order(sim,flag,"scout",target))
	var trip:Dictionary=s.patrols[flag]
	var id:int=trip.person
	assert(Shift.until(sim,func():return trip.phase=="work"))
	assert(sim.sees(target) and sim.charted(target) and s.landmarks[target].found>=0)
	assert(sim.territory==before and not sim.rival.charted(target))
	assert(valid(s))
	assert(Shift.until(sim,func():return not s.has("patrols") and s.people[id].phase=="idle"))
	assert(not sim.sees(target) and sim.charted(target))
	assert(not Patrol.order(sim,flag,"scout",target))
	assert(Shift.until(sim,func():return trip_out(s,flag)))
	trip=s.patrols[flag]
	var before_turn:=Patrol.motion(s,trip,0.)
	assert(sim.remove_road(flag)=="")
	assert(not s.roads.has(flag) and trip.phase=="back")
	assert(Patrol.motion(s,trip,0.).distance_to(before_turn)<.001 and valid(s))
	assert(Shift.until(sim,func():return not s.roads.has(flag) and not s.has("patrols") and s.people[id].phase=="idle"))
	assert(valid(s))
	print("PASS scout contact without claiming, sight loss, fractional recall and automatic return after road removal")

func trip_out(s:Dictionary,flag:int) -> bool:
	var trip:Dictionary=s.patrols[flag]
	return trip.phase=="out" and trip.pos>1.3

func no_tool() -> void:
	var sim:=Town.new()
	sim.begin(144,"shore")
	var s:=sim.s
	s.equipment.chisel=0
	assert(not Patrol.order(sim,FLAG,"survey",ORE))
	assert(s.patrols[FLAG].person<0 and s.patrols[FLAG].problem.contains("chisel"))
	for i in 35:sim.advance()
	assert(valid(s) and not s.has("assays"))
	Patrol.recall(sim,FLAG)
	assert(not s.has("patrols"))
	s.equipment.chisel=1
	assert(not Patrol.order(sim,FLAG,"survey",ORE))
	var p:Dictionary=s.people[s.patrols[FLAG].person]
	Patrol.recall(sim,FLAG)
	assert(Shift.until(sim,func():return p.phase=="idle"))
	assert(not p.trade and s.equipment.chisel==1)
	print("PASS missing tool, cancellation and no charge before collection")

func _init() -> void:
	sample()
	district()
	scout()
	no_tool()
	quit()
