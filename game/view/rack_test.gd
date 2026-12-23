extends "../tests/play_scene.gd"

const Life=preload("life.gd")
const Store=Life.Haul.Relay.FlagStore
const Cargo=Life.Freight
const Disk=preload("../storage/saves.gd")
const RADIUS:=16.2

# Six places full at the next flag leave the last two for a double
# load. Everything lies in one pile in the middle of the plot, and the
# second load takes one more beat to lift and to put down.
func consign(sim,source:int,stop:int,good:String) -> int:
	var s:Dictionary=sim.s
	var key:int=s.serial
	sim.request(source,G.HOME,good)
	var q:Dictionary=s.freight[key]
	sim.Relay.pickup(s,q)
	while q.path[q.cursor]!=stop:sim.Relay.pass_edge(sim,q)
	sim.Relay.unload(s,key)
	return key

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"shore")
	var s:Dictionary=sim.s
	# Flags two edges apart along the row west of the Hall's flag.
	var source:=G.at(-5,1)
	var first:=G.at(-4,1)
	var next:=G.at(-2,1)
	var end:=G.at(0,1)
	assert(sim.pave(end,next)=="" and sim.pave(next,first)=="")
	sim.put(source,"lodge",true)
	for b in s.sites.values():b.paused=true
	sim.reindex()
	var route:Array=sim.route(source,G.HOME)
	assert(route.has(first) and route.has(next))
	# One handler on the road with the animal. Nobody beyond it.
	var crews=preload("../tests/crews.gd")
	crews.post(sim,s.carriers[sim.sections.owner[G.edge(first,first+1)]])
	# The eight places are spots on the ground around one centre.
	var spots:={}
	for place in Store.CAPACITY:
		var spot:=Cargo.place(next,place)-G.pos(next)
		assert((spot-Cargo.PILE).length()<=RADIUS and not spots.has(spot))
		spots[spot]=true
	assert(Cargo.PILE.length()<6.)
	s.fortified[G.edge(first,first+1)]=true
	sim.Relay.harness(sim)
	for i in 180:crews.move(sim)
	var index:int=sim.sections.owner[G.edge(first,first+1)]
	assert(s.carriers[index].mule)
	s.sites[source].stock={"grain":6,"board":1,"log":1}
	for i in 6:consign(sim,source,next,"grain")
	var a:=consign(sim,source,first,"board")
	var b:=consign(sim,source,first,"log")
	var before:Dictionary=sim.total_stock()
	var seconds:={}
	var previous:=Vector2.INF
	var peak:=0.
	var frames:=0
	var disk:=Disk.new()
	var samples:=0
	var checked:=false
	game.hidden_ui=true
	game.magnification=3.2
	for i in 120:
		crews.move(sim)
		var p:Dictionary=s.carriers[index]
		assert(sim.total_stock()==before)
		assert(disk.valid({"version":disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}))
		if p.runs and (p.job>=0 or not p.has("staff")):break
		if not p.has("staff"):continue
		var store:=Store.new(s)
		assert(store.count(next)==8)
		var loading:bool=p.job>=0
		var cell:=first if loading else next
		if loading:
			assert(p.job==a and p.extra==b)
			if p.loaded and p.wait>1:
				assert(s.freight[b].slot==1 and store.waiting[first]==[b])
				assert(Life.Haul.goods(s,p,true)=="")
				if p.wait==2:
					checked=true
					var invalid:Dictionary=s.duplicate(true)
					invalid.freight[b].lift=1
					assert(not Store.new(invalid).valid(invalid))
					invalid=s.duplicate(true)
					invalid.carriers[index].wait+=10
					assert(not disk.Settlement.valid(invalid))
			if p.loaded and p.wait<2:assert(not store.waiting.has(first))
		else:
			assert(s.freight[a].slot==6 and s.freight[b].slot==7)
			assert(s.freight[b].runner==-1)
		for j in 12:
			var phase:=j/12.
			var pose:=Life.stance(p,sim,phase)
			var now:Vector2=pose.animal
			if p.loaded or p.job<0:
				for extra in [false,true]:
					if not Life.Haul.goods(s,p,extra):continue
					var shift:=Cargo.transfer(s,p,phase,extra)
					if shift.z<=0. or shift.z>=1.:continue
					# Either load leaves from and comes to rest in the pile,
					# and the animal stands beside it meanwhile.
					assert((Vector2(shift.x,shift.y)-G.pos(cell)-Cargo.PILE).length()<=RADIUS)
					assert(now.distance_to(G.pos(cell))<Cargo.REACH+40.)
					samples+=1
			if previous.is_finite():peak=maxf(peak,previous.distance_to(now))
			previous=now
			frames+=1
		if not p.wait and p.velocity:continue
		if p.wait or p.loaded:
			game.center=G.pos(cell)+Vector2(0,-12)
			var label:=("pickup" if loading else "setting")+str(p.wait)
			await frame(label)
			# The beat for the second load: one more after the first lift,
			# one more before the donkey turns round.
			if p.wait==1:
				seconds[cell]=true
				await restore_shot(label,"reloaded"+label)
				sim=game.sim
				s=sim.s
	# The Settlers II pace walks the donkey there faster: fewer frames. A pack
	# is on its way for half a tick only.
	assert(samples>=20 and checked and seconds.size()==2 and frames>140 and peak<5.,str([samples,checked,seconds,frames,peak]))
	print("PASS a double load lifted from and put down on one pile at each flag, last two places, exact restores, %d steps and %.2f px peak"%[frames,peak])
	await finish()
