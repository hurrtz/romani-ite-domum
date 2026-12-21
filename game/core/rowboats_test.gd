extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Disk=preload("../storage/saves.gd")
const Shift=preload("../tests/shift.gd")
const YARD:=4+2*G.SIDE+G.HOME
const Boats=Town.Rowboats

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var pier:=sim.of_kind("pier")
	assert(Boats.order(sim,pier)!="")
	sim.s.chapter=7
	sim.s.ribbon=true
	sim.put(YARD,"yard",true)
	sim.reindex()
	var b:Dictionary=sim.s.sites[YARD]
	b.progress=4.5
	assert(Boats.order(sim,YARD)=="" and b.skiff_for==pier)
	Boats.cancel(b)
	assert(b.progress==4.5 and not b.has("skiff_for"))
	assert(Boats.order(sim,pier)=="" and Boats.order(sim,YARD)!="")
	b.stock=Boats.COST.duplicate()
	Shift.staff(sim,YARD)
	for i in 55:sim.work(YARD)
	b.paused=true
	var progress:float=b.progress
	for i in 30:sim.work(YARD)
	assert(progress>0. and b.progress==progress)
	b.paused=false
	var disk:=Disk.new()
	var saved:={"version":disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.}
	assert(disk.valid(saved))
	b.skiff_for=G.HOME
	assert(not disk.valid(saved))
	b.skiff_for=pier
	var other:=Town.new()
	other.restore(bytes_to_var(var_to_bytes(sim.s)))
	for town in [sim,other]:
		var hut:Dictionary=town.s.sites[pier]
		hut.progress=8.
		for i in 65:town.work(YARD)
		var yard:Dictionary=town.s.sites[YARD]
		assert(yard.stage==0 and yard.progress==4.5 and not yard.has("skiff_for"))
		assert(yard.stock.log==0 and yard.stock.board==0)
		assert(Boats.order(town,pier)!="" and hut.light_hull==false)
		Shift.staff(town,pier)
		# Settlers II: the fisher walks to the bank; the boat is taken
		# into use after the next trip but no longer shortens it.
		hut.progress=0.
		hut.rest_until=town.s.tick
		# Clear the catch so far and its pending deliveries: a fisher waits
		# while his goods are still inside (economy carry_out).
		for key in town.s.freight.keys():
			if town.s.freight[key].from==pier and not town.s.freight[key].aboard:town.s.freight.erase(key)
		for good in hut.stock:hut.stock[good]=0
		town.work(pier)
		assert(hut.has("fishing") and town.work_seconds(hut)==town.Fishery.times(hut.fishing).back())
		for i in 200:
			town.work(pier)
			if not hut.has("fishing"):break
		assert(hut.light_hull and not hut.has("fishing"))
	assert(other.s==sim.s and disk.valid(saved))
	print("PASS yard and hut orders, cancellation, pause, complete light boat through reload, in use after the next trip")
	quit()
