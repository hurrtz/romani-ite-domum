extends "../tests/play_scene.gd"

const Party=preload("../core/expedition.gd")
const Watch=Party.Watch
const Disk=preload("../storage/saves.gd")
const March=preload("../view/march.gd")
const Modest = preload("../tests/modest.gd")

func place(sim,target:int,kind:String,beds:int) -> int:
	var plots:Array=sim.open_land.keys()
	plots.sort_custom(func(a,b):return G.offset(a).distance_squared_to(G.offset(target))<G.offset(b).distance_squared_to(G.offset(target)))
	for site in plots:
		if sim.can_build(site,kind):continue
		assert(sim.build(site,kind)=="")
		var b:Dictionary=sim.s.sites[site]
		b.ready=true
		b.beds=beds
		return site
	assert(false,"No site for "+kind)
	return -1

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"village")
	Modest.shrink(sim)
	game.set_speed(0)
	var s:Dictionary=sim.s
	var target:int=s.landmarks.keys()[1]
	var post:=place(sim,target,"post",1)
	var keep:=place(sim,target,"citadel",5)
	for i in 2:Watch.recruit(s,keep,[],1+i)
	for i in 420:sim.advance()
	assert(s.landmarks[target].found>=0)
	assert(Watch.present(s,post).size()==1 and Watch.present(s,keep).size()==5)
	game.act("landmark/%d"%target)
	await frame("two-posts")
	hit("approach/battle")
	await frame("bell-bay")
	assert(game.council.maximum()==6 and game.council.squad==4)
	assert(game.council.exposed(s).is_empty())
	var veteran:Dictionary=Watch.roster(s,keep).front()
	veteran.rank=1
	hit("send")
	await frame("rank-preference")
	hit("recruits")
	assert(game.council.selected().size()==4 and veteran.id not in game.council.selected())
	hit("strongest")
	assert(game.council.selected().size()==4 and game.council.selected().front()==veteran.id)
	veteran.rank=0
	hit("review")
	await frame("change-size")
	for n in [1,3,4,6]:
		hit("party/%d"%n)
		assert(game.council.squad==n)
	hit("squad/-1")
	assert(game.council.squad==5)
	hit("squad/1")
	hit("send")
	await frame("both-exposed")
	assert(game.council.exposed(s).size()==2)
	hit("send")
	assert(s.mission.crew.size()==6 and s.mission.columns.size()==2)
	assert(sim.needs(s.sites[post])=={"ration":1} and sim.needs(s.sites[keep])=={"ration":5})
	s.sites[post].stock.ration=1
	sim.advance()
	assert(s.mission.stage=="packing" and sim.amount(post,"ration")==1)
	s.sites[keep].stock.ration=5
	sim.advance()
	for i in Party.assembly_ticks(s,s.mission):sim.advance()
	assert(s.mission.stage=="out" and Watch.present(s,post).is_empty() and Watch.present(s,keep).is_empty())
	assert(Watch.set_staff(sim,keep,3)!="" and Watch.set_staff(sim,post,0)!="")
	for site in [keep,post]:
		var path:=Party.column(s.mission,site)
		var cursor:int=s.mission.crew.find(path.crew.front())
		var pose:=March.member(s,s.mission,cursor,0.)
		assert(pose.origin.distance_to(March.Lens.pos(site)+March.gate(s,path,0))<.01)
		assert(sim.field_trips()[site]==path.route and sim.amount(site,"ration")==0)
		var record:={"version":Disk.VERSION,"state":s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
		assert(Disk.new().valid(record))
		record.state.mission.columns[site].crew.append(0)
		assert(not Disk.new().valid(record))
	var restored=game.Sim.new()
	restored.restore(bytes_to_var(var_to_bytes(s)))
	for i in 1600:
		sim.advance()
		restored.advance()
		if not s.mission:break
	assert(s.report.result=="battle" and s==restored.s)
	assert(Watch.present(s,post).size()==1 and Watch.present(s,keep).size()==5)
	for g in s.guards:assert(g.wins==1)
	print("PASS Bell Bay six volunteers, two gates, separate provisions, full muster, saved formations and homecoming")
	await finish()
