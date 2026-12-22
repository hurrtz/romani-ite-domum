extends SceneTree

const Sim=preload("voyage.gd")
const Crews = preload("../tests/crews.gd")
const G=Sim.G
const Store=Sim.Relay.FlagStore
const Posts=Sim.Posts
const Disk=preload("../storage/saves.gd")

func _init() -> void:
	exercise(false)
	exercise(true)
	ring()
	swaps()
	print("PASS eight real places, inbound race, two donkey baskets, ground pickup, replay, lifting a full stop and preventing gridlock")
	quit()

func exercise(with_mule: bool) -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values(): b.paused=true
	var start:=G.at(-3,1)
	var end:=G.at(0,1)
	var a:=G.at(-3,0)
	var b:=G.at(-4,1)
	# A road starts at a flag: lead it west from the Hall's flag.
	assert(sim.pave(end,start)=="")
	for door in [a,b]:
		sim.put(door,"lodge",true)
		s.sites[door].paused=true
		s.sites[door].stock.grain=5
	sim.reindex()
	var total: int=sim.total_stock().grain
	# The doors bring their grain to the flag. Nobody works the road.
	for lane in s.carriers:
		if lane.line.back() in [a,b]:Crews.post(sim,lane)
	for t in 150: Crews.move(sim)
	for i in 7: sim.request(a if i<3 else b,G.HOME,"grain")
	var pair:=false
	var drops:={}
	for t in 380:
		Crews.move(sim)
		for p in s.carriers:
			if p.job<0 and p.wait>0 and p.receipt.tick==s.tick:
				for item in p.receipt.loads:
					assert(item.berth==s.freight[item.order].slot)
					drops[item.order]=item.berth
		pair=pair or s.carriers.any(func(p):return p.mule and p.extra>=0 and p.loaded)
		if Store.new(s).waiting.get(start,[]).size()==7: break
	assert(not pair and drops.size()==7)
	for t in 12: Crews.move(sim)
	assert(Store.new(s).count(start)==7)
	# Two doors with three waiting parcels and just one place.
	var key: int=s.serial
	for src in [a,a,b]: sim.request(src,G.HOME,"grain")
	Crews.move(sim)
	var store:=Store.new(s)
	assert(store.waiting[start].size()==7 and store.arriving[start]==[key])
	assert(s.freight[key+1].runner==-1 and s.freight[key+2].runner==-1)
	var promised:int=s.freight[key].berth
	var incoming:={"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	assert(Disk.new().valid(incoming))
	# Place 8 is the swap place of a full flag; 9 is past the end.
	for value in [-1,Store.PLACES,null,4.0,s.freight[store.waiting[start][0]].slot]:
		var corrupt:Dictionary=incoming.duplicate(true)
		corrupt.state.freight[key].berth=value
		assert(not Disk.new().valid(corrupt))
	var earlier:=s.duplicate(true)
	earlier.freight[key].erase("berth")
	var prior:=Sim.new()
	prior.restore(earlier)
	assert(prior.s.freight[key].berth==promised)
	for i in 120:
		Crews.move(sim)
		assert(Store.new(s).valid(s))
	assert(Store.new(s).waiting[start].size()==8 and s.freight.size()==10)
	assert(s.freight[key].slot==promised and not s.freight[key].has("berth"))
	assert(sim.amount(a,"grain")+sim.amount(b,"grain")==2)
	var file:={"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	var disk:=Disk.new()
	assert(disk.valid(file))
	var original:={}
	for id in Store.new(s).waiting[start]:
		original[id]=s.freight[id].slot
	var missing:=file.duplicate(true)
	missing.state.freight[key].erase("slot")
	assert(not disk.valid(missing))
	for slot in [-1,Store.PLACES,2.0,original[original.keys()[0]]]:
		var broken:=file.duplicate(true)
		broken.state.freight[key].slot=slot
		assert(not disk.valid(broken))
	var shelf:=file.duplicate(true)
	shelf.state.freight[key+1].slot=0
	assert(not disk.valid(shelf))
	var invalid: Dictionary=file.duplicate(true)
	var spare: Dictionary=invalid.state.freight[key+1]
	invalid.state.sites[spare.from].stock.grain-=1
	spare.aboard=true
	spare.cursor=1
	assert(not disk.valid(invalid))
	# An autonomous animal can empty the flag even if the carrier has
	# not arrived yet. Call it only after measuring the full flag.
	if with_mule:
		s.fortified[G.edge(start,start+1)]=true
		sim.Relay.harness(sim)
		for i in 150:
			s.tick+=1
			sim.PackTrains.advance(sim)
			for lane in s.carriers:sim.PackTrains.hitch(s,lane)
	var stopped: Dictionary=bytes_to_var(var_to_bytes(s))
	assert(s.carriers[sim.sections.owner[G.edge(start,start+1)]].mule==with_mule)
	var approaching:=false
	var lifted:=false
	var vacant:=-1
	var refilled:=false
	var replay:=Sim.new()
	replay.restore(s.duplicate(true))
	for i in 970:
		sim.advance()
		replay.advance()
		store=Store.new(s)
		assert(store.valid(s) and sim.total_stock().grain==total)
		for id in store.waiting.get(start,[]):
			if original.has(id):
				assert(s.freight[id].slot==original[id])
			elif not refilled:
				assert(vacant>=0 and s.freight[id].slot==vacant)
				refilled=true
		if not lifted:
			for lane in s.carriers:
				if lane.line.size()!=4 or lane.job<0: continue
				if lane.loaded:
					assert((lane.extra>=0)==with_mule)
					assert(approaching and store.count(start)==7)
					lifted=true
					vacant=original[lane.job]
					assert(not s.freight[lane.job].has("slot") and disk.valid(file))
					assert(s.freight[lane.job].lift==vacant)
					for slot in [-1,Store.PLACES,2.0,null]:
						var wrong:=file.duplicate(true)
						wrong.state.freight[lane.job].lift=slot
						assert(not disk.valid(wrong))
				elif lane.velocity!=0.0:
					approaching=true
					assert(store.waiting[start].size()==8 and store.count(start)==8)
		if not s.freight: break
	assert(lifted and refilled and s==replay.s and s.deliveries==10 and sim.amount(G.HOME,"grain")==total)
	# Destroying a full stop releases the two untouched reservations.
	# As in Settlers II the eight parcels lying at the flag are lost.
	var cut:=Sim.new()
	cut.restore(stopped)
	# The building at the flag goes with it and takes its stock along.
	var burnt:=0
	for site in cut.Roadworks.doors(cut.s,start):burnt+=cut.s.sites[site].stock.get("grain",0)
	assert(cut.remove_road(start)=="" and not cut.closing and not cut.s.freight)
	for i in 800:
		cut.advance()
		assert(Store.new(cut.s).valid(cut.s))
	assert(not cut.closing and not cut.s.markers.has(start))
	assert(cut.total_stock().grain==total-8-burnt and not cut.s.freight)

func ring() -> void:
	var s:={"markers":{1:true,2:true,3:true},"sites":{0:true,4:true},"freight":{}}
	for i in 23:
		var road: Array=([1,2,4] if i<8 else ([2,3,4] if i<16 else [3,1,4]))
		s.freight[i]={"path":road,"cursor":0,"aboard":true,"runner":-1}
	s.freight[23]={"path":[0,3,1,4],"cursor":0,"aboard":false,"runner":-1}
	var store:=Store.new(s)
	assert(not store.open(s,3,23))
	assert(store.open(s,3,10))
	s.freight[6].path=[1,4]
	assert(store.open(s,3,23))

# A carrier may swap at a flag with eight wares, whichever of the nine
# places is the free one. Checking only the ninth stopped whole towns.
func swaps() -> void:
	for gap in Store.PLACES:
		var s:={"markers":{1:true,2:true},"sites":{0:true,3:true},"freight":{}}
		for i in Store.PLACES:
			if i==gap:continue
			s.freight[i]={"path":[1,2,3],"cursor":0,"aboard":true,"runner":-1,"slot":i}
		var store:=Store.new(s)
		assert(store.count(1)==8 and store.room(s,1,-1,true)==gap)
		assert(store.swap_open(1,[0]) and not store.swap_open(1,[]))
		# A flag set on the road of a carrier who comes to swap drops the
		# place he was promised (Relay.rebuild). He gets the ninth again.
		s.markers[5]=true
		s.freight[99]={"path":[5,1,2,3],"cursor":0,"aboard":true,"runner":0}
		s.carriers=[{"line":[5,1],"job":99,"extra":-1,"loaded":true,"forward":true,"mule":false,"wait":0,"staff":[0]}]
		Store.new(s).reconcile(s)
		assert(s.freight[99].get("berth",-1)==gap,str([gap,s.freight[99]]))
		s.freight.erase(99)
		s.freight[gap]={"path":[1,2,3],"cursor":0,"aboard":true,"runner":-1,"slot":gap}
		assert(not Store.new(s).swap_open(1,[0]))
