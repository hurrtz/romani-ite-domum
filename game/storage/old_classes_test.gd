extends SceneTree

const Old=preload("old_classes.gd")
const Town=preload("../core/voyage.gd")
const Disk=preload("saves.gd")
const Shift=preload("../tests/shift.gd")
const G=Town.G

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var site:=Shift.fit(sim,"barracks",1)
	var s:=sim.s
	var b:Dictionary=s.sites[site]
	var instructor:int=b.crew.front()
	var trainee:Dictionary=s.people[b.crew.back()]
	trainee.trade="Guard"
	trainee.role="Guard"
	trainee.tool="shield"
	trainee.seat=2
	var id:int=sim.Hiring.new(s).all.front()
	var leader:Dictionary=s.people[id]
	leader.trade="Drill leader"
	leader.tool="shield"
	leader.duty="shop"
	leader.kind="barracks"
	leader.phase="ready"
	leader.site=site
	leader.role=leader.trade
	leader.seat=1
	b.crew.insert(1,id)
	b.present=7
	b.progress=10.
	assert(Old.upgrade(s))
	assert(b.crew==[instructor,trainee.id] and b.present==3 and b.progress==10.)
	assert(leader.phase=="back" and leader.path.back()==G.HOME and leader.return_hall==G.HOME and leader.trade=="Shield maker")
	assert(Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}))
	assert(Shift.until(sim,func():return b.output==1))
	assert(s.guards.back().resident==trainee.id and b.crew==[instructor])
	assert(Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}))
	print("PASS original three-person class keeps progress, releases the extra leader and graduates once")
	quit()
