extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")
const CAMP=G.HOME+1+2*G.SIDE

func record(sim) -> Dictionary:
	return {"version":Disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.}

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var s:=sim.s
	var hall:Dictionary=s.sites[G.HOME]
	assert(sim.build(CAMP,"barracks")=="")
	var b:Dictionary=s.sites[CAMP]
	# Without homes the barracks trains only for empty beds of the watch:
	# a standing fort asks for two soldiers beyond the Hall's four guards.
	var fort:=-1
	for cell in G.near(G.HOME,12.):
		if sim.can_build(cell,"fort")=="":
			fort=cell
			break
	assert(sim.build(fort,"fort")=="")
	s.sites[fort].ready=true
	sim.reindex()
	assert(sim.Garrison.capacity(sim)==6)
	assert(Shift.until(sim,func():return b.ready and b.get("present",0)==1,2800))
	var instructor:int=b.crew[0]
	var disk:=Disk.new()
	assert(s.people[instructor].tool=="bugle" and s.people[instructor].phase=="ready")
	assert(s.guards.size()==4 and b.progress==0. and disk.valid(record(sim)))
	assert(sim.train_as(CAMP,"bow")!="")
	assert(sim.train_as(CAMP,"longbow")=="")
	for k in sim.needs(b):
		if k!="helm":hall.stock[k]=4
	for i in 550:sim.advance()
	assert(sim.missing(CAMP)=={"helm":1} and b.crew==[instructor] and b.progress==0.)
	hall.stock.helm=1
	assert(Shift.until(sim,func():return b.progress>=4.))
	assert(sim.train_as(CAMP,"sword")=="")
	assert(b.weapon=="longbow" and b.next_weapon=="sword" and disk.valid(record(sim)))
	var copy:=Town.new()
	copy.restore(bytes_to_var(var_to_bytes(s)))
	copy.s.sites[CAMP].next_weapon="spade"
	assert(not disk.valid(record(copy)))
	copy.s.sites[CAMP].next_weapon="sword"
	for i in 190:
		sim.advance()
		copy.advance()
	assert(copy.s==s and b.output==1 and b.weapon=="sword" and b.crew==[instructor])
	assert(s.guards.back().arm=="longbow" and s.people[s.guards.back().resident].tool=="bow")
	assert(sim.retire(CAMP)=="")
	assert(s.people[instructor].phase=="back" and s.people[instructor].path.back()==G.HOME and s.people[instructor].tool)
	assert(disk.valid(record(sim)))
	print("PASS standing instructor, missing helmet, queued weapon, save mid-class and a single graduation")
	quit()
