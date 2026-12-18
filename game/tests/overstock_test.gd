extends SceneTree

const Town=preload("../core/voyage.gd")
const Layout=preload("workshop_town.gd")
const G=Town.G

func tanned() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	Layout.develop(sim,[[-2,2,"hunter"],[0,2,"house"],[0,4,"house"],[2,2,"house"],[2,0,"well"],[-2,0,"tanner"],[3,2,"stall"]])
	var exchange:=sim.of_kind("stall")
	var tannery:=sim.of_kind("tanner")
	var s:=sim.s
	var start:int=sim.total_stock().grain
	# A busy single entrance serves the households, tanner and stall.
	for tick in 27000:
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
	assert(s.sites[tannery].output>160 and s.sites[exchange].output>75)
	assert(s.made.meat-sim.total_stock().meat>90)

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	Layout.develop(sim,[[-2,2,"hunter"],[0,2,"house"],[0,4,"house"],[2,2,"house"]])
	var hut:=sim.of_kind("hunter")
	var blocked:=-1
	var before:=0
	var stall:=G.at(2,0)
	var grain:=0
	for tick in 21000:
		sim.advance()
		if tick%30:continue
		if blocked<0:
			if not sim.s.sites[hut].ready or sim.full_store(hut)!="hide":
				continue
			if sim.total_stock().meat or sim.amount(G.HOME,"hide")<sim.reserve("hide"):
				continue
			# The hunter rests because the Hall keeps its reserve. Every
			# hide was collected first: nothing is left on the rack.
			assert(sim.stocked(hut)=="hide" and sim.rack_full(hut)=="" and sim.amount(hut,"hide")==0)
			assert(sim.amount(G.HOME,"hide")==sim.STORE_LIMIT+sim.LOCAL_LIMIT)
			assert(sim.status(hut)=="The Hall has enough hides" and not sim.producing(hut))
			blocked=tick
			before=sim.s.made.hide
			grain=sim.total_stock().grain-sim.s.made.get("grain",0)
			assert(sim.build(stall,"stall")=="")
			print("Hides full with no meat after ",before," hunts at ",tick/10.0," s")
			continue
		var b: Dictionary=sim.s.sites[stall]
		if not b.ready:continue
		if not b.sale.good:
			assert(sim.Surplus.list_goods(sim,stall,"hide",16)=="")
		var stock:=sim.total_stock()
		assert(stock.hide+b.output*2==sim.s.made.hide)
		assert(stock.grain==grain+b.output+sim.s.made.get("grain",0))
		assert(sim.available(G.HOME,"hide")>=16)
		assert(sim.s.made.meat-stock.meat<=sim.s.eaten)
	assert(blocked>=0)
	var sold: Dictionary=sim.s.sites[stall]
	assert(sim.s.made.hide>before+30 and sim.s.made.meat-sim.total_stock().meat>90)
	assert(sold.output>=24)
	print("%d hunts, %d portions eaten, %d hides sold above reserve, %d grain received"%[
		sim.s.made.hide,sim.s.made.meat-sim.total_stock().meat,sold.output*2,sold.output])
	tanned()
	print("PASS real hunting, meals and sales of raw and tanned hides with every piece accounted for")
	quit()
