extends SceneTree

const Town=preload("../core/voyage.gd")
const Layout=preload("workshop_town.gd")
const G=Town.G

func tanned() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	# All sales start and end at the Hall. No building may stand beside it
	# now, so the exchange shares the Hall's own flag from (1, 2), and the
	# pair need not queue behind water on the eastern street.
	Layout.develop(sim,[[-2,3,"hunter"],[-2,-1,"well"],[4,2,"tanner"],[1,2,"stall",-G.SIDE-1]])
	assert(sim.front(sim.of_kind("stall"))==sim.front(G.HOME))
	var exchange:=sim.of_kind("stall")
	var tannery:=sim.of_kind("tanner")
	var s:=sim.s
	var start:int=sim.total_stock().grain
	# A busy single entrance serves the tanner and stall.
	for tick in 34000:
		sim.advance()
		if tick%30:continue
		var b: Dictionary=s.sites[exchange]
		if not b.ready:continue
		if not b.sale.good:
			assert(sim.Surplus.list_goods(sim,exchange,"leather",8)=="")
		var stock:=sim.total_stock()
		assert(stock.leather+b.output*2==s.made.get("leather",0))
		assert(stock.hide*2+s.made.get("leather",0)==s.made.get("hide",0)*2)
		assert(stock.grain==start+b.output+s.made.get("grain",0))
		if b.output:
			assert(sim.available(G.HOME,"leather")>=8)
	print("Tannery  ·  ",s.made,"  sales  ",s.sites[exchange].output)
	# How much game there is depends on which trees bring out animals. The
	# pair must keep up with it: every hide tanned, all but the reserve sold.
	assert(s.made.hide>50 and s.sites[tannery].output>=2*s.made.hide-8,str(s.made))
	assert(2*s.sites[exchange].output>=s.made.leather-24,str([s.made,s.sites[exchange].output]))

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	# Settlers II has no homes and nobody eats: the meat stays in stock.
	Layout.develop(sim,[[-2,2,"hunter"]])
	var hut:=sim.of_kind("hunter")
	var larder:int=sim.total_stock().meat
	var before:=0
	var stall:=G.at(2,0)
	var grain:=0
	# Allow the carrier to walk both legs of each sale at the new pace.
	for tick in 32000:
		sim.advance()
		if tick%30:continue
		if not before:
			# Meat is still useful when nobody has ordered hides. Wait for
			# more than the old limit to arrive, then observe a fresh hunt.
			if sim.amount(G.HOME,"hide")<45 or not sim.s.sites[hut].has("hunt"):continue
			assert(sim.producing(hut) and sim.total_stock().hide==sim.s.made.hide)
			before=sim.s.made.hide
			grain=sim.total_stock().grain-sim.s.made.get("grain",0)
			Layout.develop(sim,[[2,0,"stall"]])
			stall=Layout.lot(sim,2,0)
			print("Hunting with ",sim.amount(G.HOME,"hide")," hides at the Hall after ",tick/10.0," s")
			continue
		var b: Dictionary=sim.s.sites[stall]
		if not b.ready:continue
		if not b.sale.good:
			assert(sim.Surplus.list_goods(sim,stall,"hide",16)=="")
		var stock:=sim.total_stock()
		assert(stock.hide+b.output*2==sim.s.made.hide)
		assert(stock.grain==grain+b.output+sim.s.made.get("grain",0))
		assert(sim.available(G.HOME,"hide")>=16)
		assert(stock.meat==larder+sim.s.made.meat)
	assert(before>=45)
	var sold: Dictionary=sim.s.sites[stall]
	assert(sim.s.made.hide>before+30,str([before,sim.s.made]))
	# The Settlers II hunter needs longer for the first 45 hides, which
	# leaves the stall a little less time.
	assert(sold.output>=20,str([sold.output,before,sim.s.made.hide,sim.amount(G.HOME,"hide")]))
	print("%d hunts, %d hides sold above reserve, %d grain received"%[
		sim.s.made.hide,sold.output*2,sold.output])
	tanned()
	print("PASS real hunting and sales of raw and tanned hides with every piece accounted for")
	quit()
