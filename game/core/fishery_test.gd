extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Fishery = preload("fishery.gd")
const Trails = preload("trails.gd")
const Shift = preload("../tests/shift.gd")
const Saves = preload("../storage/saves.gd")
const Lots = preload("building_sites.gd")

func envelope(s: Dictionary) -> Dictionary:
	return {"version":Saves.VERSION,"center":Vector2.ZERO,"zoom":1.0,"state":s.duplicate(true)}

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"village")
	var s: Dictionary = sim.s
	var disk := Saves.new()
	# Any hut stands where its size fits: a fishing hut far inland is
	# allowed, it only finds nothing to fish.
	var inland := -1
	var coast := -1
	for cell in G.near(G.HOME,9):
		if not s.land.has(cell) or sim.can_build(cell,"pier")!="":continue
		if inland<0 and not Fishery.shore(s,cell,Trails.REACH.pier):inland=cell
		if coast<0 and Fishery.any(s,cell) and Lots.wet_faces(s,cell)==0:coast=cell
	assert(coast>=0)
	if inland>=0:
		assert(not Fishery.any(s,inland))
		assert(sim.can_build(inland,"pier")=="")
		# The trading quay alone needs the shore itself.
		assert(sim.can_build(inland,"wharf")!="")
	s.sites[G.HOME].stock.board=s.sites[G.HOME].stock.get("board",0)+6
	s.equipment.rod=s.equipment.get("rod",0)+1
	assert(sim.build(coast,"pier")=="")
	var b: Dictionary = s.sites[coast]
	assert(Shift.until(sim,func():return b.ready and sim.Assignments.ready(b),2400))
	# He walks to a point within seven edges beside water with fish.
	assert(Shift.until(sim,func():return b.has("fishing"),600))
	var trail:Array=b.fishing.trail
	assert(trail.front()==coast and G.hops(coast,trail.back())<=Trails.REACH.pier)
	assert(G.FAN.any(func(d):return Fishery.fish(s,trail.back()+d)>0))
	assert(disk.valid(envelope(s)))
	# 129 GF of fishing; a full shoal always bites, (40 + 10 x 7)%.
	assert(is_equal_approx(Fishery.times(b.fishing)[1]-Fishery.times(b.fishing)[0],129/60.))
	assert(Shift.until(sim,func():return b.output>=1,900))
	var caught:=0
	for n in s.fish:caught+=Fishery.SHOAL-s.fish[n]
	assert(caught>=b.output)
	# Fish runs out: with every reachable shoal empty the fisher rests
	# and brings nothing.
	assert(Shift.until(sim,func():return b.has("fishing") and not b.fishing.cast,900))
	var spot:int=b.fishing.trail.back()
	assert(sim.status(coast)==Fishery.LABELS[Fishery.Phase.LEAVE] and Fishery.reachable(sim,coast))
	var last:=-1
	for d in G.FAN:
		if last<0 and Fishery.water(s,spot+d):last=spot+d
	for ring in Trails.rings(coast,Trails.REACH.pier+1):
		for n in ring:
			if Fishery.water(s,n):s.fish[n]=1 if n==last else 0
	# The last fish of all. A bite is a matter of luck, so allow several
	# trips. Then the hut says once that nothing is left (nobUsual.cpp:553).
	sim.notices.clear()
	assert(Shift.until(sim,func():return s.fish[last]==0,40000))
	assert(sim.notices.filter(func(n):return n.text.begins_with("No more fish in range")).size()==1,str(sim.notices))
	assert(not Fishery.any(s,coast) and not Fishery.reachable(sim,coast))
	assert(Shift.until(sim,func():return not b.has("fishing"),900))
	var made:int=b.output
	for i in 600:sim.advance()
	assert(b.output==made and not b.has("fishing"))
	assert(sim.status(coast)=="No fish within seven points")
	assert(sim.notices.filter(func(n):return n.text.begins_with("No more fish in range")).size()<=1)
	assert(disk.valid(envelope(s)))
	var record:=envelope(s)
	record.state.fish[G.HOME]=3
	assert(not disk.valid(record))
	print("PASS fisher anywhere, fishes beside water within seven, 129 GF, catches by shoal size, fish runs out")
	quit()
