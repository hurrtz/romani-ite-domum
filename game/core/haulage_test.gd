extends SceneTree

const Sim=preload("voyage.gd")
const Haulage=preload("haulage.gd")
const Shares=preload("shares.gd")
const Book=Sim.Book
const Shift=preload("../tests/shift.gd")
const Modest=preload("../tests/modest.gd")

func _init() -> void:
	var town:=Sim.new()
	town.begin(144,"village")
	var s:=town.s
	assert(Haulage.NAMES.size()==Book.TRANSPORT.size() and Haulage.ICONS.size()==Haulage.NAMES.size())
	for i in Haulage.ICONS.size():assert(Haulage.group(Haulage.ICONS[i])==i,Haulage.NAMES[i])
	# The carriers' list follows the order of the groups, then age.
	var put:=func(goods:Array):
		s.freight.clear()
		for i in goods.size():s.freight[i]={"good":goods[i],"from":-1,"to":-1,"cursor":1,"aboard":true,"runner":-1,"path":[1,2,3]}
	put.call(["bread","kit/axe","log","coin","stone","log"])
	assert(Sim.Relay.ranked(s)==[3,4,2,5,0,1])
	Haulage.move(s,Haulage.group("bread"),0)
	assert(Haulage.valid(s) and Sim.Relay.ranked(s)==[0,3,4,2,5,1])
	Haulage.move(s,Haulage.TOOLS,Haulage.order(s).find(Haulage.group("stone")))
	assert(Haulage.valid(s) and Sim.Relay.ranked(s)==[0,3,1,4,2,5])
	Haulage.move(s,Haulage.TOOLS,99)
	assert(Haulage.order(s).back()==Haulage.TOOLS)
	Haulage.move(s,Haulage.TOOLS,13)
	Haulage.move(s,Haulage.group("bread"),12)
	assert(not s.has("haulage"))
	for bad in [[],range(15),range(14),[0,0]+range(2,15),{}]:
		s.haulage=bad
		assert(not Haulage.valid(s))
	s.erase("haulage")
	s.freight.clear()
	# The shares of each trade.
	for row in Shares.WEIGHTS:
		for kind in Shares.trades(row):
			assert(kind==Shares.SITE or Book.NAMES.has(kind),kind)
	assert(Shares.trades("food").slice(0,5)==["granitepit","coalpit","mine","goldpit","copperpit"])
	assert(Shares.trades("board").slice(0,4)==["site","smith","toolwright","yard"])
	assert(Shares.change(s,"grain","mill",0)=="" and s.portions=={"grain":{"mill":0}} and Shares.valid(s))
	assert(Shares.change(s,"grain","mine",3)!="" and Shares.change(s,"honey","oven",3)!="" and Shares.change(s,"grain","mill",11)!="")
	var tally:=func(good:String,kinds:Array,rounds:int) -> Dictionary:
		var credit:={}
		var count:={}
		for i in rounds:
			var kind:=Shares.choose(s,credit,good,kinds)
			count[kind]=count.get(kind,0)+1
		return count
	assert(tally.call("grain",["mill","brew","ranch"],12)=={"brew":6,"ranch":6})
	assert(tally.call("grain",["mill"],2)=={"mill":2})
	assert(Shares.change(s,"grain","mill",5)=="" and not s.has("portions"))
	assert(tally.call("grain",["mill","brew","ranch"],11)=={"mill":5,"brew":3,"ranch":3})
	assert(tally.call("board",["site","smith","yard"],16)=={"site":10,"smith":4,"yard":2})
	for bad in [{},{"grain":{}},{"grain":{"mill":5}},{"grain":{"mill":11}},{"grain":{"mine":2}},{"honey":{"oven":2}},[]]:
		s.portions=bad
		assert(not Shares.valid(s))
	s.erase("portions")
	# Nobody has sawn planks yet, so ask for one that lies beside the Hall.
	# A fresh plank goes to the building sites ten times out of fourteen.
	Modest.shrink(town)
	var saw:int=town.G.HOME
	s.sites[town.G.HOME].stock.board=0
	var smith:=Shift.fit(town,"smith",town.G.SIDE)
	var hut:=-1
	for cell in town.G.near(town.G.HOME,9.):
		if town.can_build(cell,"well",false)=="" and town.spur(cell) and town.build(cell,"well",true)=="":
			hut=cell
			break
	assert(saw>=0 and smith>=0 and hut>=0,str([saw,smith,hut]))
	s.sites[smith].ready=true
	for cell in s.sites:
		if cell not in [saw,smith,hut,town.G.HOME]:s.sites[cell].paused=true
	town.reindex()
	var visits:={}
	for i in 14:
		var turn:={}
		var to:int=town.client_for(saw,"board",turn)
		Shares.settle(s,turn)
		visits[to]=visits.get(to,0)+1
	assert(visits=={hut:10,smith:4},str(visits))
	Shares.change(s,"board",Shares.SITE,0)
	assert(town.client_for(saw,"board")==smith)
	Shares.change(s,"board","smith",0)
	assert(town.G.hub(s,town.client_for(saw,"board")))
	print("PASS the transport order, the shares of the trades and planks for sites and workshops")
	quit()
