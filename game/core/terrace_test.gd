extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"village")
	var cell := G.at(-2,2)
	assert(sim.build(cell,"terrace")=="")
	assert(sim.households()==1 and sim.manifest_limit()==10)
	var s := sim.s
	var b: Dictionary = s.sites[cell]
	b.stock = Sim.Book.COST.terrace.duplicate()
	for i in Sim.Blueprint.seconds("terrace")*sim.HZ:
		sim.work(cell)
	assert(b.ready and sim.households()==4 and sim.progress(2)==4)
	assert(sim.manifest_limit()==19 and sim.Garrison.capacity(sim)==12)
	# Three independent appetites and expiry times in one footprint.
	assert(sim.fed()==0)
	b.stock.cured = 1
	sim.work(cell)
	assert(s.eaten==1 and sim.fed()==1)
	s.tick += 13
	b.stock.fish = 2
	sim.work(cell)
	assert(s.eaten==3 and sim.fed()==3)
	s.tick = sim.SUPPER-7*sim.HZ
	sim.order_supper(cell,b,19)
	sim.order_supper(cell,b,19)
	assert(sim.incoming(cell,"bread")==1)
	s.tick += 7*sim.HZ
	assert(sim.fed()==2)
	s.tick += 13
	assert(sim.fed()==0)
	sim.order_supper(cell,b,19)
	assert(sim.incoming(cell,"bread")==3)
	var disk := Disk.new()
	var entry := {"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	assert(disk.valid(entry))
	b.meals.pop_back()
	assert(not disk.valid(entry))
	b.meals.append(0)
	assert(disk.valid(entry))
	var other := Sim.new()
	other.restore(s.duplicate(true))
	for i in 200:
		other.advance()
		sim.advance()
	assert(s==other.s)
	assert(sim.servings(b,s.tick)==3 and sim.status(cell)=="3 / 3 families fed")
	assert(sim.retire(cell)=="")
	assert(sim.households()==1 and sim.manifest_limit()==10 and sim.Garrison.capacity(sim)==6)
	print("PASS three separate suppers, reservations, saved clocks, charter, transport and guard capacity")
	quit()
