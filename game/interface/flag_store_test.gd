extends "../tests/play_scene.gd"

const Store=preload("../core/flag_store.gd")
const GOODS:=["stone","board","grain","fish","ale","wool","log","bread","log"]

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"shore")
	var s: Dictionary=sim.s
	for b in s.sites.values(): b.paused=true
	var start_flag:=G.at(-3,1)
	var end:=G.at(0,1)
	var door:=G.at(-3,0)
	assert(sim.pave(start_flag,end)=="")
	sim.put(door,"lodge",true)
	s.sites[door].paused=true
	sim.reindex()
	assert(sim.Posts.quota(sim,start_flag,3)=="" and sim.Posts.quota(sim,end,0)=="")
	game.center=G.pos(start_flag)+Vector2(42,-30)
	game.magnification=3.0
	game.selected=start_flag
	for good in GOODS:
		s.sites[door].stock[good]=sim.amount(door,good)+1
		sim.request(door,G.HOME,good)
	var inbound:=false
	for i in 500:
		sim.advance()
		var places:=Store.new(s)
		if places.count(start_flag)<Store.CAPACITY: continue
		if places.waiting[start_flag].size()==8: break
		if not inbound:
			await frame("reserved")
			inbound=true
	for i in 10: sim.advance()
	var places:=Store.new(s)
	assert(inbound and places.waiting[start_flag].size()==8)
	await frame("eight")
	var key: int=places.waiting[start_flag][0]
	for id in places.waiting[start_flag]:
		assert(game.hud.hits.any(func(row):return row[1]=="parcel/"+str(id)))
	hit("parcel/"+str(key))
	await frame("inspect")
	assert(game.shipment.key==key and game.shipment.good==s.freight[key].good)
	hit("close")
	game.selected=end
	await frame("blocked")
	hit("quota/3")
	game.selected=start_flag
	var approach:=false
	for i in 220:
		sim.advance()
		var q: Dictionary=s.freight[key]
		if q.runner<0: continue
		var p: Dictionary=s.carriers[q.runner]
		if not approach and absf(p.position-1.0)<.1 and not p.loaded:
			approach=true
			assert(Store.new(s).waiting[start_flag].size()==8)
			await frame("approach")
		if p.loaded:
			assert(approach and Store.new(s).waiting[start_flag].size()==7)
			await frame("seven")
			break
	assert(approach and Store.new(s).waiting[start_flag].size()==7)
	print("PASS select all eight actual parcels, follow one, call the next flag, keep the place during approach and release at pickup")
	await finish()
