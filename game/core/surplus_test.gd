extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Book = Sim.Book
const Sale = Sim.Surplus
const Disk = preload("../storage/saves.gd")
var town:=Sim.new()
var stall:=G.at(-2,2)
var second:=G.at(0,2)

func valid(s: Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func district() -> Dictionary:
	town.begin(144,"shore")
	assert(town.pave(G.at(0,1),G.at(-2,1))=="")
	town.put(stall,"stall",true)
	town.reindex()
	return town.s.sites[stall]

func orders() -> void:
	var b:=district()
	var s:=town.s
	var mut: String=Sale.list_goods(town,G.HOME,"wool",8)
	assert(mut and Sale.list_goods(town,stall,"unknown",8) and Sale.list_goods(town,stall,"water",-1))
	assert(Sale.list_goods(town,stall,"board",24)=="")
	# A fishing hut needs two planks. Even with the exchange marked first
	# during construction, workshop and building requests take priority.
	b.priority=true
	s.sites[G.HOME].stock={"board":26,"stone":30}
	assert(town.build(second,"pier")=="")
	town.dispatch()
	assert(not b.sale.pair and town.incoming(second,"board")==2)
	assert(town.available(G.HOME,"board")==24)
	for i in 200:
		town.advance()
	assert(not b.sale.pair)
	b=district()
	s=town.s
	assert(Sale.list_goods(town,stall,"board",24)=="")
	town.put(second,"stall",true)
	town.reindex()
	assert(Sale.list_goods(town,second,"board",24)=="")
	var other: Dictionary=s.sites[second]
	s.sites[G.HOME].stock={"board":26,"stone":30}
	town.dispatch()
	assert(b.sale.pair and not other.sale.pair)
	assert(town.incoming(stall,"board")==2 and town.available(G.HOME,"board")==24 and valid(s))

func replay() -> void:
	var b:=district()
	var s:=town.s
	s.sites[G.HOME].stock={"hide":20}
	assert(Sale.list_goods(town,stall,"hide",16)=="")
	town.dispatch()
	assert(b.sale.pair and town.incoming(stall,"hide")==2 and valid(s))
	for i in 360:
		town.advance()
		if town.amount(stall,"hide")==1:
			break
	assert(town.amount(stall,"hide")==1 and b.progress==0 and valid(s))
	var snapshot: Dictionary=bytes_to_var(var_to_bytes(s))
	var other:=Sim.new()
	other.restore(snapshot)
	for i in 1200:
		town.advance()
		other.advance()
		if i%30==0:
			assert(valid(s) and town.total_stock().hide+b.output*2==20)
			assert(town.available(G.HOME,"hide")>=16)
	assert(s==other.s and b.output==2 and town.amount(G.HOME,"grain")==2)
	assert(not s.has("shells") and s.contracts==0 and s.orders==0)
	assert(town.amount(G.HOME,"hide")==16)
	for pair in [["good","fake"],["good",null],["keep",-1],["keep",4.0],["pair",true],["paid",1],["paid",500],["pair",2]]:
		var bad:=s.duplicate(true)
		bad.sites[stall].sale[pair[0]]=pair[1]
		assert(not valid(bad),str(pair))

func switch() -> void:
	var b:=district()
	var s:=town.s
	s.sites[G.HOME].stock={"hide":10}
	assert(Sale.list_goods(town,stall,"hide",8)=="")
	town.dispatch()
	assert(Sale.list_goods(town,stall,"wool",8)=="" and town.needs(b).is_empty())
	for i in 400:town.advance()
	assert(valid(s) and town.available(G.HOME,"hide")==10 and b.output==0)
	assert(Sale.list_goods(town,stall,"hide",8)=="")
	for i in 360:
		town.advance()
		if b.progress>3:break
	var before: float=b.progress
	assert(before>3 and valid(s))
	assert(Sale.list_goods(town,stall,"hide",8)=="" and b.progress==before)
	b.paused=true
	for i in 160:town.advance()
	assert(b.progress==before and b.output==0 and valid(s))
	b.paused=false
	assert(Sale.list_goods(town,stall,"hide",16)=="")
	assert(b.progress==0 and not b.sale.pair)
	town.dispatch()
	assert(town.available(stall,"hide")==0 and town.incoming(G.HOME,"hide")==2)
	assert(Sale.list_goods(town,stall,"hide",8)=="")
	town.dispatch()
	assert(not b.sale.pair)
	for i in 60*town.HZ:
		town.advance()
		if b.progress>4:break
	assert(b.progress>4 and valid(s))
	var lost:int=10-town.amount(G.HOME,"hide")
	assert(lost>0 and town.retire(stall)=="" and valid(s))
	for i in 420:town.advance()
	assert(not s.sites.has(stall) and not town.total_stock().grain and town.amount(G.HOME,"hide")==10-lost)
	assert(valid(s))

func _init() -> void:
	orders()
	replay()
	switch()
	for good in Book.GOODS:
		var reward:=Sale.proceeds(good)
		assert(reward.size()==1 and not reward.has(good) and reward.values()==[1])
		var b:=district()
		var s:=town.s
		s.sites[G.HOME].stock={good:6}
		assert(Sale.list_goods(town,stall,good,4)=="")
		for tick in 580:
			town.advance()
			if b.output:break
		assert(b.output==1 and town.amount(stall,reward.keys().front())==1 and town.amount(G.HOME,good)==4,good)
		assert(valid(s))
	print("PASS physical returns on every good, order priority, reserves, two sites, changes in transit, pause, cancellation and reload")
	quit()
