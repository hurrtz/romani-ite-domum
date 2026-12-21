extends "../tests/play_scene.gd"

const Shift = preload("../tests/shift.gd")
const Workers = preload("../view/workers.gd")
const Roster = preload("crewbook.gd")
const Duties = preload("duties.gd")

func press(key: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	game._input(event)

func read_only(site:int) -> void:
	assert(game.workforce.site==site and game.selected==site)
	for row in game.hud.hits:
		assert(not row[1].begins_with("worker/") and not row[1].begins_with("resident/") and row[1]!="follow")
	assert(game.world.life.staff.selected==Workers.NONE and game.world.life.subject<0)

func construction() -> void:
	var sim=game.Sim.new()
	sim.begin(144,"shore",3)
	sim.s.sites[sim.of_kind("terrace")].paused=true
	# Military buildings stand four hops from the Hall.
	var cell:=G.at(4,2)
	assert(sim.build(cell,"citadel")=="")
	var b:Dictionary=sim.s.sites[cell]
	b.stock=sim.Book.COST.citadel.duplicate()
	game.replace_game(sim,G.pos(cell),1.6)
	game.set_speed(0)
	game.selected=cell
	assert(Shift.until(sim,func():return b.has("crew") and b.crew.size()==6 and sim.s.people[b.crew[2]].phase=="out"))
	var person:Dictionary=sim.s.people[b.crew[2]]
	await frame("citadel")
	hit("workforce")
	await frame("trades")
	read_only(cell)
	var centre:Vector2=game.center
	game.act("worker/2")
	game.act("resident/"+str(person.id))
	game.act("follow")
	assert(game.center==centre and not game.close_up)
	var name:=Roster.name_for(sim.s,cell,2,Workers.BUILD)
	var old:=hash(sim.s)
	press(KEY_F10)
	await frame("without")
	read_only(cell)
	assert(not game.world.life.show_marker and game.hud.hits.is_empty())
	press(KEY_F10)
	await frame("restored")
	assert(hash(sim.s)==old)
	var duties:={}
	for t in 1800:
		sim.advance()
		if b.ready:break
		var text:=Duties.task(sim,cell,Workers.BUILD,2,0)
		if duties.has(text):continue
		duties[text]=true
		await frame("roof"+str(duties.size()))
		read_only(cell)
	assert(duties.has("Climbing the ladder") and duties.has("Receiving the load"))
	assert(b.ready and person.phase=="back")
	for i in 9:sim.advance()
	await frame("home")
	assert(game.workforce.site<0 and game.center==centre)
	assert(sim.Residents.name_of(sim.s,person.id)==name)
	assert(Shift.until(sim,func():return person.phase=="idle"))
	await frame("garrison")
	assert(game.selected==cell and game.center==centre)
	press(KEY_ESCAPE)
	game.act("inspect/"+str(cell))
	press(KEY_J)
	assert(game.workforce.site<0)

func shift() -> void:
	var sim=game.Sim.new()
	sim.begin(144,"shore",1)
	sim.s.sites[sim.of_kind("terrace")].paused=true
	var cell:=G.at(1,2)
	assert(sim.build(cell,"brew")=="")
	var b:Dictionary=sim.s.sites[cell]
	b.stock=sim.Book.COST.brew.duplicate()
	game.replace_game(sim,G.pos(cell),1.6)
	game.set_speed(0)
	game.selected=cell
	press(KEY_J)
	await frame("empty")
	read_only(cell)
	var centre:Vector2=game.center
	assert(Shift.until(sim,func():return b.has("crew") and sim.s.people[b.crew[0]].phase=="out"))
	await frame("levelcrew")
	assert(game.workforce.team==Workers.BUILD)
	read_only(cell)
	assert(Shift.until(sim,func():return b.ready))
	b.stock=sim.needs(b).duplicate()
	assert(Shift.until(sim,func():return sim.Assignments.ready(b)))
	await frame("brewers")
	read_only(cell)
	assert(game.workforce.team==Workers.SHOP)
	b.stock=sim.needs(b).duplicate()
	b.progress=2.8
	await frame("tender")
	assert(game.center==centre)
	hit("watch")
	await frame("close")
	assert(game.close_up and game.selected==cell)
	hit("watch")
	press(KEY_J)
	assert(game.center==centre and not game.close_up and game.workforce.site<0)
	press(KEY_R)
	assert(game.tool=="road")

func fieldwork() -> void:
	var sim=game.Sim.new()
	sim.begin(144,"race",0)
	game.replace_game(sim,Vector2.ZERO,1.3)
	game.set_speed(0)
	var cell:=G.at(-3,0)
	assert(Shift.until(sim,func():return game.world.life.field(sim,cell,0).get("visible",false) and sim.s.sites[G.at(5,1)].has("crew") and game.world.life.field(sim.rival,cell,0).get("visible",false)))
	var key:=Vector3i(cell,6,Workers.SHOP)
	await frame("island")
	var staff=game.world.life.staff
	assert(staff.feet.has(key))
	var point:Vector2=staff.projected[key]-Vector2(0,17)
	var click_at:Vector2=game.world.to_global(point)
	var ground:int=game.pick(click_at)
	var centre:Vector2=game.center
	click(click_at)
	await frame("ground")
	if sim.s.sites.has(ground) or sim.s.roads.has(ground):assert(game.selected==ground)
	assert(game.workforce.site<0 and game.center==centre and not game.close_up)
	game.act("inspect/"+str(cell))
	press(KEY_J)
	await frame("local")
	read_only(cell)
	game.act("visit")
	await frame("visit")
	assert(game.workforce.site<0 and game.watching)
	game.act("inspect/"+str(cell))
	press(KEY_J)
	await frame("away")
	read_only(cell)
	game.act("visit")
	assert(game.workforce.site<0 and not game.watching)

func run() -> void:
	start()
	await construction()
	await shift()
	await fieldwork()
	print("PASS workplace rosters through construction and staffing, click-through fieldwork and read-only visits")
	await finish()
