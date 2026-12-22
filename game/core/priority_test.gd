extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Disk=preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")

func _init() -> void:
	var town:=Town.new()
	town.begin(144,"shore")
	Modest.shrink(town,true)
	var s:=town.s
	for b in s.sites.values():b.paused=true
	var plot:=G.at(-3,0)
	var flag:=G.at(-3,1)
	assert(town.pave(G.at(0,1),flag)=="")
	town.put(plot,"saw",false)
	town.reindex()
	s.sites[G.HOME].stock={"board":2,"stone":2}
	town.prioritize("stone")
	town.dispatch()
	assert(s.freight.size()==4 and s.freight.values()[0].good=="stone")
	assert(town.stock_report("stone").booked==2)
	town.prioritize("stone")
	assert(not s.has("priority_good"))
	town.begin(144,"shore")
	Modest.shrink(town,true)
	s=town.s
	for b in s.sites.values():b.paused=true
	assert(town.pave(G.at(0,1),flag)=="")
	town.put(plot,"lodge",true)
	s.sites[plot].paused=true
	s.sites[plot].stock={"grain":2,"bread":3}
	town.reindex()
	for i in 150:town.advance()
	town.prioritize("bread")
	for good in ["grain","grain","bread","bread","bread"]:
		town.request(plot,G.HOME,good)
	var loader:Dictionary=s.carriers.filter(func(c):return c.line.back()==plot).front()
	var lifted:=[]
	var disk:=Disk.new()
	for i in 1400:
		town.advance()
		if loader.job>=0 and loader.loaded and not loader.job in lifted:
			lifted.append(loader.job)
			var data:={"version":disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
			assert(disk.valid(data))
			if lifted.size()==1:
				var altered:=data.duplicate(true)
				altered.state.priority_good="imaginary"
				assert(not disk.valid(altered))
		if not s.freight:break
	assert(lifted==[2,0,3,1,4],str(lifted))
	assert(town.amount(G.HOME,"bread")==5 and town.amount(G.HOME,"grain")==2)
	print("PASS priority booking, alternating actual lifts, no starvation, save validation and inventory")
	quit()
