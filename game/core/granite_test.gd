extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Granite=Town.Granite
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

func envelope(s:Dictionary) -> Dictionary:
	return {"version":Disk.VERSION,"state":s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}

func _init() -> void:
	var sim:=Town.new()
	sim.begin(147,"village")
	var s:Dictionary=sim.s
	var q:=sim.of_kind("quarry")
	var b:Dictionary=s.sites[q]
	var disk:=Disk.new()
	# Honour the two initial waybills before taking over a single
	# workbench. Removing stock reserved for the Hall would be invalid.
	assert(Shift.until(sim,func():return sim.available(q,"stone")==sim.amount(q,"stone")))
	Shift.staff(sim,q)
	if b.progress>0.:b.progress=0.
	# One face in the nearest ring with granite and a second farther out,
	# so the random choice among the nearest ring has a single option.
	var face:int=Granite.path(sim,q).back()
	var second:=-1
	for ring in Granite.Trails.rings(q,Granite.Trails.REACH.quarry):
		for cell in ring:
			if s.land.get(cell)!="rock" or cell==face:continue
			# Off the border stones of the Settlers II claim, so the cleared
			# point becomes open land.
			if second<0 and not sim.border.has(cell) and G.hops(q,cell)>G.hops(q,face)+1 and sim.gathering_routes(q,"quarry").any(func(w):return w.back()==cell):
				second=cell
				continue
			s.land[cell]=""
	assert(second>=0)
	sim.refresh_land()
	var supply:=Granite.capacity(s,face)
	assert(supply>=32 and supply<=40)
	var seen:={}
	for i in supply:
		# The last stone goes down at the flag before the next shift. The
		# timed work and the stone balance use the ordinary path.
		while b.has("errand"):sim.advance()
		if i:assert(b.rest_until==s.tick+Granite.Trails.ticks(825))
		assert(b.stock.get("stone",0)==0)
		seen[Granite.stage(s,face)]=true
		b.rest_until=s.tick
		sim.work(q)
		assert(b.cutting.trail.back()==face and sim.field_trips()[q]==b.cutting.trail)
		var shift:Dictionary=b.cutting
		var ends:=Granite.times(shift)
		assert(ends.size()==3 and is_equal_approx(ends[1]-ends[0],129/60.))
		for stage in 3:assert(Granite.phase(shift,ends[stage]-.01)==stage)
		assert(Granite.left(s,face)==supply-i)
		for j in 340:
			if not b.has("cutting"):break
			assert(b.stock.get("stone",0)==0 and Granite.left(s,face)==supply-i)
			if i==1 and j==72:
				var record:=envelope(s)
				assert(disk.valid(record))
				record.state.rock_left[face]=0
				assert(not disk.valid(record))
				record=envelope(s)
				record.state.sites[q].cutting.trail.reverse()
				assert(not disk.valid(record))
				record=envelope(s)
				assert(disk.valid(record) and record.state.sites[q].cutting.trail==b.cutting.trail)
				var old:=Town.new()
				old.restore(record.state)
				assert(old.retire(q)=="")
				assert(Granite.left(old.s,face)==supply-i)
			sim.work(q)
		# Back at the flag with the stone in hand, or just set down.
		assert(not b.has("cutting") and b.has("errand") and b.output==i+1)
		assert(b.errand.step==b.errand.span and b.stock.stone==int(b.errand.good=="stone"))
		assert(Granite.left(s,face)==supply-i-1)
	assert(seen.size()==7 and s.land[face]=="" and sim.open_land.has(face))
	assert(s.made.stone==supply and not s.rock_left.has(face) and disk.valid(envelope(s)))
	# The stonemason carries the last block out to his flag first.
	while b.has("errand"):sim.advance()
	b.rest_until=s.tick
	sim.work(q)
	assert(b.cutting.trail.back()==second and b.cutting.trail.size()>=3)
	# Walk out and back at one pace, 129 GF of work at the rock.
	assert(is_equal_approx(sim.work_seconds(b),Granite.times(b.cutting).back()))
	assert(Granite.times(b.cutting)[0]>=(b.cutting.trail.size()-1)*Granite.Trails.EDGE_SECONDS-.001)
	# The walk stays clear while the worker is out on it.
	var walk:Array=b.cutting.trail
	assert(sim.field_trips()[q]==walk)
	# Two neighbouring cutters cannot promise the last block twice.
	var other:=G.at(-1,-2)
	s.rock_left[second]=1
	sim.refresh_land()
	if sim.can_build(other,"quarry")!="":
		for n in Granite.Trails.rings(q,4)[3]+Granite.Trails.rings(q,4)[2]:
			if sim.can_build(n,"quarry")=="" and Granite.Trails.paths(s,n,"quarry").any(func(w):return w.back()==second):
				other=n
				break
	for ring in Granite.Trails.rings(other,Granite.Trails.REACH.quarry):
		for cell in ring:
			if s.land.get(cell)=="rock" and cell!=second:s.land[cell]=""
	sim.refresh_land()
	assert(sim.build(other,"quarry")=="")
	s.sites[other].ready=true
	s.sites[other].rest_until=s.tick
	sim.reindex()
	assert(sim.gathering_routes(other,"quarry") and not Granite.begin(sim,other))
	# Settlers II: a finished quarry is staffed even without granite in
	# reach; the stonemason then waits inside.
	assert(sim.Assignments.needed(sim,other,s.sites[other]))
	for i in 360:
		sim.work(q)
		if not b.has("cutting"):break
	assert(s.made.stone==supply+1 and s.land[second]=="")
	assert(not Granite.begin(sim,other) and not sim.producing(q))
	assert(sim.status(other)=="No reachable granite left")
	# Both quarries lost their last rock with this one, and say so once.
	var told:Array=sim.notices.filter(func(n):return n.text.begins_with("No more granite in range"))
	assert(told.size()==2,str(sim.notices))
	assert(sim.open_land.has(second))
	# Opening new stonecutters never needs stone, even after exhaustion.
	assert(not Town.Book.COST.quarry.has("stone"))
	print("PASS %d granite blocks, seven faces, exact credit, old clock, competition, exhaustion and building on cleared rock"%supply)
	quit()
