extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const V=Town.Vision
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"race")
	var s:=sim.s
	# The nearest legal watch post, and the nearest unseen land beyond it.
	var site:=-1
	for plot in G.near(G.HOME,7.5):
		if sim.can_build(plot,"post")=="":
			site=plot
			break
	var hill:=-1
	for cell in s.land:
		if sim.sees(cell) or sim.charted(cell):continue
		if hill<0 or G.distance(cell,site)<G.distance(hill,site) or (G.distance(cell,site)==G.distance(hill,site) and cell<hill):hill=cell
	assert(site>=0 and hill>=0)
	assert(sim.sees(G.HOME) and s.land.has(hill) and not sim.charted(hill))
	var saved:=hash(s)
	sim.revealed=true
	assert(sim.sees(hill) and sim.charted(hill) and not sim.rival.sees(hill))
	sim.revealed=false
	assert(not sim.sees(hill) and hash(s)==saved)
	assert(sim.build(site,"post")=="")
	assert(not sim.sees(hill))
	# Settlers II: a post holds three guards; recall them once all arrived.
	assert(Shift.until(sim,func():return sim.sees(hill) and sim.on_watch(site)==Town.Book.GARRISONS.post.capacity,4200))
	assert(sim.territory.has(hill) and not sim.rival.charted(hill))
	assert(sim.Garrison.set_staff(sim,site,0)=="")
	assert(not sim.sees(hill) and sim.charted(hill) and not sim.territory.has(hill))
	var last:=1.
	for i in V.RETURN_TICKS+1:
		var light:=V.light(s,hill)
		assert(light<=last and light>=.38 and V.light(s,site)==1.)
		last=light
		if i==V.RETURN_TICKS/2:
			var state:Dictionary=bytes_to_var(var_to_bytes(s))
			assert(Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.}))
			var copy:=Town.new()
			copy.restore(state)
			assert(copy.s.sight==s.sight and V.light(copy.s,hill)==light)
			state.sight[hill]=s.tick+1
			assert(not V.valid(state))
		sim.advance()
	assert(is_equal_approx(last,.38))
	print("PASS separate island vision, hidden ground, fog return after recall, overlapping sources, reload and playtest override")
	quit()
