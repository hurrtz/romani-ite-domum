extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Shift = preload("../tests/shift.gd")
const Disk = preload("../storage/saves.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"village")
	# The nearest plot that takes a large home.
	var cell := -1
	for plot in G.near(G.HOME,7.5):
		if sim.can_build(plot,"terrace")=="":
			cell=plot
			break
	assert(sim.build(cell,"terrace")=="")
	assert(sim.households()==6 and sim.households(true)==1 and sim.manifest_limit()==10)
	var s := sim.s
	var b: Dictionary = s.sites[cell]
	b.stock = Sim.Book.COST.terrace.duplicate()
	for phase in 2:
		Shift.staff(sim,cell)
		for i in (Sim.Blueprint.assembly("terrace") if phase else Sim.Blueprint.grade("terrace"))*sim.HZ:
			sim.work(cell)
	var serving: int=s.tick
	assert(b.ready and sim.households()==9 and sim.households(true)==4 and s.people.size()==54 and sim.progress(2)==4)
	assert(sim.manifest_limit()==19 and sim.Garrison.capacity(sim)==12)
	# Three independent appetites and expiry times in one footprint.
	assert(sim.fed()==0)
	b.stock.cured = 1
	sim.work(cell)
	assert(s.eaten==1 and sim.fed()==1)
	assert(sim.dish(b,0)=="cured" and sim.dish(b,1)=="" and sim.dish(b,2)=="")
	s.tick += 13
	b.stock.fish = 2
	sim.work(cell)
	assert(s.eaten==3 and sim.fed()==3)
	assert(b.dishes==["cured","fish","fish"])
	s.sites[G.HOME].stock.bread+=3
	s.tick = serving+sim.SUPPER-7*sim.HZ
	sim.order_supper(cell,b,19)
	sim.order_supper(cell,b,19)
	assert(sim.incoming(cell,"bread")==1)
	s.tick += 7*sim.HZ
	assert(sim.fed()==2 and sim.dish(b,0)=="" and sim.dish(b,1)=="fish")
	s.tick += 13
	assert(sim.fed()==0)
	sim.order_supper(cell,b,19)
	assert(sim.incoming(cell,"bread")==3)
	var disk := Disk.new()
	var entry := {"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	assert(disk.valid(entry))
	for bad in [["bread"],"bread",["cured","leather","fish"],[3,"fish","fish"]]:
		b.dishes=bad
		assert(not disk.valid(entry))
	b.erase("dishes")
	assert(disk.valid(entry))
	b.meals.pop_back()
	assert(not disk.valid(entry))
	b.meals.append(0)
	assert(disk.valid(entry))
	var other := Sim.new()
	other.restore(s.duplicate(true))
	for i in 800:
		other.advance()
		sim.advance()
		if sim.servings(b,s.tick)==3: break
	assert(s==other.s)
	assert(sim.servings(b,s.tick)==3 and sim.status(cell)=="3 / 3 families fed")
	assert(sim.retire(cell)=="")
	assert(sim.households()==6 and sim.households(true)==1 and sim.manifest_limit()==10 and sim.Garrison.capacity(sim)==6)
	print("PASS three separate suppers, reservations, saved clocks, charter, transport and guard capacity")
	quit()
