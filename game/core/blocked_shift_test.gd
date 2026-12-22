extends SceneTree

const Town=preload("voyage.gd")
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

# Settlers II: a full local rack stops the furnace but keeps its crew and
# their tools; a worker leaves only when the building is given up.
func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village",2)
	var s:Dictionary=sim.s
	for b in s.sites.values():b.paused=true
	var site:=Shift.fit(sim,"foundry",1)
	var shop:Dictionary=s.sites[site]
	s.equipment.bellows=0
	var operator:Dictionary=s.people[shop.crew[1]]
	assert(operator.tool=="bellows")
	sim.work(site)
	var progress:float=shop.progress
	assert(progress>0)
	s.sites[Town.G.HOME].stock.iron=500
	sim.Assignments.hire(sim,sim.Hiring.new(s))
	assert(sim.producing(site) and shop.crew[1]==operator.id)
	shop.stock.iron=sim.LOCAL_LIMIT
	var inputs:Dictionary=shop.stock.duplicate()
	assert(sim.rack_full(site)=="iron" and not sim.producing(site))
	sim.Assignments.hire(sim,sim.Hiring.new(s))
	for i in 60:Shift.step(sim)
	assert(shop.crew[1]==operator.id and operator.tool=="bellows" and operator.site==site)
	assert(sim.Residents.unclaimed(s,"bellows")==0)
	assert(shop.progress==progress and shop.stock==inputs)
	# A second bench needs bellows of its own: a helper takes a new pair
	# from the Hall's stock.
	s.equipment.bellows=1
	var next:=Shift.fit(sim,"fitter",1)
	var fitter:Dictionary=s.sites[next]
	var other:Dictionary=s.people[fitter.crew[1]]
	assert(other.tool=="bellows" and other.id!=operator.id and s.equipment.bellows==0)
	for i in 300:
		Shift.step(sim)
		sim.carry_out(next)
		sim.work(next)
		if fitter.output==3:break
	assert(fitter.output==3)
	# The furnace's next batch starts only once all its iron lies at the flag.
	shop.stock.iron=0
	inputs.iron=0
	assert(not sim.rack_full(site) and shop.crew[1]==operator.id)
	assert(shop.progress==progress and shop.stock==inputs)
	sim.work(site)
	assert(shop.progress>progress)
	assert(Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}))
	print("PASS a full local rack stops the furnace without releasing its bellows, a second bench takes new ones and the furnace resumes its batch")
	quit()
