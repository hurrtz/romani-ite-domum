extends SceneTree

const Shift=preload("../tests/shift.gd")
const Sim=preload("voyage.gd")
const Book=Sim.Book
const Emergency=Sim.Emergency
const G=Sim.G

func _init() -> void:
	larder()
	shelves()
	line()
	emergency()
	print("PASS miners' food, six of each input, sites in the order they were placed and the emergency rule")
	quit()

# A mine keeps two of each food and eats what it has most of.
func larder() -> void:
	for kind in ["mine","copperpit"]:
		var town:=Sim.new()
		town.start()
		var mine:int=Shift.fit(town,kind,Sim.Entrances.AUTO)
		var b:Dictionary=town.s.sites[mine]
		b.stock={}
		assert(town.wanted(mine)=={"fish":2,"meat":2,"bread":2})
		for good in Book.MINER_FOOD:town.s.sites[G.HOME].stock[good]=0
		town.s.freight.clear()
		assert(not town.missing(mine).is_empty() and town.status(mine)=="Needs fish, meat or bread")
		b.stock={"bread":1}
		assert(town.missing(mine).is_empty() and town.needs(b)=={"bread":1})
		b.stock={"bread":1,"meat":2,"fish":1}
		assert(town.needs(b)=={"meat":1})
		town.s.sites[G.HOME].stock.merge({"fish":9,"meat":9,"bread":9},true)
		town.dispatch()
		assert(town.incoming(mine,"fish")==1 and town.incoming(mine,"meat")==0 and town.incoming(mine,"bread")==1)
		# One shift with nothing more on its way: only the fullest food goes.
		for good in Book.MINER_FOOD:town.s.sites[G.HOME].stock[good]=0
		town.s.freight.clear()
		for other in town.s.sites.values():
			if other.kind in ["pier","hunter"]:other.paused=true
		var before:int=b.output
		for i in 1500:
			town.advance()
			if b.stock.get("meat",0)<2:break
		assert(b.output>before and [b.stock.get("fish",0),b.stock.get("meat",0),b.stock.get("bread",0)]==[1,1,1])

func shelves() -> void:
	var town:=Sim.new()
	town.start()
	var saw:int=Shift.fit(town,"saw",Sim.Entrances.AUTO)
	assert(saw>=0 and town.needs(town.s.sites[saw])=={"log":1} and town.wanted(saw)=={"log":6})

# The older site takes everything it lacks before the younger one gets a
# plank, unless the younger one is nearly done.
func line() -> void:
	var town:=Sim.new()
	town.start()
	var s:=town.s
	var sites:=[]
	for cell in town.open_land.keys():
		if sites.size()<2 and town.build(cell,"fort" if sites.is_empty() else "post")=="":
			sites.append(cell)
			town.reindex()
	assert(sites.size()==2)
	s.freight.clear()
	for cell in sites:s.sites[cell].stock={}
	assert(town.in_line(sites)==[sites[0],sites[1]] or town.standing(sites[1],1)<town.standing(sites[0],0))
	var cost:Dictionary=Book.COST[s.sites[sites[0]].kind]
	s.sites[sites[0]].stock=cost.duplicate()
	assert(town.standing(sites[0],0)==0 and town.in_line(sites)[0]==sites[0])
	s.sites[sites[0]].stock={}
	s.sites[sites[1]].stock=Book.COST.post.duplicate()
	assert(town.in_line(sites)[0]==sites[1])

func emergency() -> void:
	var town:=Sim.new()
	town.start()
	var s:=town.s
	var post:=-1
	for cell in town.open_land.keys():
		if town.build(cell,"post")=="":
			post=cell
			break
	assert(post>=0)
	town.reindex()
	var hall:Dictionary=s.sites[G.HOME].stock
	for cell in s.sites:
		if s.sites[cell].kind in ["saw","lodge"]:s.sites[cell].ready=false
	hall.board=30
	hall.stone=30
	s.freight.clear()
	town.dispatch()
	assert(not Emergency.active(s) and town.incoming(post,"board")>0)
	# Too few left: what still lies in the Hall is kept there.
	hall.board=8
	town.dispatch()
	assert(Emergency.active(s) and town.incoming(post,"board")==0 and town.incoming(post,"stone")==0)
	assert(town.notices.any(func(n):return "running out" in n.text))
	assert(town.source_for(post,"board")<0 and town.status(post)==Emergency.HOLD)
	assert(Emergency.allows(s,post,"log") and not Emergency.allows(s,post,"stone"))
	hall.board=30
	town.dispatch()
	assert(not Emergency.active(s) and town.incoming(post,"board")>0)
