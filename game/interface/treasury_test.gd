extends "../tests/play_scene.gd"

# The treasury from the title screen to the island and back: choosing, setting
# out with three pieces, finding the cairn, digging, and the piece that waits.
const Saves:=preload("../storage/saves.gd")

func flash() -> void:
	game.hud.queue_redraw()
	await process_frame
	await process_frame

# Which windows offer a command.
func offered(command:String) -> Array:
	return game.hud.hits.filter(func(item):return item[1].begins_with(command)).map(func(item):return item[3])

func press(command:String) -> void:
	await flash()
	hit(command)
	await flash()

func valid() -> void:
	assert(Saves.new().valid({"version":Saves.VERSION,"state":game.sim.s,"center":Vector2.ZERO,"zoom":1.}))

func run() -> void:
	start()
	game.hud.front.open(game)
	await flash()
	assert(game.hud.front.entries.any(func(entry):return entry==["open/treasury","Treasury"]))
	# Empty: ten cards and nothing to press but the way back.
	await press("open/treasury")
	assert(not offered(".take"))
	await press("close/treasury")
	await press("open/new")
	assert("new" not in offered("open/treasury"))
	await press("close/new")
	# Two chapters won and one find.
	game.journal.times={0:{0:21000},1:{2:39000}}
	game.journal.unlocked=2
	for id in [0,1,5,6]:game.treasury.enter(id)
	assert(game.treasury.taken()==[0,1,5])
	await press("open/treasury")
	assert(offered(".take").size()==4)
	await press(".take/1")
	assert(game.treasury.taken()==[0,5])
	await press(".take/6")
	assert(game.treasury.taken()==[0,5,6])
	await press(".take/1")
	assert(game.treasury.taken()==[5,6,1])
	await press("close/treasury")
	# The shelf on both pages leads there.
	for page in ["new","route"]:
		await press("open/"+page)
		var shelf:Array=game.hud.hits.filter(func(item):return item[1]=="open/treasury" and item[3]==page)
		assert(shelf.size()==1,page)
		click(shelf[0][0].get_center()*game.hud.scale.x)
		assert(game.hud.has("treasury") and game.hud.top().key=="treasury")
		game.act("close/treasury")
		if page=="new":game.act("close/new")
	# Chapter III, with what was chosen. The hint is in the letter.
	await press(".port/2")
	game.begin_chapter(2,1)
	var s:Dictionary=game.sim.s
	assert(s.artifacts==[5,6,1] and s.campaign.port==2 and s.campaign.has("cairn") and game.hud.has("letter"))
	valid()
	await flash()
	assert(game.world.life.Display.pieces(s).size()==3)
	game.hud.close_all()
	# In the charter each piece opens its own window.
	game.hud.open("charter")
	await press("open/artifact/6")
	assert(game.hud.find("artifact/6").page.note()=="It stands beside your Hall.")
	game.hud.close_all()
	await dig()
	await winner()
	print("PASS choosing three of four, the shelf, setting out, the cairn, digging, and both ways into the treasury")
	await finish()

func dig() -> void:
	var s:Dictionary=game.sim.s
	var cell:int=game.Cairn.at(s)
	var Mark:=preload("point_cursor.gd")
	game.world_click(cell)
	assert(not game.hud.has("place/%d"%cell))
	s.sight[cell]=s.tick
	game.sim.advance()
	assert(game.Cairn.covers(s,cell) and Mark.hint(game,cell)=={})
	game.center=game.Lens.pos(cell)
	game.magnification=2.4
	await flash()
	game.set_speed(0)
	await frame("cairn")
	assert(game.pick(game.world.to_global(game.Lens.ground(s,cell)+Vector2(6,-14)))==cell)
	game.world_click(cell)
	assert(game.hud.has("place/%d"%cell))
	await flash()
	# Not ours yet: the order is there, but greyed.
	var page=game.hud.find("place/%d"%cell).page
	assert(page.title()=="An old cairn" and "more points" in page.words() and not offered(".send/search"))
	for n in game.G.within(cell,3):
		if s.land.has(n):game.sim.territory[n]=true
	game.sim.reindex()
	game.sim.territory[cell]=true
	await flash()
	assert("dig" in page.words())
	hit(".send/search")
	assert(s.mission.cell==cell and s.mission.porter)
	valid()
	var stages:={}
	var Visits=game.world.life.Visits
	for i in 9000:
		game.step()
		if not s.mission:break
		var stage:String=s.mission.stage
		if not stages.has(stage):
			stages[stage]=true
			await flash()
			if stage!="packing" and stage!="out":game.center=Visits.point(s.mission,0.,s)
			await frame("dig-"+stage)
		if stage=="meet":
			assert(Visits.opened(s.mission,cell,0.)==(s.mission.elapsed>=21) and Visits.lifted(s.mission,0.)==(s.mission.elapsed>=50))
			if s.mission.elapsed in [7,18,25,45,49,55]:await frame("dig-%d"%s.mission.elapsed)
	assert(stages.has_all(["out","meet","back"]) and not Visits.opened(s.mission,cell,0.))
	# Home at last. It is in the treasury, but three are chosen already.
	assert(game.treasury.owned()==[0,1,5,6,7] and game.treasury.taken()==[5,6,1] and s.artifacts==[5,6,1])
	await flash()
	assert(game.hud.has("artifact/7") and not game.hud.halted() and not game.hud.has("place/%d"%cell))
	assert("title screen" in game.hud.find("artifact/7").page.note())
	valid()
	await flash()
	await frame("found")
	hit("close/artifact/7")
	game.hud.open("letter")
	await flash()
	game.hud.close_all()
	# The next voyage to this chapter buries nothing.
	assert(game.treasury.owns(game.Artifacts.find(2)))
	var again=game.Sim.new()
	game.Sim.Lanterns.start(again,2,1,true)
	assert(not again.s.campaign.has("cairn"))

# The keepsake comes with the open gate.
func winner() -> void:
	var town=game.Sim.new()
	game.Sim.Lanterns.start(town,3,3)
	game.replace_game(town,game.HOME_CAMERA,game.DEFAULT_ZOOM)
	assert(not town.s.has("artifacts") and not game.treasury.owns(3))
	town.s.campaign.found=town.s.tick
	game.journal.unlocked=3
	game.journal.times[3]={3:town.s.tick+1}
	town.s.campaign.done=town.s.tick+1
	town.s.tick+=1
	assert(game.treasury.collect(town.s)==OK and game.treasury.owned()==[0,1,3,5,6,7])
	game.hud.open("arrival")
	await flash()
	await frame("arrival")
	game.hud.close_all()
