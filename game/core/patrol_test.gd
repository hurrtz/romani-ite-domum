extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Patrol=Town.Patrol
const Disk=preload("../storage/saves.gd")
const Shift=preload("../tests/shift.gd")
const Modest = preload("../tests/modest.gd")
const FLAG:=G.HOME+G.SIDE

func valid(s:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.})

# RttR figures/nofGeologist.cpp: at his flag the geologist places up to 15
# signs at random reachable points nearby, digging 100 game frames each.
func sample() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	Modest.shrink(sim)
	var s:=sim.s
	var tools:int=s.equipment.chisel
	assert(Patrol.order(sim,G.at(-9,-9),"survey",-1).contains("flag"))
	assert(Patrol.order(sim,FLAG,"survey",-1)=="")
	assert(Patrol.order(sim,FLAG,"survey",-1).contains("already"))
	var trip:Dictionary=s.patrols[FLAG]
	var id:int=trip.person
	var p:Dictionary=s.people[id]
	# A helper of the founding Hall takes the hammer from its own stock.
	assert(p.phase=="collect" and p.home==G.HOME)
	var seen:={}
	var digs:=[]
	var dug:=0
	for i in 2400:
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
		if s.has("patrols") and trip.phase=="work":dug+=1
		elif dug:
			digs.append(dug)
			dug=0
		if p.phase=="idle":break
	assert(seen.has_all(["roadcollect","outready","workready","backready","backback"]))
	# Settlers II: the geologist keeps his trade and hammer in the Hall.
	assert(p.trade=="Geologist" and p.tool=="chisel" and s.equipment.chisel==tools-1 and not s.has("patrols"))
	var signs:=Patrol.signs(s)
	assert(signs.size()==Patrol.SIGNS,str(signs.size()))
	var first:=Patrol.SEARCH
	var found:=0
	for cell in signs:
		var sign:Dictionary=signs[cell]
		first=mini(first,G.hops(cell,FLAG))
		assert(sign.ore==Town.Geology.ore(s,cell) and sign.units==Town.Geology.units(s,cell))
		assert(s.land[cell]=="" and not s.markers.has(cell) and not G.occupied(s,cell))
		if sign.ore:found+=1
	# Narrowed to two rings past the first usable one, at most ten.
	for cell in signs:assert(G.hops(cell,FLAG)<=mini(Patrol.NARROW,first+2))
	# A find earns a short cheer before the sign goes in.
	assert(digs.min()==Patrol.DIG_TICKS and (found==0 or digs.max()==Patrol.DIG_TICKS+Patrol.CHEER_TICKS),str(digs))
	if found:assert(sim.notices.any(func(n):return n.text.begins_with("Geologist found")))
	# Signs are only information: building and flags ignore them, and they
	# fade after 8,500 game frames.
	var bad:=s.duplicate(true)
	bad.signs[signs.keys()[0]].units=99
	assert(not valid(bad))
	var later:=s.duplicate(true)
	later.tick+=Patrol.SIGN_TICKS
	assert(Patrol.signs(later).is_empty() and valid(later))
	print("PASS geologist at a flag: %d signs, %d with ore, saved in every phase, tools returned"%[signs.size(),found])

# Signs keep their distance from each other and from flags and trees; a
# recall mid-step walks straight back to the flag.
func district() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	Modest.shrink(sim)
	var s:=sim.s
	assert(not Patrol.order(sim,FLAG,"survey",-1))
	var trip:Dictionary=s.patrols[FLAG]
	var interrupted:=false
	for tick in 1200:
		if not s.has("patrols"):break
		if trip.phase=="work" and trip.delay==Patrol.DIG_TICKS:
			assert(Patrol.motion(s,trip,0.)==G.pos(trip.target))
			assert(Patrol.reserved(s,trip.target) and not Patrol.signs(s).has(trip.target))
		if not interrupted and trip.phase=="out" and trip.signs<Patrol.SIGNS-1 and trip.pos>floorf(trip.pos):
			var record:Dictionary=bytes_to_var(var_to_bytes(s))
			assert(valid(record))
			var copy:=Town.new()
			copy.restore(record)
			var active:Dictionary=record.patrols[FLAG]
			var feet:=Patrol.motion(record,active,0.)
			var placed:=Patrol.signs(record).size()
			Patrol.recall(copy,FLAG)
			assert(active.phase=="back" and active.trail.back()==FLAG)
			assert(Patrol.motion(record,active,0.).distance_to(feet)<.001 and valid(record))
			assert(Shift.until(copy,func():return not record.has("patrols")))
			assert(Patrol.signs(record).size()==placed and valid(record))
			var bad:=s.duplicate(true)
			bad.patrols[FLAG].trail[-1]=FLAG
			assert(not valid(bad))
			interrupted=true
		sim.advance()
	assert(interrupted and not s.has("patrols"))
	print("PASS separate walks and digs, saved leg, mid-step recall back to the flag")

func scout() -> void:
	var sim:=Town.new()
	sim.begin(144,"race")
	Modest.shrink(sim)
	Modest.shrink(sim.rival)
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

# Beside a mountain the signs name the ore and its amount.
func ridge() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	Modest.shrink(sim)
	var s:=sim.s
	var flag:=-1
	for cell in sim.veins:
		if flag>=0:break
		if not Town.Geology.ore(s,cell) or not sim.territory.has(cell):continue
		for d in G.FAN:
			var n:int=cell+d
			if sim.veins.has(n) or sim.flag_issue(n)!="" or G.hops(n,FLAG)<4:continue
			if sim.pave(FLAG,n)=="":
				flag=n
				break
	assert(flag>=0)
	assert(not Patrol.order(sim,flag,"survey",-1))
	assert(Shift.until(sim,func():return not s.has("patrols"),3000))
	var signs:=Patrol.signs(s)
	var ores:=signs.values().filter(func(sign):return sign.ore!="")
	assert(signs.size()==Patrol.SIGNS and ores.size()>0)
	for sign in ores:assert(sign.units>0 and sign.ore in Town.Geology.MINES)
	assert(sim.notices.any(func(n):return n.text.begins_with("Geologist found")))
	print("PASS %d of %d signs beside a mountain name iron or copper"%[ores.size(),signs.size()])

func no_tool() -> void:
	var sim:=Town.new()
	sim.begin(144,"shore")
	Modest.shrink(sim,true)
	var s:=sim.s
	s.equipment.chisel=0
	assert(not Patrol.order(sim,FLAG,"survey",-1))
	assert(s.patrols[FLAG].person<0 and s.patrols[FLAG].problem.contains("chisel"))
	for i in 35:sim.advance()
	assert(valid(s) and Patrol.signs(s).is_empty())
	Patrol.recall(sim,FLAG)
	assert(not s.has("patrols"))
	s.equipment.chisel=1
	assert(not Patrol.order(sim,FLAG,"survey",-1))
	var p:Dictionary=s.people[s.patrols[FLAG].person]
	Patrol.recall(sim,FLAG)
	assert(Shift.until(sim,func():return p.phase=="idle"))
	assert(not p.trade and s.equipment.chisel==1)
	print("PASS missing tool, cancellation and no charge before collection")

func _init() -> void:
	sample()
	district()
	scout()
	ridge()
	no_tool()
	quit()
