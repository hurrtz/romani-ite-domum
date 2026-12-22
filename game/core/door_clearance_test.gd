extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Disk=preload("../storage/saves.gd")
const FLAG:=G.HOME-3+G.SIDE
const A:=FLAG-G.SIDE
const B:=FLAG-1

func _init() -> void:
	var sim:=Town.new()
	sim.begin_free(144,"shore")
	var s:=sim.s
	assert(sim.build(A,"lodge",false,G.SIDE)=="")
	assert(sim.remove_road(FLAG)=="")
	assert(not s.sites.has(A) and not s.markers.has(FLAG))
	assert(sim.pave(sim.front(G.HOME),FLAG)=="")
	for cell in [A,B]:
		sim.put(cell,"lodge",true,true,FLAG-cell)
		s.sites[cell].stock.grain=3
		s.sites[cell].paused=true
	sim.reindex()
	var end:=sim.front(G.HOME)
	var grain:=sim.amount(G.HOME,"grain")
	sim.request(A,G.HOME,"grain")
	for i in 200:
		sim.advance()
		if s.freight.values().any(func(q):return q.aboard):break
	assert(s.freight.values().any(func(q):return q.aboard))
	assert(sim.remove_road(FLAG)=="")
	assert(s.sites[A].closing and s.sites[B].closing and not s.markers.has(FLAG) and not s.has("cuts"))
	var replay:=Town.new()
	replay.restore(bytes_to_var(var_to_bytes(s)))
	var disk:=Disk.new()
	for i in 1800:
		sim.advance()
		replay.advance()
		if not i%20:assert(disk.valid({"version":disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}))
		if not s.sites.has(A) and not s.sites.has(B) and sim.amount(G.HOME,"grain")==grain+5:break
	assert(s==replay.s and not sim.closing)
	assert(not s.sites.has(A) and not s.sites.has(B) and not s.markers.has(FLAG))
	# Settlers II: the grain already set down at the removed flag is lost;
	# the five still inside the lodges are salvaged to the Hall.
	assert(sim.amount(G.HOME,"grain")==grain+5 and s.markers.has(end))
	assert(not s.freight and s.sites.has(G.HOME))
	assert(sim.remove_road(end)=="" and s.sites.has(G.HOME))
	print("PASS entrance removal, disconnected plan, shared flag with freight lost, salvage to Hall, reload and Hall protection")
	quit()
