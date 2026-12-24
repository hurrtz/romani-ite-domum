extends "../tests/play_scene.gd"

# Villages, treasures, ships, the neighbour and the post through their
# windows: what is pressed there happens on the island.
const Partner:=preload("../tests/partner.gd")
const Saves:=preload("../storage/saves.gd")
const Party:=preload("../core/expedition.gd")
const Atlas:=preload("../core/landmarks.gd")

func valid() -> void:
	assert(Saves.new().valid({"version":Saves.VERSION,"state":game.sim.s,"center":Vector2.ZERO,"zoom":1.}))

func flash() -> void:
	game.hud.queue_redraw()
	await process_frame
	await process_frame

func offered(command:String) -> bool:
	return game.hud.hits.any(func(item):return item[1]==command)

func until(done:Callable,limit:=4000) -> void:
	for i in limit:
		if done.call():return
		game.sim.advance()
	assert(done.call())

func villages() -> void:
	var sim=game.sim
	var pair:Dictionary=Partner.meet(sim)
	var cell:int=pair.cell
	assert(sim.s.landmarks[cell].id>=Atlas.CULTURE)
	# The party of the partner scene is not under way yet: gifts first.
	Partner.add(sim,Party.cost(pair.place.id,"offer",0))
	game.world_click(cell)
	await flash()
	var key:="place/%d"%cell
	assert(game.hud.has(key) and offered(".send/offer"))
	assert(not offered(".send/caravan"),"Nobody trades with strangers")
	hit(".send/offer")
	assert(sim.s.mission.cell==cell and sim.s.mission.stage=="packing")
	await flash()
	hit(".recall")
	assert(sim.s.mission.is_empty())
	await flash()
	hit(".send/offer")
	until(func():return sim.s.mission.stage!="packing")
	await flash()
	hit("journey")
	assert(game.following and not game.hud.has(key))
	until(func():return sim.s.mission.is_empty())
	assert(pair.place.resolved>=0)
	game.drop_tools()
	valid()
	# Friends trade and play.
	Partner.add(sim,Party.Exchange.packs(pair.place,false))
	game.hud.open(key)
	await flash()
	hit(".send/caravan")
	assert(sim.s.mission.choice=="caravan")
	until(func():return sim.s.mission.is_empty())
	Partner.add(sim,Party.cost(pair.place.id,"games",9))
	await flash()
	hit(".send/games")
	assert(sim.s.mission.choice=="games")
	valid()

func attack() -> void:
	var sim=game.sim
	var pair:Dictionary=Partner.meet(sim)
	var cell:int=pair.cell
	Partner.add(sim,Party.cost(pair.place.id,"battle",9))
	game.hud.open("place/%d"%cell)
	await flash()
	hit("open/attack/%d"%cell)
	await flash()
	var page=game.hud.page_of("attack/%d"%cell)
	assert(page.number==page.force.limit and page.number>1 and page.odds(page.muster())>.5)
	# One line for each reason why the blows are not even.
	var lines:int=page.reasons(page.muster()).size()
	assert(page.size(game.hud).y==172.+20.*lines)
	sim.s.options.seasons=true
	var now:int=sim.s.tick
	sim.s.tick=7*sim.Climate.DAY
	assert(page.reasons(page.muster()).size()==lines+1 and page.reasons([]).is_empty())
	assert(page.size(game.hud).y==192.+20.*lines)
	sim.s.tick=now
	sim.s.options.erase("seasons")
	hit(".number/-1")
	assert(page.number==page.force.limit-1)
	await flash()
	hit(".weak/1")
	await flash()
	var going:Array=page.muster().slice(0,page.number)
	hit(".go")
	assert(sim.s.mission.choice=="battle" and not game.hud.panes)
	assert(sim.s.guards.filter(func(g):return g.has("trip") or g.id in going).size()>=going.size())
	valid()
	# A second attack waits until the first is over.
	assert(not game.hud.open("attack/%d"%cell))

func quay() -> void:
	var sim=game.sim
	sim.begin(144,"shore",0,{"size":2,"resources":1,"supplies":1})
	var s:Dictionary=sim.s
	var home:int=sim.Harbours.points(s)[0]
	var flag:int=sim.Harbours.plot(sim,home)
	sim.put(home,"harbour",true,false,flag-home)
	s.roads[flag]=true
	s.markers[flag]=true
	sim.reindex()
	sim.receive(s.sites[home],{"board":40,"stone":40,"bread":10})
	game.hud.open("house/%d"%home)
	await flash()
	hit(".tab/ships")
	await flash()
	hit("expedition/%d/colony"%home)
	assert(s.sites[home].has("colony"))
	await flash()
	hit("standdown/%d/colony"%home)
	assert(not s.sites[home].has("colony"))
	await flash()
	hit("expedition/%d/colony"%home)
	until(func():return sim.Harbours.complete(s,home,"colony"))
	s.next_ship=1
	s.ships.append({"id":0,"at":sim.Harbours.dock(sim.waters(),home),"path":[],"position":0.,"phase":"idle","task":"","home":-1,"goal":-1,"until":0,"travelled":0,"cargo":sim.Harbours.load_of()})
	var ship:Dictionary=s.ships[0]
	until(func():return ship.phase=="ready")
	valid()
	# The ship at the quay takes its orders from its own window.
	await flash()
	hit("open/ship/0")
	await flash()
	var courses:Array=game.hud.hits.filter(func(item):return item[1].begins_with("course/")).map(func(item):return item[1])
	assert(courses.size()>0 and offered("homeward/0"))
	hit(courses[0])
	assert(ship.phase=="sailing")
	until(func():return ship.phase=="ready")
	game.act("seek/0")
	await flash()
	var here:int=sim.Ships.standing(sim,ship)
	hit("colony/0")
	assert(s.sites.has(here) and s.sites[here].kind=="harbour" and game.hud.has("house/%d"%here) and not game.hud.has("ship/0"))
	valid()
	game.hud.close_all()
	game.hud.open("fleet")
	await flash()
	hit("seek/0")
	assert(game.hud.has("ship/0"))
	# The two stores are one click apart.
	game.hud.close_all()
	game.hud.open("house/%d"%G.HOME)
	await flash()
	hit(".next/1")
	assert(game.hud.has("house/%d"%home) and not game.hud.has("house/%d"%G.HOME))

func neighbour() -> void:
	var sim=game.sim
	sim.begin(144,"race")
	for i in 40:sim.advance()
	game.hud.open("house/%d"%G.HOME)
	await flash()
	hit("open/rival")
	await flash()
	assert(offered("challenge")==(sim.Siege.reason(sim)==""))
	hit("visit")
	assert(game.watching and not game.hud.panes)
	# Look, but give no orders.
	game.world_click(G.HOME)
	await flash()
	assert(game.hud.has("house/%d"%G.HOME) and not offered(".pick/1"))
	var before:=var_to_bytes(sim.rival.s)
	game.act("stop/%d"%sim.rival.of_kind("lodge"))
	game.act("flag/%d"%(G.HOME+3))
	assert(var_to_bytes(sim.rival.s)==before and game.message.begins_with("Return to your island"))
	game.hud.close_all()
	await flash()
	hit("visit")
	assert(not game.watching)

func post() -> void:
	var sim=game.sim
	sim.begin(144,"village")
	sim.s.erase("reports")
	game.hud.close_all()
	game.hud.open("mail")
	await flash()
	assert(not offered(".drop") and game.unread()==0)
	for i in 3:sim.notice("Town",G.at(i,2),"Letter %d"%i,"discovery")
	assert(game.unread()==3)
	await flash()
	# The newest lies on top and counts as read once it was shown.
	assert(game.unread()==2)
	hit(".show/1")
	await flash()
	hit(".show/2")
	await flash()
	assert(game.unread()==0 and game.hud.page_of("mail").index==2)
	hit("go/%d"%G.at(0,2))
	assert(game.center==G.pos(G.at(0,2)))
	hit(".drop")
	assert(sim.s.reports.size()==2)
	for i in 2:
		await flash()
		hit(".drop")
	assert(not sim.s.has("reports"))
	valid()

func run() -> void:
	start()
	await process_frame
	await process_frame
	game.set_process(false)
	await villages()
	game.hud.close_all()
	await attack()
	game.hud.close_all()
	await quay()
	game.hud.close_all()
	await neighbour()
	await post()
	print("PASS gifts, trade, games and an attack, an expedition by sea, the neighbour and the post through their windows")
	await finish()
