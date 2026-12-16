extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")

func _init() -> void:
	var town := Sim.new()
	town.begin(144,"village")
	var saw := G.at(-2,2)
	var mill := G.at(0,3)
	var oven := G.at(0,2)
	assert(town.build(saw,"saw") == "")
	assert(town.build(mill,"mill") == "")
	assert(town.build(oven,"oven") == "")
	var report := town.stock_report("board")
	assert(report.producer == "saw" and report.workshops == [saw])
	assert(report.free == 15 and report.held == 0)
	assert(report.requests == [{"cell":mill,"missing":3,"incoming":0},{"cell":oven,"missing":2,"incoming":0}])
	town.s.sites[mill].paused = true
	assert(town.stock_report("board").requests.size() == 1)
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
			assert(r.producer in r.producers and town.Book.makes(r.producer,good))
			for kind in r.producers:
				assert(town.Book.products(kind).get(good,0)>0)
			assert(r.free+r.booked+r.moving+r.held == all[good])
			var trips := 0
			for p in town.s.freight.values():
				if p.good == good:
					trips += 1
			assert(trips == r.booked+r.moving)
			for key in ["free","booked","moving","held"]:
				assert(r[key] >= 0)
				if r[key] > 0:
					observed[key] = true
			for order in r.requests:
				assert(town.missing(order.cell,true).get(good,0) == order.missing)
	assert(observed.size() == 4)
	print("PASS stock allocation, active requirements and reconciliation with carrier trips")
	quit()
