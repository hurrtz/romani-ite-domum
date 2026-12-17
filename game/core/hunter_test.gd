extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Hunter = Sim.Hunter
const Disk = preload("../storage/saves.gd")
var disk := Disk.new()

func record(town) -> Dictionary:
	return {"version":disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.0}

func _init() -> void:
	var cell := G.at(-2,2)
	var sim := Sim.new()
	sim.begin(144,"village")
	assert(sim.build(cell,"hunter")=="")
	assert(sim.build(G.at(2,2),"well")=="")
	assert(sim.build(G.at(2,0),"tanner")=="")
	var b: Dictionary = sim.s.sites[cell]
	var phases := {}
	var returners := {}
	var both := {}
	var deliveries := {}
	var served := 0
	var last := 0
	for i in 6400:
		sim.advance()
		if b.has("hunt"):
			var id: int = b.hunt.animal
			var a: Dictionary = sim.s.wildlife[id]
			assert(a.hunter==cell and b.hunt.trail.back()==a.cell)
			var stage:=Hunter.phase(b.hunt,b.progress)
			if not phases.has(stage):
				phases[stage] = true
				assert(disk.valid(record(sim)))
				var copy := Sim.new()
				copy.restore(bytes_to_var(var_to_bytes(sim.s)))
				var other := Sim.new()
				other.restore(sim.s.duplicate(true))
				for tick in 184:
					other.advance()
					copy.advance()
				assert(other.s==copy.s)
				if stage==Hunter.Phase.TRACK:
					b.paused=true
					var previous: float = b.progress
					var animal:=a.duplicate(true)
					for tick in 120:
						sim.advance()
					assert(b.progress==previous and a==animal and disk.valid(record(sim)))
					b.paused=false
			if stage==Hunter.Phase.STORE:
				assert(b.output==last,"Paid before at flag")
				both[a.kind==sim.Wildlife.HARE]=true
		elif b.output!=last:
			var id := -1
			for n in sim.s.wildlife.size():
				var a: Dictionary = sim.s.wildlife[n]
				if a.has("return_at") and a.return_at-sim.s.tick in [380,620]:
					id = n
					var hare: bool = a.kind==sim.Wildlife.HARE
					assert(b.output-last==(1 if hare else 2))
					if not returners.has(id):returners[id]=a.return_at
			assert(id>=0 and sim.s.made.meat==b.output)
			last=b.output
		for trip in sim.s.freight.values():
			if trip.good in ["meat","hide"]:
				deliveries[sim.s.sites[trip.to].kind]=true
		if i%50==0:
			var stock:=sim.total_stock()
			served=last-stock.meat
			assert(sim.s.made.get("hide",0)==stock.hide+sim.s.made.get("leather",0)/2)
			# Direct household deliveries can absorb the entire catch before
			# the first surplus shipment to storage on a slower hill road.
			if i>=3100 and deliveries.has_all(["hall","house","tanner"]) and both.size()==2 and served>=2 and sim.s.made.get("leather",0)>=8 and returners.size()<sim.s.made.hide:break
	assert(phases.size()==6 and both.size()==2)
	assert(served>=2 and sim.s.made.leather>=8)
	assert(deliveries.has_all(["hall","house","tanner"]))
	assert(returners.size()<sim.s.made.hide)
	assert(sim.of_kind("ranch")==-1)
	assert(sim.stock_report("hide","hunter").workshops==[cell])
	print("In %.1f s the hunter delivered %d cuts and %d hides, %d suppers and %d leather" % [sim.s.tick*.1,last,sim.s.made.hide,served,sim.s.made.leather])
	check_competition()
	print("PASS wildlife claim, exact reload in six hunting stages, steady supply, supper, tanning and release")
	quit()

func check_competition() -> void:
	var sim:=Sim.new()
	sim.begin(144,"village")
	var one:=G.at(-2,2)
	var two:=G.at(0,2)
	for cell in [one,two]:
		sim.put(cell,"hunter",true)
	sim.reindex()
	var left: Dictionary = sim.s.sites[one]
	var right: Dictionary = sim.s.sites[two]
	# A second hunter needs a second bow.
	sim.s.sites[G.HOME].stock.tools=1
	assert(sim.Residents.fit(sim,"bow")=="")
	assert(preload("../tests/shift.gd").until(sim,func():return left.has("hunt") and right.has("hunt"),350))
	assert(left.has("hunt") and right.has("hunt") and left.hunt.animal!=right.hunt.animal)
	var bad:=record(sim).duplicate(true)
	bad.state.sites[one].hunt.animal=right.hunt.animal
	assert(not disk.valid(bad))
	bad=record(sim).duplicate(true)
	bad.state.wildlife[left.hunt.animal].erase("hunter")
	assert(not disk.valid(bad))
	var quarry: Dictionary = sim.s.wildlife[left.hunt.animal]
	assert(sim.retire(one)=="")
	assert(not quarry.has("hunter") and not quarry.has("return_at") and sim.total_stock().meat==0)
	assert(preload("../tests/shift.gd").until(sim,func():return Hunter.phase(right.hunt,right.progress)>=Hunter.Phase.HOME,350))
	assert(sim.retire(two)=="")
	assert(sim.s.made.hide==1 and sim.total_stock().hide==1 and disk.valid(record(sim)))
	for tick in 720:
		sim.advance()
	assert(sim.amount(G.HOME,"hide")==1 and not sim.s.wildlife.any(func(a):return a.has("return_at")))
	assert(sim.of_kind("hunter")==-1 and disk.valid(record(sim)))
