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
	# The kiln cannot make enough to fill a two-batch buffer everywhere.
	# Replenish by one unit at a time and let the workers actually carry it.
	for round_no in 2:
		for cell in cells:
			hall.stock.coal = 1
			town.dispatch()
			assert(town.incoming(cell,"coal")==1,str([cell,town.s.freight]))
			var save := {"version":Disk.VERSION,"state":town.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
			assert(disk.valid(save))
			copy.restore(save.state.duplicate(true))
			for invalid in [false,"next",{5:cell},{2:-1},{2:"lost"}]:
				save.state.turns = invalid
				assert(not disk.valid(save))
			for i in 500:
				town.advance()
				copy.advance()
				if not town.incoming(cell,"coal"): break
			assert(town.s==copy.s and town.amount(cell,"coal")==round_no+1)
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
	assert(town.incoming(cells.front(),"coal")==1)
	print("PASS scarce charcoal rotates through five trades twice, load resumes in order and priority stays first")
	quit()
