extends SceneTree

const Town=preload("voyage.gd")
const Book=Town.Book
const G=Town.G
const Saves=preload("../storage/saves.gd")

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var hall:Dictionary=sim.s.sites[G.HOME]
	var copy:Dictionary=sim.s.duplicate(true)
	assert(sim.barter("invalid") and sim.s==copy)
	var stall:=G.at(-2,2)
	sim.put(stall,"stall",true)
	sim.reindex()
	var totals:=sim.total_stock()
	var disk:=Saves.new()
	var old:={"version":10,"state":sim.s,"center":Vector2.ZERO,"zoom":1.}
	old.state.shells=932
	old.state.sites[stall].sale.paid=0
	var bad:=old.duplicate(true)
	bad.state.shells=-1
	assert(not disk.migrate(bad))
	assert(disk.migrate(old) and disk.valid(old))
	assert(not old.state.has("shells") and not old.state.sites[stall].sale.has("paid"))
	assert(disk.migrate(old) and sim.total_stock()==totals)
	sim.s.freight.clear()
	for good in Book.GOODS:
		var terms:=Book.offer(good)
		var payment:String=terms.keys().front()
		assert(terms.size()==1 and payment!=good and terms[payment]>=2 and payment in Book.GOODS)
		hall.stock=terms.duplicate()
		sim.request(G.HOME,stall,payment)
		assert(sim.available(G.HOME,payment)==terms[payment]-1)
		assert(sim.barter(good) and hall.stock==terms)
		hall.stock[payment]+=1
		assert(sim.barter(good)=="")
		assert(sim.amount(G.HOME,good)==1 and sim.available(G.HOME,payment)==0 and hall.stock[payment]==1)
		sim.s.freight.clear()
	hall.stock={"stone":sim.PAVING_COST}
	sim.request(G.HOME,stall,"stone")
	assert(sim.upgrade_road(G.at(0,1)).contains("stone") and hall.stock.stone==sim.PAVING_COST)
	for order in Book.ORDERS+Book.COMMISSIONS+Book.CONTRACTS:
		var reward:String=order.bring.keys().front()
		assert(reward in Book.GOODS and reward not in order.cargo and order.bring[reward]>0)
		var count:int=order.bring[reward]
		sim.relics[sim.Landmarks.TRADE]=true
		assert(sim.paying(order).bring[reward]==count+1)
		sim.relics.clear()
		assert(order.bring[reward]==count)
	print("PASS %d Hall offers respect reservations, 14 cargo orders, physical road materials and migration without converting balances"%Book.GOODS.size())
	quit()
