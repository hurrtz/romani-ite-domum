extends SceneTree

const Town=preload("voyage.gd")
const Disk=preload("../storage/saves.gd")
const G=Town.G
const Fire=Town.Fire

func _init() -> void:
	var sim:=Town.new()
	sim.begin_free(144,"shore")
	var s:=sim.s
	var cell:=G.at(-3,0)
	var gate:=cell+G.SIDE
	assert(sim.build(cell,"lodge",false,G.SIDE)=="")
	assert(sim.retire(cell)=="" and not s.has("burns"))
	# A building site leaves no fire either, however far it has come.
	sim.put(cell,"lodge",false,true,G.SIDE)
	s.sites[cell].progress=20.
	sim.reindex()
	assert(sim.retire(cell)=="" and not s.has("burns") and not s.sites.has(cell))
	assert(Fire.CLEAR==616 and Fire.FLAMES==410)
	sim.put(cell,"lodge",true,true,G.SIDE)
	s.sites[cell].stock.log=4
	sim.reindex()
	assert(not sim.connected(cell))
	assert(sim.retire(cell)=="" and not sim.count("lodge") and not s.sites.has(cell))
	assert(sim.can_build(cell,"lodge",false,G.SIDE).begins_with("Burning"))
	var disk:=Disk.new()
	var save:={"version":disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}
	assert(disk.valid(save))
	s.burns[cell].start+=1
	assert(not disk.valid(save))
	s.burns[cell].start-=1
	for i in Fire.FLAMES:
		sim.advance()
	assert(sim.can_build(cell,"lodge",false,G.SIDE).begins_with("Cooling"))
	assert(not sim.capacity(cell) and not sim.road_point(cell) and sim.add_flag(cell)!="")
	assert(disk.valid(save))
	var copy:=Town.new()
	copy.restore(bytes_to_var(var_to_bytes(s)))
	for i in Fire.CLEAR-Fire.FLAMES:
		assert(not sim.open_land.has(cell))
		sim.advance()
		copy.advance()
	assert(s==copy.s and not s.has("burns") and s.markers.has(gate))
	assert(sim.build(cell,"lodge",false,G.SIDE)=="")
	print("PASS stores burn, building sites leave no fire, the flag stays, saved flames cool and release ground after 185 seconds")
	quit()
