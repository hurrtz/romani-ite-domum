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
	var old:=record(s,10)
	assert(disk.migrate(old) and old.version==Disk.VERSION and s.equipment==tools)
	assert(not idle.tool and not water.tool and lead.tool=="saw")
	assert(disk.migrate(old) and s.equipment==tools)
	# Outbound specialists could start at home in version ten. Cancel
	# both before and after the first flag with no shift in position.
	for i in [0.,.75,1.,1.25,2.4]:
		var town:=Town.new()
		town.restore(s.duplicate(true))
		var p:Dictionary=town.s.people[lead.id]
		p.phase="out"
		p.path=town.route(p.home,saw)
		p.position=i
		town.s.sites[saw].present&=~1
		var point:=G.point(p.path,i)
		assert(disk.migrate(record(town.s,10)))
		Town.Assignments.release(town,town.s.sites[saw])
		assert(p.path.back()==G.HOME and p.return_hall==G.HOME)
		assert(point.distance_to(G.point(p.path,p.position))<.001)
		assert(disk.valid(record(town.s)))
		for wrong in [p.home,false,"home",-1]:
			var bad:=town.s.duplicate(true)
			bad.people[p.id].return_hall=wrong
			assert(not disk.valid(record(bad)))
		for step in 300:
			if p.phase=="idle":break
			Shift.step(town)
			if not p.tool and p.phase=="back" and p.since>town.s.tick:
				assert(disk.valid(record(town.s)))
		assert(p.phase=="idle" and not p.tool and town.s.equipment.saw==tools.saw+1)
		assert(disk.valid(record(town.s)))
	print("PASS former idle and borrowed tools checked in once, five recalls from old home routes and valid counter and home legs")
	quit()
