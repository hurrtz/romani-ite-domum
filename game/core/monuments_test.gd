extends SceneTree

const Assembly=preload("assembly.gd")
const Town=preload("voyage.gd")
const Book=Town.Book
const Size=Town.Blueprint.Size
const G=Town.G
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

func valid(state:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.})

func build(kind:String) -> void:
	var charter:Dictionary=Book.CIVIC[kind]
	var sim:=Town.new()
	var cell:=G.at(6,4)
	var other:=G.at(-5,-1)
	sim.begin(144,"village",(charter.shore+1)%preload("res://core/communities.gd").NAMES.size())
	assert(sim.can_build(cell,kind,false).contains("community"))
	sim.begin(144,"village",charter.shore)
	var costs:Dictionary=Book.COST[kind]
	for good in costs:assert(good in Assembly.ORDER)
	var initial:={}
	for shop in Book.RECIPES:initial[shop]=sim.rate(shop)
	assert(sim.Blueprint.size_of(kind)==Size.SPECIAL and sim.capacity(cell)==Size.SPECIAL)
	assert(sim.can_build(G.at(-3,-2),kind,false).ends_with("needs Special"))
	assert(sim.build(cell,kind,false)=="")
	assert(sim.can_build(other,kind,false).contains("already"))
	for d in G.STEPS:assert(sim.capacity(cell+d)<=Size.SMALL)
	var b:Dictionary=sim.s.sites[cell]
	assert(not sim.connected(cell))
	# Even a fully provided monument cannot operate without its road.
	b.stock=costs.duplicate()
	for i in 3:sim.work(cell)
	assert(b.progress==0.)
	# Roads end at a flag: join the main street at the pier flag.
	assert(sim.pave(sim.front(cell),G.at(4,1))=="" and sim.connected(cell))
	for grade in [true,false]:
		Shift.staff(sim,cell)
		assert(b.crew.size()==(1 if grade else 6))
		var duration:=sim.Blueprint.grade(kind) if grade else sim.Blueprint.assembly(kind)
		for frame in duration*sim.HZ:
			assert(not b.ready and sim.rate(charter.shops[0])==initial[charter.shops[0]])
			sim.work(cell)
	assert(b.ready and not b.has("crew") and sim.status(cell).contains("active"))
	assert(valid(sim.s))
	var loaded:=Town.new()
	loaded.restore(bytes_to_var(var_to_bytes(sim.s)))
	for shop in Book.RECIPES:
		var factor:=1.25 if shop in charter.shops else 1.
		assert(is_equal_approx(loaded.rate(shop),initial[shop]*factor))
	var key:String=charter.shops[0]
	b.paused=true
	assert(is_equal_approx(sim.rate(key),initial[key]))
	b.paused=false
	# Cut the supply road in a second town. Wait for the crew to leave.
	var door:int=loaded.front(cell)
	assert(not loaded.s.markers.has(loaded.route(cell,G.HOME)[2]))
	assert(loaded.remove_road(loaded.route(cell,G.HOME)[2])=="" and loaded.s.markers.has(door))
	assert(Shift.until(loaded,func():return not loaded.connected(cell)))
	assert(loaded.s.sites.has(cell) and is_equal_approx(loaded.rate(key),initial[key]))
	assert(sim.retire(cell)=="" and is_equal_approx(sim.rate(key),initial[key]))
	var invalid:Dictionary=loaded.s.duplicate(true)
	invalid.sites[other]=invalid.sites[cell].duplicate(true)
	assert(not valid(invalid))
	# A monument burns with its flag, as any building does.
	assert(loaded.remove_road(door)=="" and not loaded.s.markers.has(door))
	assert(loaded.Fire.status(loaded.s,cell)!="" and is_equal_approx(loaded.rate(key),initial[key]))
	print("PASS %s, six builders, four trades, pause, disconnected road, restore and demolition"%Book.NAMES[kind])

func _init() -> void:
	for culture in preload("res://core/communities.gd").NAMES.size():
		var local:=Book.GROUPS.Civic.filter(func(id):return Book.CIVIC[id].shore==culture)
		assert(local.size()==2)
		for kind in local:build(kind)
	quit()
