extends "../tests/play_scene.gd"

const Atlas = preload("../core/landmarks.gd")
const Party = preload("../core/expedition.gd")
const Watch = preload("../core/garrison.gd")
const Book = preload("../core/catalog.gd")

# Landmarks stand on legal picket plots; look them up, never hard-code them.
func lookout(sim) -> int:
	var cells:Array=sim.territory.keys()
	cells.sort_custom(func(a,b):return [G.hops(a,G.HOME),a]<[G.hops(b,G.HOME),b])
	for cell in cells:
		if sim.can_build(cell,"picket")!="":continue
		for mark in sim.s.landmarks:
			if sim.s.landmarks[mark].id<Atlas.CULTURE and G.hops(mark,cell)<=Watch.radius("picket",1):return cell
	assert(false,"No picket plot in reach of a landmark")
	return -1

func run() -> void:
	start()
	var sim=game.sim
	assert(game.world.roads.STONES.get_size()==Vector2(Atlas.People.NAMES.size()*48,48))
	var previous_cost:=0
	var previous_radius:=0.0
	var first_reach:=0.0
	var previous_seconds:=0.0
	var previous_beds:=0
	for kind in Book.GARRISONS:
		var cost:=0
		for good in Book.COST[kind]:
			cost+=Book.COST[kind][good]
		var beds: int = Book.GARRISONS[kind].capacity
		var seconds: float = sim.Blueprint.seconds(kind)
		assert(cost>previous_cost and seconds>previous_seconds and beds>previous_beds)
		assert(Watch.radius(kind,1)>first_reach and Watch.radius(kind,beds)==Watch.radius(kind,1))
		first_reach=Watch.radius(kind,1)
		assert(Watch.radius(kind,beds)>previous_radius)
		previous_cost=cost
		previous_seconds=seconds
		previous_radius=Watch.radius(kind,beds)
		previous_beds=beds
	for culture in range(4):
		sim.begin(144,"village",culture)
		# The nearest legal picket plot with a discoverable landmark in reach.
		var site:=lookout(sim)
		var initial: Dictionary=sim.territory
		game.hidden_ui=true
		game.center=G.pos(site)
		game.magnification=3.2
		await frame("before"+str(culture))
		game.hidden_ui=false
		var order: String=sim.build(site,"picket")
		assert(order=="",order)
		var b: Dictionary=sim.s.sites[site]
		var on_way:=false
		for i in 1300:
			sim.advance()
			if Watch.roster(sim.s,site):
				break
			assert(sim.on_watch(site)==0)
			if not on_way and Watch.roster(sim.s,site,true):
				on_way=true
				game.hidden_ui=true
				await frame("waiting"+str(culture))
				game.hidden_ui=false
			assert(sim.territory==initial)
		assert(b.ready and on_way and Watch.roster(sim.s,site).size()==1)
		assert(sim.on_watch(site)==1 and sim.territory.size()>initial.size())
		var farther:=0
		# The first sentry claims the whole hexagon of eight edges.
		for n in sim.s.land:
			var distance:=G.hops(n,site)
			assert(sim.territory.has(n)==(initial.has(n) or distance<=8))
			if not initial.has(n) and sim.territory.has(n) and distance>4:farther+=1
		assert(farther>0)
		game.hidden_ui=true
		game.center=G.pos(site)
		await frame("claimed"+str(culture))
		assert(game.world.roads.drawn_revision==sim.revision)
		game.hidden_ui=false
		assert(Watch.set_staff(sim,site,3)!="")
		for i in 10:sim.advance()
		game.act("watch/"+str(site))
		await frame("picket"+str(culture))
		game.world_click(site)
		await frame("duty"+str(culture))
		assert(game.hud.has("house/%d"%site))
		game.hud.close_all()
		assert(Watch.set_staff(sim,site,2)=="" and b.beds==2)
		var discovery:=false
		for cell in sim.s.landmarks:
			if site in Atlas.posts(sim,cell) and sim.s.landmarks[cell].id<Atlas.CULTURE:
				assert(Party.begin(sim,cell,site,"search")=="")
				discovery=true
				break
		assert(discovery)
		for i in 710:
			sim.advance()
			if sim.s.mission.is_empty():break
		assert(sim.relics.size()==1)
		assert(Watch.set_staff(sim,site,0)=="One guard always stays")
		assert(sim.retire(site)=="")
		assert(sim.territory==initial and sim.on_watch(site)==0)
		game.drop_tools()
		game.hidden_ui=true
		game.center=G.pos(site)
		game.magnification=3.2
		await frame("recalled"+str(culture))
		assert(game.world.roads.drawn_revision==sim.revision)
		game.hidden_ui=false
	print("PASS first sentry claims the hexagon, walking, staffed ground, recall and increasing reach, cost, staffing and time")
	await finish()
