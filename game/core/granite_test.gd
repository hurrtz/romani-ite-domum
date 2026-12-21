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
	sim.begin(144,"village")
	var s:Dictionary=sim.s
	var q:=sim.of_kind("quarry")
	var b:Dictionary=s.sites[q]
	var disk:=Disk.new()
	# Honour the two initial waybills before taking over a single
	# workbench. Removing stock reserved for the Hall would be invalid.
	assert(Shift.until(sim,func():return sim.available(q,"stone")==sim.amount(q,"stone")))
	Shift.staff(sim,q)
	if b.progress>0.:b.progress=0.
	# Leave a second face two steps away to test the longer haul.
	s.land[G.at(-1,-4)]=""
	s.land[G.at(1,-4)]=""
	s.land[G.at(-1,-5)]="rock"
	sim.refresh_land()
	var face:int=Granite.path(sim,q).back()
	var supply:=Granite.capacity(s,face)
	assert(supply>=32 and supply<=40)
	var seen:={}
	for i in supply:
		# Empty the rack between shifts. The timed work, tool and stone
		# balance inside each shift use the ordinary production path.
		b.stock.stone=0
		seen[Granite.stage(s,face)]=true
		sim.work(q)
		assert(b.cutting.trail.back()==face and sim.field_trips()[q]==b.cutting.trail)
		var shift:Dictionary=b.cutting
		for fraction in [0.,Granite.LEAVE,.15,Granite.CUT,.32,Granite.HAUL,.67,Granite.YARD,.99,1.]:
			assert(is_equal_approx(Granite.phase(shift,Granite.moment(shift,fraction)),fraction))
		assert(Granite.left(s,face)==supply-i)
		for j in 340:
			if not b.has("cutting"):break
			assert(b.stock.stone==0 and Granite.left(s,face)==supply-i)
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
		assert(b.stock.stone==1 and not b.has("cutting") and b.output==i+1)
		assert(Granite.left(s,face)==supply-i-1)
	assert(seen.size()==7 and s.land[face]=="" and sim.open_land.has(face))
	assert(s.made.stone==supply and not s.rock_left.has(face) and disk.valid(envelope(s)))
	sim.work(q)
	assert(b.cutting.trail.back()!=face and b.cutting.trail.size()>=3)
	var second:int=b.cutting.trail.back()
	assert(sim.work_seconds(b)>Granite.SECONDS)
	# Two neighbouring cutters cannot promise the last block twice.
	# Every point of a quarry trail now touches the quarry or the granite,
	# which leaves only a flag; the open trip still reserves the whole walk.
	var walk:Array=b.cutting.trail
	assert(sim.field_trips()[q]==walk and walk.slice(1,-1).all(func(c):return sim.can_build(c,"well",false)!=""),str(walk.map(func(c):return [G.offset(c),sim.can_build(c,"well",false)])))
	var other:=G.at(-1,-2)
	for cell in G.near(other,Granite.Trails.RADIUS)+G.near(q,Granite.Trails.RADIUS):
		if s.land.get(cell)=="rock" and cell!=second:s.land[cell]=""
	s.rock_left[second]=1
	sim.refresh_land()
	assert(sim.build(other,"quarry")=="")
	s.sites[other].ready=true
	sim.reindex()
	assert(sim.gathering_routes(other,"quarry") and not Granite.begin(sim,other))
	assert(not sim.Assignments.needed(sim,other,s.sites[other]))
	for i in 360:
		sim.work(q)
		if not b.has("cutting"):break
	assert(s.made.stone==supply+1 and s.land[second]=="")
	assert(not Granite.begin(sim,other) and not sim.producing(q))
	assert(sim.status(other)=="No reachable granite left")
	assert(sim.build(second,"house",false)=="")
	# Opening new stonecutters never needs stone, even after exhaustion.
	assert(not Town.Book.COST.quarry.has("stone"))
	print("PASS %d granite blocks, seven faces, exact credit, old clock, competition, exhaustion and building on cleared rock"%supply)
	quit()
