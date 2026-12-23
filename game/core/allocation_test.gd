extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")

func _init() -> void:
	var town := Sim.new()
	town.begin(144,"shore")
	Modest.shrink(town,true)
	# The shore street already runs east of the Hall. Extend it west with
	# flags two edges apart; no two of the five trades touch.
	assert(town.pave(G.at(0,1),G.at(-4,1))=="")
	assert(town.add_flag(G.at(-2,1))=="")
	var cells := []
	for row in [[-3,0,"foundry"],[-2,2,"mint"],[0,2,"potter"],[2,0,"glassworks"],[-5,0,"fitter"]]:
		var cell := G.at(row[0],row[1])
		cells.append(cell)
		town.put(cell,row[2],true)
		assert(town.s.markers.has(cell+town.s.sites[cell].facing))
	town.reindex()
	var disk := Disk.new()
	var copy := Sim.new()
	var hall: Dictionary = town.s.sites[G.HOME]
	# The kiln cannot make enough to fill six places everywhere.
	# Replenish by one unit at a time and let the workers actually carry it.
	# The mint has the largest share, then the foundry; all fill in the end.
	var served := []
	for round_no in 30:
		hall.stock.coal = 1
		town.dispatch()
		var cell: int = town.s.freight.values().back().to
		served.append(town.s.sites[cell].kind)
		assert(town.incoming(cell,"coal")==1,str([cell,town.s.freight]))
		# The first rounds also run from a save; the rest only fill up.
		if round_no>=10:
			for i in 500:
				town.advance()
				if not town.incoming(cell,"coal"):break
			assert(town.incoming(cell,"coal")==0)
			continue
		var save := {"version":Disk.VERSION,"state":town.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
		assert(disk.valid(save))
		copy.restore(save.state.duplicate(true))
		for invalid in [false,"next",{5:cell},{2:-1},{2:"lost"}]:
			save.state.turns = invalid
			assert(not disk.valid(save))
		save.state.erase("turns")
		for invalid in [false,{"coal":3},{"tea":{}},{"coal":{"mint":"all"}}]:
			save.state.shares = invalid
			assert(not disk.valid(save))
		for i in 500:
			town.advance()
			copy.advance()
			if not town.incoming(cell,"coal"): break
		assert(town.s==copy.s and town.incoming(cell,"coal")==0)
	assert(served[0]=="mint" and served[1]=="foundry",str(served))
	for cell in cells: assert(town.amount(cell,"coal")==6)
	# While coal stays short the trades get it in the Settlers II shares.
	town.s.erase("shares")
	var tally := {}
	for round_no in 26:
		for cell in cells: town.s.sites[cell].stock.coal=0
		hall.stock.coal = 1
		town.dispatch()
		var last: int = town.s.freight.keys().back()
		var kind: String = town.s.sites[town.s.freight[last].to].kind
		tally[kind] = tally.get(kind,0)+1
		town.s.freight.erase(last)
	assert(tally=={"mint":10,"foundry":7,"potter":3,"glassworks":3,"fitter":3},str(tally))
	hall.stock.coal = 0
	# A high-priority order still outranks ordinary service even if it is
	# at the end of the current list. Removing priority resumes the queue.
	for cell in cells: town.s.sites[cell].stock.coal=0
	town.s.sites[cells.back()].priority=true
	hall.stock.coal+=1
	town.dispatch()
	assert(town.incoming(cells.back(),"coal")==1)
	town.s.sites[cells.back()].priority=false
	hall.stock.coal+=1
	town.dispatch()
	assert(town.s.freight.values().back().to!=cells.back())
	# Trades of our own take turns as well, or the nearest of two empty
	# workshops would get every hide.
	town.s.sites[cells.back()].priority=false
	var sewing := []
	for row in [[-5,2,"saddler"],[3,2,"cordwainer"]]:
		var cell := G.at(row[0],row[1])
		if town.can_build(cell,row[2],false)!="":
			cell = -1
			for plot in G.near(G.HOME,9.0):
				if town.can_build(plot,row[2],false)=="" and town.spur(plot):
					cell = plot
					break
		assert(cell>=0 and town.build(cell,row[2],true)=="")
		town.s.sites[cell].ready=true
		sewing.append(cell)
	town.reindex()
	assert(sewing.all(func(cell):return town.connected(cell)))
	town.s.erase("shares")
	var bolts := {}
	for round_no in 8:
		for cell in sewing:town.s.sites[cell].stock.leather=0
		var before: Dictionary = town.s.duplicate(true)
		var next: int = town.client_for(town.front(G.HOME),"leather")
		assert(next in sewing and town.s==before,"Looking for a buyer must not use up a turn")
		hall.stock.leather=1
		town.dispatch()
		var last: int = town.s.freight.keys().filter(func(key):return town.s.freight[key].good=="leather").back()
		assert(town.s.freight[last].to==next)
		bolts[next] = bolts.get(next,0)+1
		town.s.freight.erase(last)
		hall.stock.leather=0
	assert(bolts=={sewing[0]:4,sewing[1]:4},str(bolts))
	print("PASS scarce charcoal is shared by the Settlers II weights, everybody fills up in the end and priority stays first")
	quit()
