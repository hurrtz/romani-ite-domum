extends SceneTree

const Town=preload("../core/voyage.gd")
const Disk=preload("saves.gd")
const Shift=preload("../tests/shift.gd")
const G=Town.G
var disk:=Disk.new()

func record(s:Dictionary,version:=Disk.VERSION) -> Dictionary:
	return {"version":version,"state":s,"center":Vector2.ZERO,"zoom":1.}

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var s:=sim.s
	var well:=Shift.fit(sim,"well",1)
	var saw:=Shift.fit(sim,"saw",1)
	var lead:Dictionary=s.people[s.sites[saw].crew.front()]
	var idle:Dictionary=s.people[sim.Hiring.new(s).all.front()]
	var water:Dictionary=s.people[s.sites[well].crew.front()]
	var tools:Dictionary=s.equipment.duplicate()
	for p in [idle,water]:
		p.trade="Stonecutter"
		p.tool="pick"
		s.equipment.pick-=1
	assert(not disk.valid(record(s)))
	for p in [idle,water]:
		p.tool=""
		p.trade=""
		s.equipment.pick+=1
	assert(disk.valid(record(s)) and s.equipment==tools)
	# Recall an outbound specialist at either side of the home flag.
	for i in [0.,.75,1.,1.25,2.4]:
		var town:=Town.new()
		town.restore(s.duplicate(true))
		var p:Dictionary=town.s.people[lead.id]
		p.phase="out"
		p.path=town.route(p.home,saw)
		p.position=i
		town.s.sites[saw].present&=~1
		var point:=G.point(p.path,i)
		Town.Assignments.release(town,town.s.sites[saw])
		# He lives in the Hall: within its first edge he is home at once.
		if p.phase=="idle":
			assert(i<1. and p.tool=="saw" and p.trade=="Sawyer" and disk.valid(record(town.s)))
			continue
		assert(p.path.back()==G.HOME and p.return_hall==G.HOME)
		assert(point.distance_to(G.point(p.path,p.position))<.001)
		assert(disk.valid(record(town.s)))
		for wrong in [saw,false,"home",-1]:
			var bad:=town.s.duplicate(true)
			bad.people[p.id].return_hall=wrong
			assert(not disk.valid(record(bad)))
		for step in 300:
			if p.phase=="idle":break
			Shift.step(town)
			if p.phase=="back" and p.since>town.s.tick:
				assert(disk.valid(record(town.s)))
		# Settlers II: the saw is used up; the sawyer keeps it in the Hall.
		assert(p.phase=="idle" and p.tool=="saw" and p.trade=="Sawyer" and town.s.equipment.saw==tools.saw)
		assert(disk.valid(record(town.s)))
	print("PASS invalid idle tools rejected, five recalls from home routes and valid counter and home legs")
	quit()
