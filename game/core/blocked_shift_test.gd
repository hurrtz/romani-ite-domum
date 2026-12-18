extends SceneTree

const Town=preload("voyage.gd")
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

# Another supplier can fill the reserve after the furnace has started.
# The idle furnace must not keep the only bellows away from the ironmonger.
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
	var inputs:Dictionary=shop.stock.duplicate()
	var store:Dictionary=s.sites[Town.G.HOME].stock
	store.iron=sim.reserve("iron")
	assert(sim.full_store(site)=="iron" and not sim.producing(site))
	sim.Assignments.hire(sim,sim.Hiring.new(s))
	assert(not shop.has("crew") and operator.phase=="back" and operator.has("return_hall"))
	assert(sim.Residents.unclaimed(s,"bellows")==0)
	for i in 500:
		Shift.step(sim)
		if operator.phase=="idle":break
	assert(sim.Residents.unclaimed(s,"bellows")==1)
	assert(shop.progress==progress and shop.stock==inputs)
	var next:=Shift.fit(sim,"fitter",1)
	var fitter:Dictionary=s.sites[next]
	assert(s.people[fitter.crew[1]].tool=="bellows")
	for i in 300:
		sim.work(next)
		if fitter.output:break
	assert(fitter.output==3)
	sim.Assignments.release(sim,fitter,true)
	store.iron-=1
	assert(sim.Assignments.needed(sim,site,shop))
	Shift.staff(sim,site)
	assert(shop.progress==progress and shop.stock==inputs)
	sim.work(site)
	assert(shop.progress>progress)
	assert(Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}))
	print("PASS full reserve releases the shared bellows via the Hall and the original furnace resumes its batch")
	quit()
