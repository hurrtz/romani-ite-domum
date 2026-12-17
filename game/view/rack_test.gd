extends "../tests/play_scene.gd"

const Life=preload("life.gd")
const Store=Life.Haul.Relay.FlagStore
const Cargo=Life.Freight
const Disk=preload("../storage/saves.gd")

# Six places full at the next flag force a double load onto the final
# shelf on each side. Both the pickup and the set-down need a short walk.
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
	var source:=G.at(-3,0)
	var first:=G.at(-3,1)
	var next:=G.at(-1,1)
	var end:=G.at(0,1)
	assert(sim.pave(first,next)=="" and sim.pave(next,end)=="")
	sim.put(source,"lodge",true)
	for b in s.sites.values():b.paused=true
	sim.reindex()
	var route:Array=sim.route(source,G.HOME)
	assert(route.has(first) and route.has(next))
	assert(sim.Posts.quota(sim,next,1)=="" and sim.Posts.quota(sim,end,0)=="")
	s.fortified[G.edge(first,first+1)]=true
	sim.Relay.harness(sim)
	for i in 180:sim.advance()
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
	game.hidden_ui=true
	game.magnification=3.2
	for i in 120:
		sim.advance()
		var p:Dictionary=s.carriers[index]
		assert(sim.total_stock()==before)
		assert(disk.valid({"version":disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}))
		if not p.has("staff"):
			if p.runs:break
			continue
		var store:=Store.new(s)
		assert(store.count(next)==8)
		var loading:bool=p.job>=0
		var cell:=first if loading else next
		if loading:
			assert(p.job==a and p.extra==b)
			if p.loaded and p.wait:
				assert(s.freight[b].slot==1 and store.waiting[first]==[b])
				assert(Life.Haul.goods(s,p,true)=="")
				if p.wait==4:
					var invalid:Dictionary=s.duplicate(true)
					invalid.freight[b].lift=1
					assert(not Store.new(invalid).valid(invalid))
					invalid=s.duplicate(true)
					invalid.carriers[index].wait+=10
					assert(not disk.Settlement.valid(invalid))
			if p.loaded and not p.wait:assert(not store.waiting.has(first))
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
					# During either lift there is no horizontal gap between
					# the actual saddle attachment and the place on the rack.
					assert(absf(now.x-9.*signf(pose.axis.x)-shift.x)<.001)
					samples+=1
			if previous.is_finite():peak=maxf(peak,previous.distance_to(now))
			previous=now
			frames+=1
		if not p.wait and p.velocity:continue
		if p.wait or p.loaded:
			game.center=G.pos(cell)+Vector2(0,-12)
			var label:=("pickup" if loading else "setting")+str(p.wait)
			await frame(label)
			if p.wait==5:
				assert(Cargo.rack_walk(s,p,0.)>0. and Cargo.rack_walk(s,p,0.)<1.)
				seconds[cell]=true
				await restore_shot(label,"reloaded"+label)
				sim=game.sim
				s=sim.s
	assert(samples>=40 and seconds.size()==2 and frames>250 and peak<5.,str([seconds,frames,peak]))
	print("PASS two physical shelf visits at each flag, last two places, exact mid-walk restores, %d steps and %.2f px peak"%[frames,peak])
	await finish()
