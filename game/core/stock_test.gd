extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Shift = preload("../tests/shift.gd")
const Modest = preload("../tests/modest.gd")

# The nearest plot that takes this building under the Settlers II rules.
func legal(town,kind:String) -> int:
	for plot in G.near(G.HOME,7.5):
		if town.can_build(plot,kind)!="":continue
		# A farm needs free meadow within two points for its fields.
		if kind=="farm" and town.Fields.choose(town,plot).is_empty():continue
		return plot
	assert(false,"No plot for "+kind)
	return -1

func busy_hall() -> void:
	var town := Sim.new()
	town.begin(144,"village")
	Modest.shrink(town)
	var s := town.s
	var store: Dictionary = s.sites[G.HOME].stock
	var lodge: Dictionary = s.sites[town.of_kind("lodge")]
	var farm: Dictionary = s.sites[town.of_kind("farm")]
	var other := legal(town,"farm")
	assert(town.build(other,"farm")=="")
	var second: Dictionary = s.sites[other]
	# Three rhythms seldom meet: wait for the farmers, with the woodcutter in
	# service. The trees they fell are watched below.
	assert(Shift.until(town,func():return second.ready and second.progress>0 and farm.progress>0 and lodge.get("crew",[]).size()==1))
	var farmers := [farm.crew[0],second.crew[0]]
	var cutter: int = lodge.crew[0]
	var timber: int = lodge.output
	# Deliveries to an already busy Hall must not interrupt either farm
	# or call a woodcutter back from a tree.
	store.grain=100
	store.log=100
	# Settlers II grain grows for 3348 GF after sowing, so both farmers
	# are watched until they have fields in the ground.
	for tick in 1200:
		town.advance()
		assert(farm.get("crew",[])==[farmers[0]] and second.get("crew",[])==[farmers[1]])
		assert(lodge.get("crew",[])==[cutter])
		if town.Fields.count(town,town.of_kind("farm"))>0 and town.Fields.count(town,other)>0 and lodge.output>timber and store.log>100:
			return
	assert(false,"Expected fresh timber and both farms to sow for a well supplied Hall")

func _init() -> void:
	busy_hall()
	var town := Sim.new()
	town.begin(144,"village")
	Modest.shrink(town)
	var saw := legal(town,"saw")
	assert(town.build(saw,"saw") == "")
	var mill := legal(town,"mill")
	assert(town.build(mill,"mill") == "")
	var oven := legal(town,"oven")
	assert(town.build(oven,"oven") == "")
	var report := town.stock_report("board")
	assert(report.producer == "saw" and report.workshops == [saw])
	assert(report.free == 55 and report.held == 0)
	assert(report.requests == [saw,mill,oven].map(func(cell):return {"cell":cell,"missing":2,"incoming":0}))
	town.s.sites[mill].paused = true
	assert(town.stock_report("board").requests.size() == 2)
	town.s.sites[mill].paused = false
	var observed := {}
	for i in 550:
		town.advance()
		if i == 380:
			assert(town.retire(mill) == "")
			assert(town.stock_report("flour").workshops.is_empty())
		var all := town.total_stock()
		for good in town.Book.GOODS:
			var r := town.stock_report(good)
			if good=="boat":assert(r.producers.is_empty() and r.producer=="")
			else:assert(r.producer in r.producers and town.Book.makes(r.producer,good))
			for kind in r.producers:
				assert(town.Book.products(kind).get(good,0)>0)
			assert(r.free+r.booked+r.moving+r.held == all[good])
			var trips := 0
			for p in town.s.freight.values():
				if p.good == good:
					trips += 1
			var recovered:int=town.s.get("salvage",{}).get("goods",{}).get(good,0)
			for p in town.s.people.values()+town.s.mules:recovered+=p.get("rescued",[]).count(good)
			assert(trips+recovered == r.booked+r.moving)
			for key in ["free","booked","moving","held"]:
				assert(r[key] >= 0)
				if r[key] > 0:
					observed[key] = true
			for order in r.requests:
				assert(town.missing(order.cell,true).get(good,0) == order.missing)
	assert(observed.size() == 4)
	print("PASS stock allocation, active requirements and reconciliation with carrier trips")
	quit()
