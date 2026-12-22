extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Fields = preload("fields.gd")
const Trails = preload("trails.gd")
const Shift = preload("../tests/shift.gd")
const Saves = preload("../storage/saves.gd")

func envelope(s: Dictionary) -> Dictionary:
	return {"version":Saves.VERSION,"center":Vector2.ZERO,"zoom":1.0,"state":s.duplicate(true)}

func _init() -> void:
	# Settlers II growth: 3 x (1,100 + 16) GF, ripe for 3,000-3,999 GF.
	assert(Fields.GROW==3348 and Trails.ticks(Fields.GROW)==558)
	var sim := Sim.new()
	sim.begin(144,"village")
	var s: Dictionary = sim.s
	var disk := Saves.new()
	var farm := -1
	for cell in G.near(G.HOME,7):
		if sim.can_build(cell,"farm")=="" and Fields.choose(sim,cell).size()>0:
			var room:=0
			for n in Trails.rings(cell,2)[1]+Trails.rings(cell,2)[2]:
				if Fields.sowable(sim,n):room+=1
			if room>=4:
				farm=cell
				break
	assert(farm>=0)
	assert(sim.build(farm,"farm")=="")
	var b: Dictionary = s.sites[farm]
	# Fields of this farm only; the village may have farms of its own.
	var mine:=func() -> Array:
		return s.fields.keys().filter(func(c):return G.hops(farm,c)<=Trails.REACH.farm)
	assert(Shift.until(sim,func():return b.ready and sim.Assignments.ready(b),2400))
	# The farmer sows within two edges, never beside a building or another
	# field and not on a road.
	assert(Shift.until(sim,func():return not mine.call().is_empty(),1200))
	var field:int=mine.call()[0]
	assert(G.hops(farm,field)<=Trails.REACH.farm and s.land[field]=="field")
	assert(not s.roads.has(field))
	for d in G.FAN:assert(not s.sites.has(field+d))
	assert(disk.valid(envelope(s)))
	# A field takes the point like granite: no building, no road, no walk.
	assert(sim.can_build(field,"well",false)!="")
	assert(not Trails.passable(s,field))
	assert(not sim.open_land.has(field))
	# Sowing earns nothing; a ripe field is harvested before any sowing.
	assert(b.output==0)
	assert(Shift.until(sim,func():return mine.call().size()>=2,1200))
	var first:int=mine.call()[0]
	assert(not Fields.ripe(s,first))
	s.fields[first]=s.tick-Fields.ripens(s)
	assert(Fields.ripe(s,first) and Fields.size(s,first)==3)
	var made:int=b.output
	assert(Shift.until(sim,func():return b.has("farming") and b.farming.trail.back()==first or not s.fields.has(first),900))
	assert(Shift.until(sim,func():return b.output>made,900))
	assert(b.output==made+1 and not s.fields.has(first) and s.land[first]=="")
	# One sheaf a harvest, through the ordinary stock.
	assert(s.made.get("grain",0)>=1)
	# Unharvested ripe grain withers away and frees the point.
	b.paused=true
	var other:int=-1
	for cell in mine.call():
		if not s.sites.values().any(func(x):return x.get("farming",{}).get("trail",[-1]).back()==cell):other=cell
	assert(other>=0)
	s.fields[other]=s.tick-Trails.ticks(Fields.GROW+Fields.RIPE+1000+Fields.WITHER)-1
	assert(Fields.growth(s,other)>=2.)
	sim.advance()
	assert(not s.fields.has(other) and s.land[other]=="" and sim.open_land.has(other))
	var record:=envelope(s)
	assert(disk.valid(record))
	record.state.land[G.HOME+2]="field"
	assert(not disk.valid(record))
	b.paused=false
	# A farm boxed in on all sides says so, also between two trips.
	var boxed:Dictionary=s.duplicate(true)
	var town:=Sim.new()
	town.restore(boxed)
	var idle:Dictionary=town.s.sites[farm]
	idle.erase("farming")
	idle.erase("errand")
	for ring in Trails.rings(farm,Trails.REACH.farm):
		for p in ring:
			town.s.get("fields",{}).erase(p)
			if town.s.land.get(p) in ["","field"]:town.s.land[p]="tree"
	idle.rest_until=town.s.tick+50
	assert(Fields.room(town,farm)==0 and town.status(farm)=="No room for fields within two points",town.status(farm))
	# Retiring the farm leaves its fields to wither.
	assert(sim.retire(farm)=="")
	assert(not s.sites.has(farm) or not s.sites[farm].has("farming"))
	print("PASS grain fields sown within two, block like granite, ripen in 3348 GF, harvest one sheaf, wither and free the point")
	quit()
