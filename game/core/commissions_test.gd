extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Book = Sim.Book
const Disk = preload("../storage/saves.gd")

func valid(s: Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"shore")
	var cell := G.at(-2,2)
	# A road must start at a flag: lead it west from the Hall's flag.
	assert(sim.pave(G.at(0,1),G.at(-2,1))=="")
	sim.put(cell,"factor",true)
	sim.reindex()
	assert(sim.s.markers.has(cell+sim.s.sites[cell].facing))
	var s := sim.s
	var b: Dictionary = s.sites[cell]
	# Measure only commissioned lots, without household food orders.
	s.sites[sim.of_kind("terrace")].paused=true
	assert(sim.commission(cell,Book.COMMISSIONS.size(),false)!="")
	assert(sim.commission(G.HOME,0,true)!="")
	assert(b.order==-1 and sim.needs(b).is_empty())
	for index in Book.COMMISSIONS.size():
		var order: Dictionary = Book.COMMISSIONS[index]
		var target:String=order.bring.keys().front()
		assert(target in Book.GOODS and target not in order.cargo)
		s.sites[G.HOME].stock = order.cargo.duplicate()
		assert(sim.commission(cell,index,false)=="")
		for i in 2450:
			sim.advance()
			if b.order<0:break
		assert(b.output==index+1 and sim.amount(cell,target)==order.bring[target])
		assert(b.order<0 and valid(s) and s.commissions[index]==1)
		var total:=sim.total_stock()
		assert(total[target]==order.bring[target])
		total.erase(target)
		assert(total.values().all(func(n):return n==0))
		assert(preload("../tests/shift.gd").until(sim,func():return sim.amount(G.HOME,target)==order.bring[target]))
		assert(s.contracts==0 and s.orders==0)
	# Cancelling a shipment of furnishings queues a return to the Hall.
	# Immediately switching back must not consume any reserved furniture.
	b.stock = Book.COMMISSIONS[0].cargo.duplicate()
	assert(sim.commission(cell,0,true)=="")
	assert(preload("../tests/shift.gd").until(sim,func():return b.progress>0))
	assert(b.progress>0)
	assert(sim.commission(cell,1,true)=="" and b.progress==0)
	sim.dispatch()
	assert(sim.stock_report("furniture").booked==3)
	assert(sim.commission(cell,0,true)=="")
	assert(sim.missing(cell)==Book.COMMISSIONS[0].cargo)
	for i in 2000:
		sim.advance()
		if b.progress>2: break
	assert(b.progress>2 and b.repeat)
	assert(sim.commission(cell,0,false)=="" and b.progress>2)
	var copy := Sim.new()
	copy.restore(s.duplicate(true))
	for i in 220:
		sim.advance()
		copy.advance()
	assert(copy.s==s and valid(s))
	assert(b.output==7 and b.order==-1 and s.commissions[0]==2)
	assert(sim.commission(cell,4,true)=="")
	# A previous order may still have iron on its waybill.
	b.stock.fittings=4
	b.stock.furniture=2
	for i in 900: sim.advance()
	assert(sim.total_stock().iron==Book.COMMISSIONS[0].bring.iron)
	assert(b.order==4 and b.output==9 and s.commissions[4]==3)
	assert(sim.commission(cell,-1,true)=="" and b.order==-1 and not b.repeat)
	assert(valid(s))
	s.commissions[0] = -1
	assert(not valid(s))
	print("PASS six voluntary orders, margins, cancellation, repeat, return reservations, payment and replay")
	quit()
