extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Merchants=preload("merchants.gd")
const Craft=Merchants.Craft
const Sounds=preload("../audio/work.gd")

func stocks(sim,b:Dictionary,trade:Dictionary) -> void:
	b.stock={"bread":1}
	assert(Merchants.lots(sim,b).is_empty() and not Merchants.tethered(sim,b))
	var last: String=trade.cargo.keys().back()
	b.stock[last]=1
	var before:=Merchants.lots(sim,b)
	assert(before.size()==1 and before[0][0]==last)
	b.stock=trade.cargo.duplicate()
	var all_units:=Merchants.lots(sim,b)
	assert(before[0] in all_units)
	var places:=[]
	var counts:={}
	for pair in all_units:
		assert(pair[1] not in places)
		places.append(pair[1])
		counts[pair[0]]=counts.get(pair[0],0)+1
	assert(Merchants.tethered(sim,b)==trade.cargo.has("mule"))
	if Merchants.tethered(sim,b):counts.mule=1
	assert(counts==trade.cargo)

func market(n:int,order:int) -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village",n)
	sim.s.contracts=order
	var cell:=Shift.fit(sim,"market",G.STEPS[order])
	var b:Dictionary=sim.s.sites[cell]
	var trade:Dictionary=sim.contract()
	var item:String=trade.bring.keys().front()
	var goods:int=trade.bring[item]
	assert(b.crew.size()==2)
	sim.relics[sim.Landmarks.TRADE]=true
	assert(Merchants.counted(sim,.99)==goods+1)
	sim.relics.erase(sim.Landmarks.TRADE)
	stocks(sim,b,trade)
	game.replace_game(sim,G.pos(cell)+Vector2(0,-12),3.2)
	game.set_speed(0)
	game.hidden_ui=true
	var cues:=[]
	var previous:=0
	var pin:Dictionary=Craft.Pen.Measurements.BENCHES.market
	for i in 80:
		var old:float=b.progress
		sim.work(cell)
		var sound:=Sounds.work(sim,cell,old)
		if sound:
			cues.append(sound)
			var mark:=Sounds.source_point(sim,cell,sound)
			assert(mark==G.pos(cell)+(pin.at+pin["coins" if sound=="page" else sound])*Craft.axis("market",n,G.side(b.facing,0)))
		if i<79:assert(sim.s.contracts==order and b.stock==trade.cargo)
		var counted:=Merchants.counted(sim,b.progress/8.)
		if i<79:assert(counted>=previous and counted<=goods)
		if i==75:
			assert(counted==goods and counted<=6)
			game.selected=cell
			game.close_up=true
			await frame("payment-%d-%d"%[n,order])
			game.reset_tools()
		previous=counted
		if i==31:
			game.selected=cell
			game.close_up=true
			var shot:="order-%d-%d"%[n,order]
			await frame(shot)
			game.reset_tools()
			if order==n:
				await frame(shot+"-halt")
				await restore_shot(shot+"-halt",shot+"-load")
				sim=game.sim
				b=sim.s.sites[cell]
				assert(Merchants.tethered(sim,b)==(order==2))
	assert(cues==["cloth","quill","quill","stamp","cloth","page","cloth"])
	assert(sim.s.contracts==order+1 and sim.amount(cell,item)==goods)
	assert(b.output==1 and b.progress==0.)
	for good in trade.cargo:assert(sim.amount(cell,good)==0)
	assert(not Merchants.tethered(sim,b) and Merchants.lots(sim,b).is_empty())

func run() -> void:
	start()
	var blind:Array=Craft.YARDS.market.BLIND
	assert(blind.size()==Craft.YARDS.market.PER_BANK)
	assert(blind[1]==blind[0] and blind[55]==-37 and blind.back()==blind[0])
	assert(blind[15]==-23 and blind[110]==-8)
	for i in range(1,blind.size()):assert(absi(blind[i]-blind[i-1])<=2)
	for n in 4:
		for order in 4:await market(n,order)
	print("PASS market orders with partial deliveries, fixed shelves, tether, inspection, sale and reload on four shores")
	await finish()
